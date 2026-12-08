import { mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { createBookshelfServer } from './app.mjs';

const port = Number(process.env.PORT ?? 5173);
const origin = process.env.BOOKSHELF_ORIGIN ?? `http://localhost:${port}`;
const host = process.env.BOOKSHELF_HOST ?? '127.0.0.1';
if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('Invalid PORT.');
if (!origin.startsWith('https://') && !['127.0.0.1', '::1'].includes(host)) {
  throw new Error('Public servers require BOOKSHELF_ORIGIN with HTTPS.');
}
const dbPath = resolve(process.env.BOOKSHELF_DATABASE ?? 'data/bookshelf.sqlite');
mkdirSync(dirname(dbPath), { recursive: true, mode: 0o700 });
process.umask(0o077);
const server = createBookshelfServer({ dbPath, origin });
server.listen(port, host, () => console.log(`Книжная полка: ${origin}`));
