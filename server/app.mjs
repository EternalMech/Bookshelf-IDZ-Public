import { createHash, randomBytes, randomUUID, scrypt, timingSafeEqual } from 'node:crypto';
import { createReadStream, readFileSync } from 'node:fs';
import { realpath, stat } from 'node:fs/promises';
import { createServer } from 'node:http';
import { extname, resolve, sep } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { promisify } from 'node:util';

const derive = promisify(scrypt);
const hashOptions = { N: 2 ** 15, r: 8, p: 3, maxmem: 64 * 1024 ** 2 };
const day = 24 * 60 * 60;
const maxBody = 4096;
const maxBooks = 500;
const uuid = '[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}';
const userPath = new RegExp(`^/api/users/(${uuid})/(logout|books)(?:/(${uuid}))?$`);
const statuses = new Set(['planned', 'reading', 'finished']);
const bookColumns = 'id, title, author, status, created_at AS createdAt, palette';
const mime = new Map(Object.entries({
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8',
  '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png',
  '.jpg': 'image/jpeg', '.svg': 'image/svg+xml', '.otf': 'font/otf', '.ttf': 'font/ttf',
  '.woff2': 'font/woff2', '.bin': 'application/octet-stream', '.frag': 'application/octet-stream',
}));

class Rejected extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

function send(res, status, value) {
  res.setHeader('Cache-Control', 'no-store');
  res.statusCode = status;
  if (value === undefined) return res.end();
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.end(JSON.stringify(value));
}

async function json(req) {
  if (req.headers['content-type']?.split(';')[0].trim() !== 'application/json') {
    throw new Rejected(415, 'json_required');
  }
  if (Number(req.headers['content-length']) > maxBody) {
    req.resume();
    throw new Rejected(413, 'body_too_large');
  }
  const chunks = [];
  let length = 0;
  for await (const chunk of req.iterator({ destroyOnReturn: false })) {
    length += chunk.length;
    if (length > maxBody) {
      req.resume();
      throw new Rejected(413, 'body_too_large');
    }
    chunks.push(chunk);
  }
  try {
    const data = JSON.parse(Buffer.concat(chunks).toString('utf8'));
    if (!data || typeof data !== 'object' || Array.isArray(data)) throw new Error();
    return data;
  } catch {
    throw new Rejected(400, 'invalid_json');
  }
}

const digest = value => createHash('sha256').update(value).digest('hex');
const passwordHash = (password, salt) => derive(password, Buffer.from(salt, 'hex'), 32, hashOptions);
const fakeSalt = randomBytes(16).toString('hex');
const fakeHash = randomBytes(32);

function credentials(data, registering) {
  const login = typeof data.login === 'string' ? data.login.trim() : '';
  const password = typeof data.password === 'string' ? data.password : '';
  if (!/^[a-zA-Z0-9_]{3,24}$/.test(login) || !password.length || password.length > 128 ||
      (registering && password.length < 12)) {
    throw new Rejected(registering ? 400 : 401, registering ? 'invalid_registration' : 'invalid_credentials');
  }
  return { login: login.toLowerCase(), password };
}

function bookField(value, limit) {
  const trimmed = typeof value === 'string' ? value.trim() : '';
  const graphemes = new Intl.Segmenter().segment(trimmed);
  if (!trimmed || trimmed.length > limit * 4 || [...graphemes].length > limit) {
    throw new Rejected(400, 'invalid_book');
  }
  return trimmed;
}

function limited(max, windowMs) {
  const buckets = new Map();
  return (key, time) => {
    let bucket = buckets.get(key);
    if (!bucket || bucket.until <= time) {
      if (buckets.size >= 4096) {
        for (const [k, item] of buckets) if (item.until <= time) buckets.delete(k);
        if (buckets.size >= 4096) throw new Rejected(429, 'too_many_attempts');
      }
      bucket = { until: time + windowMs, count: 0 };
      buckets.set(key, bucket);
    }
    if (bucket.count >= max) throw new Rejected(429, 'too_many_attempts');
    bucket.count++;
  };
}

