# Flux Ops API

Checkpoint 014.1. Node.js 22+, TypeScript, Express. Independent from Electron.

From api/: npm install, npm run build, npm test, npm run dev.
Copy .env.example to .env if custom settings are needed. Defaults to 127.0.0.1:3001.
GET /health reports HTTP liveness only, not database readiness.
No database connection, authentication, CORS, or commercial operations yet.
Do not expose publicly at this checkpoint. Commit the generated package-lock.json after installation and review. Never commit .env.
