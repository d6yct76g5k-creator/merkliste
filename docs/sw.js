const C = "merkliste-v1";
const FILES = ["./", "index.html", "app.js", "style.css", "categorize.js", "fields.js", "manifest.webmanifest", "icon-180.png", "einrichten.html", "extract-snippet.js"];
self.addEventListener("install", e => e.waitUntil(caches.open(C).then(c => c.addAll(FILES)).then(() => self.skipWaiting())));
self.addEventListener("activate", e => e.waitUntil(self.clients.claim()));
self.addEventListener("fetch", e => {
  const u = new URL(e.request.url);
  if (u.origin !== location.origin || e.request.method !== "GET") return;
  // Erst Netz (für Updates), sonst Cache (offline)
  e.respondWith(fetch(e.request).then(r => { const copy = r.clone(); caches.open(C).then(c => c.put(e.request, copy)); return r; }).catch(() => caches.match(e.request, { ignoreSearch: true })));
});
