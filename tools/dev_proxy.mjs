import http from 'node:http';
import https from 'node:https';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createStaticHandler } from './static_handler.mjs';

const HOST = '127.0.0.1';
const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const webRoot = path.resolve(projectRoot, 'client', 'build', 'web');

function resolveConfig() {
  const rawPort = process.env.PROXY_PORT ?? '8090';
  const port = Number.parseInt(rawPort, 10);
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error(`Invalid PROXY_PORT: ${rawPort}`);
  }

  const rawBackend = process.env.BACKEND_ORIGIN ?? 'http://127.0.0.1:8080';
  const backendUrl = new URL(rawBackend);
  if (backendUrl.protocol !== 'http:' && backendUrl.protocol !== 'https:') {
    throw new Error(`Invalid BACKEND_ORIGIN protocol: ${rawBackend}`);
  }
  return { port, backendUrl };
}

const { port, backendUrl } = resolveConfig();
const serveStatic = createStaticHandler(webRoot, '/');

function proxyRequest(req, res) {
  const started = Date.now();
  const transport = backendUrl.protocol === 'https:' ? https : http;
  const proxyReq = transport.request(
    {
      hostname: backendUrl.hostname,
      port: backendUrl.port || (backendUrl.protocol === 'https:' ? 443 : 80),
      path: req.url,
      method: req.method,
      headers: { ...req.headers, host: backendUrl.host },
    },
    (proxyRes) => {
      const elapsed = Date.now() - started;
      console.log(`PROXY ${req.method} ${req.url} -> ${proxyRes.statusCode} ${elapsed}ms`);
      res.writeHead(proxyRes.statusCode ?? 502, proxyRes.headers);
      proxyRes.pipe(res);
    },
  );
  proxyReq.on('error', (error) => {
    console.log(`PROXY_ERROR ${req.method} ${req.url} ${error.code ?? error.message}`);
    if (!res.headersSent) {
      res.writeHead(502, { 'Content-Type': 'text/plain; charset=utf-8' });
    }
    res.end('Bad Gateway');
  });
  req.pipe(proxyReq);
}

const server = http.createServer((req, res) => {
  const requestUrl = req.url ?? '/';
  if (requestUrl.startsWith('/api/') || requestUrl.startsWith('/images/')) {
    proxyRequest(req, res);
    return;
  }
  serveStatic(req, res);
});

server.listen(port, HOST, () => {
  console.log(`PROXY_LISTENING http://${HOST}:${port} -> ${backendUrl.origin}`);
  console.log(`WEB_ROOT ${webRoot}`);
});
