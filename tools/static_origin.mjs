import http from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createStaticHandler } from './static_handler.mjs';

const HOST = '127.0.0.1';
const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const webRoot = path.resolve(projectRoot, 'client', 'build', 'web');

const rawPort = process.env.STATIC_PORT ?? '8091';
const port = Number.parseInt(rawPort, 10);
if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error(`Invalid STATIC_PORT: ${rawPort}`);
}

const serveStatic = createStaticHandler(webRoot, '/');
const server = http.createServer((req, res) => {
  serveStatic(req, res);
});

server.listen(port, HOST, () => {
  console.log(`STATIC_ORIGIN_LISTENING http://${HOST}:${port}`);
  console.log(`WEB_ROOT ${webRoot}`);
});
