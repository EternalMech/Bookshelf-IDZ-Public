import assert from 'node:assert/strict';
import { once } from 'node:events';
import { mkdir, mkdtemp, rm, symlink, writeFile } from 'node:fs/promises';
import { request as httpRequest } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { randomBytes } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import { test } from 'node:test';
import { createBookshelfServer } from './app.mjs';

const password = () => randomBytes(18).toString('base64url');

async function fixture(t, options = {}) {
  const server = createBookshelfServer({ dbPath: ':memory:', ...options });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  const origin = `http://127.0.0.1:${server.address().port}`;
  const close = async () => {
    if (server.listening) await new Promise(resolve => server.close(resolve));
  };
  t.after(close);

  async function request(path, { method = 'GET', body, cookie, requestOrigin = origin } = {}) {
    const headers = {};
    if (cookie) headers.Cookie = cookie;
    if (method !== 'GET' && requestOrigin) headers.Origin = requestOrigin;
    if (body !== undefined) headers['Content-Type'] = 'application/json';
    const response = await fetch(origin + path, { method, headers, body: JSON.stringify(body) });
    const data = response.status === 204 ? undefined : await response.json();
    return { status: response.status, headers: response.headers, data,
      cookie: response.headers.get('set-cookie')?.split(';')[0] };
  }
  const submit = (action, login, pass, cookie) => request(`/api/auth/${action}`,
    { method: 'POST', body: { login, password: pass }, cookie });
  return { request, submit, close };
}

test('register, validate, sign in, rotate the cookie, and revoke it on logout', async t => {
  const { request, submit } = await fixture(t);
  const pass = password();
  assert.equal((await submit('register', 'reader', 'short')).status, 400);
  assert.equal((await submit('register', 'Kelvin', pass)).status, 400);
  const signed = await submit('register', 'Reader', pass);
  assert.equal(signed.status, 201);
  assert.equal(signed.data.user.login, 'reader');
  assert.match(signed.headers.get('set-cookie'), /HttpOnly; SameSite=Strict; Max-Age=604800/);
  const { id } = signed.data.user;
  const duplicate = await submit('register', 'reader', pass);
  assert.equal(duplicate.status, 409);
  const wrong = await submit('login', 'reader', 'wrong');
  assert.equal(wrong.status, 401);
  const unknown = await submit('login', 'unknown', 'wrong');
  assert.deepEqual(unknown.data, wrong.data);
  const login = await submit('login', 'reader', pass, signed.cookie);
  assert.equal(login.status, 200);
  assert.notEqual(login.cookie, signed.cookie);
  assert.equal((await request('/api/session', { cookie: signed.cookie })).data.user, null);
  const restored = await request('/api/session', { cookie: login.cookie });
  assert.equal(restored.data.user.id, id);
  assert.equal(restored.headers.get('cache-control'), 'no-store');
  assert.deepEqual(Object.keys(restored.data.user).sort(), ['id', 'login']);
  const logout = await request(`/api/users/${id}/logout`, { method: 'POST', cookie: login.cookie });
  assert.equal(logout.status, 204);
  assert.match(logout.headers.get('set-cookie'), /Max-Age=0/);
  assert.equal((await request('/api/session', { cookie: login.cookie })).data.user, null);
});

test('two actual accounts only see and modify their own shelf', async t => {
  const { request, submit } = await fixture(t);
  const a = await submit('register', 'reader_a', password());
  const b = await submit('register', 'reader_b', password());
  const aPath = `/api/users/${a.data.user.id}/books`;
  const bPath = `/api/users/${b.data.user.id}/books`;
  assert.equal((await request(aPath)).status, 401);
  const add = await request(aPath, { method: 'POST', cookie: a.cookie,
    body: { title: ' Дюна ', author: 'Фрэнк Герберт', user_id: b.data.user.id } });
  assert.equal(add.status, 201);
  assert.equal(add.data.title, 'Дюна');
  assert.equal(add.data.status, 'planned');
  assert.equal((await request(aPath, { cookie: b.cookie })).status, 401);
  assert.deepEqual((await request(bPath, { cookie: b.cookie })).data, { books: [] });
  assert.equal((await request(`${bPath}/${add.data.id}`, { method: 'PATCH', cookie: b.cookie,
    body: { status: 'finished' } })).status, 404);
  assert.equal((await request(`${bPath}/${add.data.id}`, { method: 'DELETE', cookie: b.cookie })).status, 404);
  assert.equal((await request(`${aPath}/${add.data.id}`, { method: 'PATCH', cookie: a.cookie,
    body: { status: 'invalid' } })).status, 400);
  const update = await request(`${aPath}/${add.data.id}`, { method: 'PATCH', cookie: a.cookie,
    body: { status: 'finished' } });
  assert.equal(update.data.status, 'finished');
  assert.deepEqual((await request(aPath, { cookie: a.cookie })).data.books, [update.data]);
  assert.equal((await request(`${aPath}/${add.data.id}`, { method: 'DELETE', cookie: a.cookie })).status, 204);
  assert.deepEqual((await request(aPath, { cookie: a.cookie })).data.books, []);
});

