import { createBookshelfServer } from '../server/app.mjs';

const server = createBookshelfServer({ dbPath: ':memory:' });
server.listen(5176, '127.0.0.1');
