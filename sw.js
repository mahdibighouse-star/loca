// Loca service worker, one for both apps (/pro/ owner, /app/ renter, and the Moroccan /ma/pro/ and /ma/app/). Assets and the vendored scripts are cached on first
// use; pages and config.js are fetched fresh and fall back to the last copy when offline. Database and auth calls are
// never intercepted. Bump V to drop every old cache on the next load.
const V = 'loca-v2';
const SHELL = ['/pro/', '/app/', '/config.js', '/assets/theme.css', '/assets/fonts.css', '/assets/vendor/anime.iife.min.js'];
const CACHED_HOSTS = ['cdn.jsdelivr.net'];

self.addEventListener('install', e => { e.waitUntil(caches.open(V).then(c => c.addAll(SHELL)).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim())); });

const put = (req, res) => { if (res && res.ok || res && res.type === 'opaque') caches.open(V).then(c => c.put(req, res.clone())); return res; };
const cacheFirst = req => caches.match(req).then(m => m || fetch(req).then(res => put(req, res)));
const networkFirst = (req, fallback) => fetch(req).then(res => put(req, res)).catch(() => caches.match(req).then(m => m || (fallback && caches.match(fallback))));

self.addEventListener('fetch', e => {
  const req = e.request, url = new URL(req.url);
  if (req.method !== 'GET' || location.hostname === 'localhost') return;   // local preview always reads the files on disk
  if (url.origin !== location.origin) { if (CACHED_HOSTS.includes(url.host)) e.respondWith(cacheFirst(req)); return; }
  if (req.mode === 'navigate') { const p = url.pathname, fb = p.startsWith('/ma/app') ? '/ma/app/' : p.startsWith('/ma/') ? '/ma/pro/' : p.startsWith('/app') ? '/app/' : '/pro/';
    e.respondWith(networkFirst(req, fb)); return; }
  if (url.pathname.startsWith('/assets/')) { e.respondWith(cacheFirst(req)); return; }
  e.respondWith(networkFirst(req));
});