test('CSRF checks and throttling reject requests before expensive work', async t => {
  const { request, submit } = await fixture(t);
  const hostile = 'https://other.invalid';
  for (const requestOrigin of [hostile, null]) {
    assert.equal((await request('/api/auth/register', { method: 'POST', requestOrigin,
      body: { login: 'victim', password: password() } })).status, 403);
  }
  for (let i = 0; i < 6; i++) assert.equal((await submit('login', 'reader', 'wrong')).status, 401);
  assert.equal((await submit('login', 'reader', 'wrong')).status, 429);
});

test('books and sessions survive restart; expired sessions are rejected', async t => {
  const dir = await mkdtemp(join(tmpdir(), 'bookshelf-test-'));
  const dbPath = join(dir, 'test.sqlite');
  let time = Date.now();
  const options = { dbPath, now: () => time };
  const before = await fixture(t, options);
  const pass = password();
  const user = await before.submit('register', 'last_reader', pass);
  const path = `/api/users/${user.data.user.id}/books`;
  const added = await before.request(path, { method: 'POST', cookie: user.cookie,
    body: { title: 'Солярис', author: 'Станислав Лем' } });
  await before.close();
  const db = new DatabaseSync(dbPath);
  try {
    const stored = db.prepare('SELECT password_hash, password_salt FROM users').get();
    assert.notEqual(stored.password_hash, pass);
    assert.match(stored.password_hash, /^[a-f0-9]{64}$/);
    assert.match(stored.password_salt, /^[a-f0-9]{32}$/);
    const session = db.prepare('SELECT token_hash FROM sessions').get();
    assert.notEqual(session.token_hash, user.cookie.split('=')[1]);
  } finally { db.close(); }
  const after = await fixture(t, options);
  t.after(async () => { await after.close(); await rm(dir, { recursive: true }); });
  assert.deepEqual((await after.request(path, { cookie: user.cookie })).data.books, [added.data]);
  time += 8 * 24 * 60 * 60 * 1000;
  assert.equal((await after.request(path, { cookie: user.cookie })).status, 401);
});

test('a configured HTTPS origin requires Host and issues a Secure host-only cookie', async t => {
  const webOrigin = 'https://bookshelf.example';
  const server = createBookshelfServer({ dbPath: ':memory:', origin: webOrigin });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  t.after(() => new Promise(resolve => server.close(resolve)));
  const payload = JSON.stringify({ login: 'test_reader', password: password() });
  const register = host => new Promise((resolve, reject) => {
    const req = httpRequest({ hostname: '127.0.0.1', port: server.address().port,
      path: '/api/auth/register', method: 'POST', headers: {
        Host: host, Origin: webOrigin, 'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(payload),
      },
    }, res => { res.resume(); resolve(res); });
    req.on('error', reject);
    req.end(payload);
  });
  assert.equal((await register('unexpected.example')).statusCode, 400);
  const response = await register('bookshelf.example');
  assert.equal(response.statusCode, 201);
  assert.match(response.headers['set-cookie'][0], /^__Host-bookshelf_session=[a-f0-9]{64}; Path=\/; HttpOnly; SameSite=Strict; Max-Age=604800; Secure$/);
  assert.ok(response.headers['strict-transport-security']);
});

test('only the built web tree is served, including when a symlink points outside it', async t => {
  const dir = await mkdtemp(join(tmpdir(), 'bookshelf-static-'));
  t.after(() => rm(dir, { recursive: true }));
  const webRoot = join(dir, 'web');
  await mkdir(webRoot);
  await writeFile(join(webRoot, 'version.json'), '{"app":"bookshelf"}');
  await writeFile(join(dir, 'not-public.json'), '{"data":"test fixture"}');
  await symlink(join(dir, 'not-public.json'), join(webRoot, 'outside.json'));
  const { request } = await fixture(t, { webRoot });
  assert.equal((await request('/version.json')).status, 200);
  assert.equal((await request('/outside.json')).status, 404);
  assert.equal((await request('/data/bookshelf.sqlite')).status, 404);
});