export function createBookshelfServer({ dbPath, origin, webRoot = 'build/web', now = Date.now }) {
  const fixedOrigin = origin ? new URL(origin) : null;
  if (fixedOrigin && (fixedOrigin.origin !== origin ||
      (fixedOrigin.protocol !== 'https:' &&
        !(fixedOrigin.protocol === 'http:' && ['localhost', '127.0.0.1', '[::1]'].includes(fixedOrigin.hostname))))) {
    throw new Error('BOOKSHELF_ORIGIN must be an HTTPS origin or loopback HTTP without a path.');
  }
  const root = resolve(webRoot);
  if (dbPath !== ':memory:' && (resolve(dbPath) === root || resolve(dbPath).startsWith(`${root}${sep}`))) {
    throw new Error('Place the database outside the public directory.');
  }
  const db = new DatabaseSync(dbPath);
  db.exec(readFileSync(new URL('./schema.sql', import.meta.url), 'utf8'));
  const q = sql => db.prepare(sql);
  const findUser = q('SELECT * FROM users WHERE login = ?');
  const addUser = q('INSERT INTO users VALUES (?, ?, ?, ?, ?) ON CONFLICT(login) DO NOTHING');
  const sessionUser = q(`SELECT users.id, users.login FROM sessions JOIN users ON users.id = sessions.user_id
    WHERE token_hash = ? AND expires_at > ?`);
  const addSession = q('INSERT INTO sessions VALUES (?, ?, ?)');
  const retire = q('DELETE FROM sessions WHERE token_hash = ?');
  const expire = q('DELETE FROM sessions WHERE expires_at <= ?');
  const getBooks = q(`SELECT ${bookColumns} FROM books WHERE user_id = ? ORDER BY created_at DESC, id DESC`);
  const countBooks = q('SELECT count(*) AS total FROM books WHERE user_id = ?');
  const getBook = q(`SELECT ${bookColumns} FROM books WHERE id = ? AND user_id = ?`);
  const addBook = q('INSERT INTO books VALUES (?, ?, ?, ?, ?, ?, ?)');
  const updateBook = q('UPDATE books SET status = ? WHERE id = ? AND user_id = ?');
  const deleteBook = q('DELETE FROM books WHERE id = ? AND user_id = ?');
  const limitPeer = limited(30, 10 * 60 * 1000);
  const limitLogin = limited(6, 10 * 60 * 1000);
  let hashing = 0;

  const production = fixedOrigin?.protocol === 'https:';
  const cookieName = production ? '__Host-bookshelf_session' : 'bookshelf_session';
  function tokenFrom(req) {
    const candidates = (req.headers.cookie ?? '').split(';').map(item => item.trim())
      .filter(item => item.startsWith(`${cookieName}=`));
    if (candidates.length !== 1) return '';
    const value = candidates[0].slice(cookieName.length + 1);
    return /^[a-f0-9]{64}$/.test(value) ? digest(value) : '';
  }
  function setCookie(res, value, maxAge) {
    res.setHeader('Set-Cookie', `${cookieName}=${value}; Path=/; HttpOnly; SameSite=Strict; Max-Age=${maxAge}${production ? '; Secure' : ''}`);
  }
  function setSession(req, res, user) {
    const token = randomBytes(32).toString('hex');
    const time = now();
    expire.run(time);
    addSession.run(digest(token), user.id, time + 7 * day * 1000);
    retire.run(tokenFrom(req));
    setCookie(res, token, 7 * day);
  }

  async function handle(req, res) {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Referrer-Policy', 'no-referrer');
    res.setHeader('Content-Security-Policy', "frame-ancestors 'none'; base-uri 'self'; object-src 'none'; form-action 'self'");
    if (production) res.setHeader('Strict-Transport-Security', 'max-age=31536000');
    const base = fixedOrigin ?? new URL(`http://127.0.0.1:${server.address().port}`);
    if (req.headers.host !== base.host || !/^\/(?!\/)/.test(req.url)) {
      throw new Rejected(400, 'invalid_host');
    }
    const path = new URL(req.url, base).pathname;
    const method = req.method;
    if (!path.startsWith('/api/')) {
      if (method !== 'GET' && method !== 'HEAD') throw new Rejected(405, 'method_not_allowed');
      let requested;
      try { requested = decodeURIComponent(path); } catch { throw new Rejected(400, 'invalid_path'); }
      if (requested.split('/').some(part => part.startsWith('.')) || requested.includes('\0')) {
        throw new Rejected(404, 'not_found');
      }
      const target = resolve(root, `.${requested === '/' ? '/index.html' : requested}`);
      if (!target.startsWith(`${root}${sep}`)) throw new Rejected(404, 'not_found');
      const type = mime.get(extname(target));
      if (!type) throw new Rejected(404, 'not_found');
      const paths = await Promise.all([realpath(root), realpath(target)]).catch(() => null);
      if (!paths || !paths[1].startsWith(`${paths[0]}${sep}`)) throw new Rejected(404, 'not_found');
      const info = await stat(paths[1]).catch(() => null);
      if (!info?.isFile()) throw new Rejected(404, 'not_found');
      res.setHeader('Cache-Control', 'no-cache');
      res.setHeader('Content-Type', type);
      res.setHeader('Content-Length', info.size);
      if (method === 'HEAD') return res.end();
      return createReadStream(paths[1]).on('error', () => res.destroy()).pipe(res);
    }

    if (method !== 'GET' && req.headers.origin !== base.origin) {
      throw new Rejected(403, 'origin_not_allowed');
    }
    if (path === '/api/health' && method === 'GET') return send(res, 200, { ok: true });
    if (path === '/api/session' && method === 'GET') {
      return send(res, 200, { user: sessionUser.get(tokenFrom(req), now()) ?? null });
    }
    if (method === 'POST' && ['/api/auth/register', '/api/auth/login'].includes(path)) {
      const peer = req.socket.remoteAddress ?? 'unknown';
      limitPeer(peer, now());
      const registering = path.endsWith('/register');
      const { login, password } = credentials(await json(req), registering);
      limitLogin(`${peer}:${login}`, now());
      if (hashing >= 2) throw new Rejected(429, 'too_many_attempts');
      hashing++;
      try {
        let user;
        if (registering) {
          const salt = randomBytes(16).toString('hex');
          const hash = await passwordHash(password, salt);
          user = { id: randomUUID(), login };
          if (!addUser.run(user.id, login, salt, hash.toString('hex'), now()).changes) {
            throw new Rejected(409, 'login_taken');
          }
        } else {
          const row = findUser.get(login);
          const checked = await passwordHash(password, row?.password_salt ?? fakeSalt);
          const expected = row ? Buffer.from(row.password_hash, 'hex') : fakeHash;
          if (!timingSafeEqual(checked, expected) || !row) throw new Rejected(401, 'invalid_credentials');
          user = { id: row.id, login: row.login };
        }
        setSession(req, res, user);
        return send(res, registering ? 201 : 200, { user });
      } finally {
        hashing--;
      }
    }

    const route = userPath.exec(path);
    if (!route) throw new Rejected(404, 'not_found');
    const [, userId, resource, bookId] = route;
    const token = tokenFrom(req);
    const user = sessionUser.get(token, now());
    if (!user || user.id !== userId) throw new Rejected(401, 'session_required');
    if (resource === 'logout' && !bookId && method === 'POST') {
      retire.run(token);
      setCookie(res, '', 0);
      return send(res, 204);
    }
    if (resource === 'books') {
      if (!bookId && method === 'GET') return send(res, 200, { books: getBooks.all(user.id) });
      if (!bookId && method === 'POST') {
        const data = await json(req);
        // Recheck after asynchronous body reading in case the session was revoked.
        if (!sessionUser.get(token, now())) throw new Rejected(401, 'session_required');
        const title = bookField(data.title, 100);
        const author = bookField(data.author, 80);
        const { total } = countBooks.get(user.id);
        if (total >= maxBooks) throw new Rejected(409, 'shelf_full');
        const id = randomUUID();
        addBook.run(id, user.id, title, author, 'planned', new Date(now()).toISOString(), total % 6);
        return send(res, 201, getBook.get(id, user.id));
      }
      if (bookId && method === 'PATCH') {
        const data = await json(req);
        if (!sessionUser.get(token, now())) throw new Rejected(401, 'session_required');
        if (!statuses.has(data.status)) throw new Rejected(400, 'invalid_status');
        if (!updateBook.run(data.status, bookId, user.id).changes) throw new Rejected(404, 'not_found');
        return send(res, 200, getBook.get(bookId, user.id));
      }
      if (bookId && method === 'DELETE') {
        if (!deleteBook.run(bookId, user.id).changes) throw new Rejected(404, 'not_found');
        return send(res, 204);
      }
    }
    throw new Rejected(405, 'method_not_allowed');
  }

  const server = createServer({ headersTimeout: 10_000, requestTimeout: 15_000 }, (req, res) => {
    handle(req, res).catch(error => {
      if (res.destroyed) return;
      if (error instanceof Rejected) {
        if (error.status === 429) res.setHeader('Retry-After', '600');
        return send(res, error.status, { error: error.code });
      }
      // Do not log request data, cookies, passwords, or book titles.
      console.error('Bookshelf request failed:', error.name);
      return send(res, 500, { error: 'internal_error' });
    });
  });
  server.on('close', () => db.close());
  return server;
}
