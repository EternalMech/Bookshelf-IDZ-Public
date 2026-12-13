import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import alwaysdata as cd


def bundle(paths=cd.REQUIRED):
    data = io.BytesIO()
    with ZipFile(data, "w") as archive:
        for path in paths:
            archive.writestr(path, "test")
    data.seek(0)
    return data


class Deploy(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        override = patch.multiple(cd, ROOT=root, STATE=root / "versions.json", INITIAL=root / "initial")
        override.start()
        self.addCleanup(override.stop)

    def test_rollout(self):
        ids = [f"{i:040x} {i}-1" for i in range(3)]
        for release in ids:
            cd.receive("deploy " + release, bundle())
        current, previous = cd.versions()
        self.assertEqual(json.loads((current / "build/web/deployment.json").read_text())["sha"], ids[2][:40])
        self.assertTrue((previous / "server/start.mjs").exists())
        self.assertFalse((cd.ROOT / ids[0].replace(" ", "-")).exists())
        with self.assertRaises(ValueError):
            cd.receive("rollback " + ids[1], None)
        cd.receive("rollback " + ids[2], None)
        self.assertEqual(cd.versions()[0], previous)

    def test_reject_bad_builds(self):
        for paths in ({"server/app.mjs"}, cd.REQUIRED | {"build/web/../../bad"},
                      cd.REQUIRED | {"data/bookshelf.sqlite"}):
            with self.assertRaises(ValueError):
                cd.receive("deploy " + "a" * 40 + " 1-1", bundle(paths))
            self.assertEqual(cd.versions()[0], cd.INITIAL)
        with self.assertRaises(ValueError):
            cd.receive("unrelated command", None)
