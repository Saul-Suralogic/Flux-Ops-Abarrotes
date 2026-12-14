import { createApp } from './app.js';
import { loadEnv } from './config/env.js';

const env = loadEnv();
const server = createApp().listen(env.PORT, env.HOST, () => {
  console.log(`Flux Ops API listening on http://${env.HOST}:${env.PORT}`);
});
server.on('error', (error) => {
  console.error('HTTP server failed:', error.message);
  process.exitCode = 1;
});
let stopping = false;
function shutdown() {
  if (stopping) return;
  stopping = true;
  const timeout = setTimeout(() => process.exit(1), 10000);
  timeout.unref();
  server.close((error) => {
    clearTimeout(timeout);
    if (error) process.exitCode = 1;
  });
}
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
