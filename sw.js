// Offline copy of Home (and the manual). Network first (so new versions show up right away),
// the saved copy only when there is no network (airplane mode, a tunnel).
// Each branch (live / stage / dev) registers its own sw.js, so each gets its own cache.
const CACHE = 'fcad-' + new URL(self.registration.scope).pathname;   // e.g. fcad-/fcad/dev/
const FILES = ['./', 'index.html', 'app.js', 'look.css', 'logo.png', 'manual/', 'manual/index.html'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));

self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  // Only this branch's own Home files; Fern calls, games and everything else go straight through.
  if (e.request.method !== 'GET' || url.origin !== location.origin || !FILES.some(f => url.pathname === new URL(f, self.registration.scope).pathname)) return;
  e.respondWith(
    fetch(e.request)
      .then(r => { const copy = r.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return r; })
      .catch(() => caches.match(e.request, { ignoreSearch: true }))
  );
});
