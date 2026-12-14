import express, { type ErrorRequestHandler } from 'express';
import helmet from 'helmet';

export function createApp(checkReady?: () => Promise<void>) {
  const app = express();
  app.disable('x-powered-by');
  app.use(helmet());
  app.use(express.json({ limit: '100kb' }));
  app.get('/health', (_req, res) => {
    res.set('Cache-Control', 'no-store').json({ status: 'ok', service: 'flux-ops-api' });
  });
  app.get('/ready', async (_req, res) => {
    res.set('Cache-Control', 'no-store');
    try {
      if (!checkReady) throw new Error('Database unavailable');
      await checkReady();
      res.json({ status: 'ready' });
    } catch {
      res.status(503).json({ status: 'unavailable' });
    }
  });
  app.use((_req, res) => {
    res.status(404).json({ error: 'NOT_FOUND' });
  });
  const errorHandler: ErrorRequestHandler = (err, _req, res, next) => {
    if (res.headersSent) { next(err); return; }
    if (err?.type === 'entity.parse.failed') {
      res.status(400).json({ error: 'INVALID_JSON' }); return;
    }
    if (err?.type === 'entity.too.large') {
      res.status(413).json({ error: 'PAYLOAD_TOO_LARGE' }); return;
    }
    console.error('Unhandled HTTP error');
    res.status(500).json({ error: 'INTERNAL_ERROR' });
  };
  app.use(errorHandler);
  return app;
}
