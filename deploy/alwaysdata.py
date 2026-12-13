"""One-time installation on alwaysdata. CI can send a release, not shell commands."""
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent
STATE = ROOT / "versions.json"
INITIAL = ROOT.parent / "bookshelf-2636883"
SERVER = {"server/app.mjs", "server/start.mjs", "server/schema.sql"}
REQUIRED = SERVER | {"build/web/index.html", "build/web/main.dart.js", "build/web/flutter_bootstrap.js"}
LIMIT = 96 * 1024 * 1024


def versions():
    if not STATE.exists():
        return [INITIAL, INITIAL]
    return [Path(p) for p in json.loads(STATE.read_text())]


def activate(current, previous):
    pending = STATE.with_suffix(".tmp")
    pending.write_text(json.dumps([str(current), str(previous)]))
    pending.replace(STATE)


def unpack(stream, folder, sha, run):
    with tempfile.TemporaryFile(dir=ROOT) as data:
        remaining = LIMIT
        while chunk := stream.read(1024 * 1024):
            remaining -= len(chunk)
            if remaining < 0:
                raise ValueError("archive too large")
            data.write(chunk)
        with ZipFile(data) as archive:
            if not REQUIRED.issubset(archive.namelist()):
                raise ValueError("incomplete build")
            remaining = LIMIT
            for item in archive.infolist():
                name = item.filename
                remaining -= item.file_size
                if remaining < 0 or ".." in Path(name).parts or name.startswith("/"):
                    raise ValueError("invalid archive")
                if item.is_dir():
                    continue
                if name not in SERVER and not name.startswith("build/web/"):
                    raise ValueError("unexpected file")
                target = folder / name
                target.parent.mkdir(parents=True, exist_ok=True)
                with archive.open(item) as source, target.open("xb") as dest:
                    shutil.copyfileobj(source, dest)
    (folder / "build/web/deployment.json").write_text(json.dumps({"sha": sha, "run": run}))


def receive(command, stream):
    match = re.fullmatch(r"(deploy|rollback) ([0-9a-f]{40}) ([0-9]+-[0-9]+)", command)
    if not match:
        raise ValueError("expected deploy or rollback and commit SHA")
    action, sha, run = match.groups()
    with (ROOT / "deploy.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        current, previous = versions()
        target = ROOT / f"{sha}-{run}"
        if action == "rollback":
            if target != current:
                raise ValueError("refusing to roll back a different release")
            activate(previous, current)
            return
        with tempfile.TemporaryDirectory(dir=ROOT) as temp:
            folder = Path(temp) / "release"
            unpack(stream, folder, sha, run)
            if target == current:
                return
            folder.rename(target)
        activate(target, current)
        for old in ROOT.iterdir():
            if re.fullmatch("[0-9a-f]{40}-[0-9]+-[0-9]+", old.name) and old not in (target, current):
                shutil.rmtree(old)


def serve():
    # The SSH host and the web process share files, not necessarily a PID namespace.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    while True:
        current, _ = versions()
        child = subprocess.Popen(["node", "server/start.mjs"], cwd=current)
        try:
            while child.poll() is None and versions()[0] == current:
                time.sleep(2)
        finally:
            child.terminate()
            try:
                child.wait(timeout=5)
            except subprocess.TimeoutExpired:
                child.kill()
                child.wait()
        if versions()[0] == current:
            time.sleep(5)


if __name__ == "__main__":
    os.umask(0o077)
    if sys.argv[1:] == ["serve"]:
        serve()
    elif sys.argv[1:] == ["receive"]:
        receive(os.environ.get("SSH_ORIGINAL_COMMAND", ""), sys.stdin.buffer)
    else:
        raise SystemExit("use serve or receive")
