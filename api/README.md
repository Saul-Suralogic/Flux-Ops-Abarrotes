# Flux Ops API

Node.js 22+, TypeScript, Express. Independent from Electron.

From api/: npm install, npm run build, npm test, npm run dev.
GET /health reports HTTP liveness only, not database readiness.
For checkpoint 015-B install pg and @types/pg, then copy .env.example to .env.
Use a trusted private connection or SSH tunnel to PostgreSQL; do not expose a new public port.
DB_SSL defaults to true with certificate verification. Use false only for a trusted private connection or encrypted tunnel with a trusted remote leg.
Run npx tsx src/check-db.ts to verify database identity using a read-only query.
The pool is not yet wired into the HTTP server. No authentication, CORS, or commercial operations yet.
Never commit .env. Commit reviewed package.json and package-lock.json together.
