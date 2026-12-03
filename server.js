import express from 'express';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
const PORT = Number(process.env.PORT) || 3000;
const HOST = '0.0.0.0';

const BLOCKED_PREFIXES = [
  '/node_modules',
  '/supabase',
  '/docs',
  '/.git',
];

const BLOCKED_FILES = new Set([
  '/server.js',
  '/package.json',
  '/package-lock.json',
  '/metadata.json',
  '/README.md',
  '/.env',
  '/.env.example',
]);

app.use((req, res, next) => {
  const normalized = path.posix.normalize(req.path);
  if (
    BLOCKED_FILES.has(normalized) ||
    BLOCKED_PREFIXES.some((prefix) => normalized === prefix || normalized.startsWith(`${prefix}/`)) ||
    normalized.split('/').some((segment) => segment.startsWith('.'))
  ) {
    res.status(404).send('Not found');
    return;
  }
  next();
});

app.use(
  express.static(__dirname, {
    index: 'index.html',
    extensions: ['html'],
  }),
);

app.listen(PORT, HOST, () => {
  console.log(`SkipNight static server listening on http://${HOST}:${PORT}`);
});
