// Keeps the game on the phone, so that it opens from the home screen without the internet. webapp.py puts this in the place
// of the one Godot writes (index.service.worker.js) and fills in the version and the files.
//
// Godot's own one cannot open the game here once it has everything: it keeps "index.html", which this server answers with
// a redirect to "/", and a browser refuses a page that was redirected on its way into the store. An installed game then
// failed at every start, and "/" was never kept at all. This one keeps the page itself, under one name for both addresses.
//
// One version, one store: the page, the engine and the game's data always belong together. A new version is fetched
// into a store of its own beside the old one and takes over when the game is opened the next time (a tab that is playing
// keeps what it has); then the old store is thrown away.
const VERSION = '@VERSION@';
const PREFIX = 'Kampung Malaysia-sw-cache-';   // (as Godot's: so the stores it left behind go too)
const STORE = PREFIX + VERSION;
const AT_ONCE = @AT_ONCE@;   // small: fetched when this version is first seen
const LATER = @LATER@;   // large: kept when the game itself asks for them
const EXTRA = @EXTRA@;   // the film behind the loading words: kept when the page asks for it, and the game opens as well without it
const PAGE = './';
const HOME = new URL('./', self.location.href);

self.addEventListener('install', (event) => {
	event.waitUntil(caches.open(STORE).then((store) => store.addAll([PAGE, ...AT_ONCE].map((name) => new Request(name, { cache: 'no-cache' })))));
});

self.addEventListener('activate', (event) => {
	event.waitUntil((async () => {
		for (const key of await caches.keys()) {
			if (key.startsWith(PREFIX) && key !== STORE) {
				await caches.delete(key);
			}
		}
		if (self.registration.navigationPreload) {   // (Godot's one had it on, and it stays on until somebody says otherwise)
			await self.registration.navigationPreload.disable();
		}
	})());
});

// The page: the kept one when all that belongs to it is kept as well, otherwise the newest. Without the internet the
// kept one comes in any case: it says itself, in the player's language, that the connection is missing.
async function page(event) {
	const store = await caches.open(STORE);
	const kept = await store.match(PAGE);
	if (kept && (await Promise.all(LATER.map((name) => store.match(name)))).every(Boolean)) {
		return kept;
	}
	try {
		return await fetch(event.request);
	} catch (err) {
		return kept || Response.error();
	}
}

async function file(event, name) {
	const store = await caches.open(STORE);
	const kept = await store.match(name);
	if (kept) {
		return kept;
	}
	const answer = await fetch(event.request);
	if (answer.status === 200 && !answer.redirected) {
		event.waitUntil(store.put(name, answer.clone()).catch(() => store.delete(name)));   // (no room, or the page was left: the next time)
	}
	return answer;
}

self.addEventListener('fetch', (event) => {
	const url = new URL(event.request.url);
	if (event.request.method !== 'GET' || url.origin !== HOME.origin || !url.pathname.startsWith(HOME.pathname)) {
		return;
	}
	const name = url.pathname.slice(HOME.pathname.length);
	if (event.request.mode === 'navigate') {
		if (name === '' || name === 'index.html') {
			event.respondWith(page(event));
		}
	} else if (url.search === '' && (AT_ONCE.includes(name) || LATER.includes(name) || EXTRA.includes(name))) {
		event.respondWith(file(event, name));
	}
});

// What the page may ask for: 'claim' by the game's page (shell.html), the other two by Godot's JavaScriptBridge.
self.addEventListener('message', (event) => {
	if (event.origin !== self.origin) {
		return;
	}
	if (event.data === 'claim') {
		event.waitUntil(self.skipWaiting().then(() => self.clients.claim()));
	} else if (event.data === 'clear') {
		event.waitUntil(caches.delete(STORE));
	} else if (event.data === 'update') {
		event.waitUntil(self.skipWaiting().then(() => self.clients.claim()).then(() => self.clients.matchAll()).then((all) => all.forEach((c) => c.navigate(c.url))));
	}
});
