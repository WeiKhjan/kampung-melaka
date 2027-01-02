#!/usr/bin/env node
// The browser game's own page, in a real browser (Chromium): what it says can be done about the home screen, the browser's
// question after a tap, the manifest, whether what was put on the home screen starts without the internet and takes up
// a new version, and the film behind the loading words: that it goes on while the page's own thread is held up, and when it is
// left out. The engine is a small stand-in, so nothing has to be exported.
//   node tools/test_page.js          (wants Playwright with its Chromium; the build does not play it)
const fs = require('fs'), os = require('os'), path = require('path'), http = require('http'), crypto = require('crypto');
const { execFileSync } = require('child_process');
const { chromium } = require('playwright');
const root = path.join(__dirname, '..');
const work = fs.mkdtempSync(path.join(os.tmpdir(), 'km-page-'));
let failures = 0;
const ok = (good, what) => { console.log(`  ${good ? 'ok  ' : 'FAIL'}  ${what}`); failures += good ? 0 : 1; };

const ENGINE = (v) => `const VERSION_OF_ENGINE = '${v}';
class Engine {
	constructor(c) { this.c = c; }
	static getMissingFeatures() { return []; }
	preloadFile(f) { return fetch(f).then((r) => r.text()); }
	async startGame(o) {
		const pack = await this.preloadFile('index.pck');
		const wasm = await fetch('index.wasm').then((r) => r.text());
		await Godot({});
		if (!window.drip) o.onProgress(1, 1);
		if (window.hold) await window.hold(o);
		window.game = [document.querySelector('meta[name=v]').content, VERSION_OF_ENGINE, pack, wasm].join(' ');
		navigator.serviceWorker.register(this.c.serviceWorker);
	}
}
window.Godot = async () => ({ initFS: async () => undefined });`;

// What an export leaves, as far as the page, pages.py and webapp.py look at it; worked over as build.sh does it.
function site(v) {
	const dir = path.join(work, v);
	fs.cpSync(path.join(root, 'cloud', 'public'), dir, { recursive: true, filter: (f) => !f.includes('pics') });
	fs.cpSync(path.join(root, 'game', 'web', 'film'), dir, { recursive: true });
	const put = (f, t) => fs.writeFileSync(path.join(dir, f), t);
	const config = { executable: 'index', serviceWorker: 'index.service.worker.js', fileSizes: {} };
	const page = fs.readFileSync(path.join(root, 'game', 'web', 'shell.html'), 'utf8')
		.replace('$GODOT_CONFIG', JSON.stringify(config)).replace('$GODOT_THREADS_ENABLED', 'false').replace('$GODOT_URL', 'index.js')
		.replace('$GODOT_HEAD_INCLUDE', `<meta name="v" content="${v}"><link rel="manifest" href="index.manifest.json">`)
		.replace('$GODOT_SPLASH_COLOR', '#12191c').replace('$GODOT_SPLASH_CLASSES', '').replace('"$GODOT_SPLASH"', '"index.icon.png"').replace('$GODOT_PROJECT_NAME', 'Kampung Malaysia');
	if (page.includes('$GODOT')) throw new Error('something in shell.html is not filled in: ' + page.match(/\$GODOT\w*/));
	put('index.html', page);
	put('index.js', ENGINE(v));
	for (const f of ['index.wasm', 'index.pck', 'index.audio.worklet.js', 'index.audio.position.worklet.js', 'index.offline.html']) put(f, v);
	const icon = (n) => fs.readFileSync(path.join(root, 'game', 'icons', `icon-${n}.png`));
	put('index.icon.png', icon(180)); put('index.apple-touch-icon.png', icon(180));
	for (const n of [144, 180, 512]) put(`index.${n}x${n}.png`, icon(n));
	put('index.manifest.json', JSON.stringify({ background_color: '#121a1c', display: 'standalone', icons: [144, 180, 512].map((n) => ({ sizes: `${n}x${n}`, src: `index.${n}x${n}.png`, type: 'image/png' })), name: 'Kampung Malaysia', orientation: 'any', start_url: './index.html' }));
	put('index.service.worker.js', `const CACHE_VERSION = '${v}|1';
const CACHED_FILES = ["index.html","index.js","index.offline.html","index.icon.png","index.apple-touch-icon.png","index.audio.worklet.js","index.audio.position.worklet.js"];
const CACHEABLE_FILES = ["index.wasm","index.pck"];
`);
	execFileSync('python3', [path.join(root, 'cloud', 'pages.py'), dir]);
	execFileSync('python3', [path.join(root, 'cloud', 'webapp.py'), dir]);
	return dir;
}

// Cloudflare's way with files: "/index.html" is redirected to "/", and a file that has not changed is not sent again.
function serve() {
	const s = { dir: '', down: false, asked: [] };
	const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.webp': 'image/webp', '.mp4': 'video/mp4' };
	const server = http.createServer((q, a) => {
		const at = q.url.split('?')[0];
		if (s.down) return q.socket.destroy();
		s.asked.push(at);
		if (at === '/index.html') return a.writeHead(307, { location: '/' }).end();
		const f = path.join(s.dir, at === '/' ? 'index.html' : at);
		if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) return a.writeHead(404).end('no such file');
		const b = fs.readFileSync(f), etag = `"${crypto.createHash('md5').update(b).digest('hex')}"`;
		if (q.headers['if-none-match'] === etag) return a.writeHead(304, { etag }).end();
		a.writeHead(200, { 'content-type': TYPES[path.extname(f)] || 'application/octet-stream', etag, 'cache-control': 'public, max-age=0, must-revalidate' }).end(b);
	});
	return new Promise((done) => server.listen(0, () => { s.url = `http://localhost:${server.address().port}`; s.close = () => server.close(); done(s); }));
}

const IPHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko)';
const PIXEL = 'Mozilla/5.0 (Linux; Android 15; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko)';
const WINDOWS = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36';
const CHROME = PIXEL + ' Chrome/140.0.0.0 Mobile Safari/537.36';
const SAFARI = IPHONE + ' Version/18.5 Mobile/15E148 Safari/604.1';
const offer = () => window.addEventListener('DOMContentLoaded', () => {   // the browser's offer, long before the engine
	const e = new Event('beforeinstallprompt', { cancelable: true });
	window.offered = e;
	e.prompt = () => {
		window.tapped = navigator.userActivation.isActive;
		if (!window.tapped || window.sulks) return Promise.reject(new DOMException('must be called with a user gesture', 'NotAllowedError'));
		return Promise.resolve();
	};
	e.userChoice = new Promise((done) => { window.choose = (outcome) => done({ outcome }); });
	window.dispatchEvent(e);
});
const standalone = () => Object.defineProperty(navigator, 'standalone', { get: () => true });
const touch = () => Object.defineProperty(navigator, 'maxTouchPoints', { get: () => 5 });

(async () => {
	const s = await serve();
	const browser = await chromium.launch();
	const one = site('one'), two = site('two');
	s.dir = one;

	console.log('what the page says');
	for (const [who, userAgent, inits, want] of [
		['Chrome on Android, before its offer', CHROME, [], 'wait'],
		['Chrome on Android, with it', CHROME, [offer], 'ask'],
		['Samsung Internet, with it', PIXEL + ' SamsungBrowser/28.0 Chrome/130.0.0.0 Mobile Safari/537.36', [offer], 'ask'],
		['Firefox on Android', 'Mozilla/5.0 (Android 15; Mobile; rv:140.0) Gecko/140.0 Firefox/140.0', [], 'menu'],
		['Instagram on Android', PIXEL + ' Version/4.0 Chrome/140.0.0.0 Mobile Safari/537.36 Instagram 390.0.0.1 Android', [], 'inapp'],
		['another app on Android', 'Mozilla/5.0 (Linux; Android 15; Pixel 8; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/140.0.0.0 Mobile Safari/537.36', [], 'inapp'],
		['Safari on an iPhone', SAFARI, [touch], 'ios'],
		['Chrome on an iPhone', IPHONE + ' CriOS/140.0.0.0 Mobile/15E148 Safari/604.1', [touch], 'ios'],
		['Safari on an iPad', 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15', [touch], 'ios'],
		['Safari on a Mac', 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15', [], ''],
		['Facebook on an iPhone', IPHONE + ' Mobile/15E148 [FBAN/FBIOS;FBAV/520.0.0.38.101;FBDV/iPhone15,2]', [touch], 'inapp'],
		['WeChat on an iPhone', IPHONE + ' Mobile/15E148 MicroMessenger/8.0.60', [touch], 'inapp'],
		['Google\'s app on an iPhone', IPHONE + ' GSA/380.0 Mobile/15E148 Safari/604.1', [touch], 'inapp'],
		['the home screen of an iPhone', IPHONE + ' Mobile/15E148', [touch, standalone], 'app'],
		['a computer', WINDOWS, [], ''],
		['a computer whose browser offers it', WINDOWS, [offer], 'desk'],
		['WeChat on a computer', WINDOWS + ' MicroMessenger/7.0', [], ''],
	]) {
		const c = await browser.newContext({ userAgent });
		for (const i of inits) await c.addInitScript(i);
		const p = await c.newPage();
		await p.goto(s.url);
		const said = await p.evaluate(() => kmHome.tell());
		ok(said.split('|')[0] === want && said.split('|').length === 5, `${who}: ${said}`);
		if (inits.includes(offer)) ok(await p.evaluate(() => offered.defaultPrevented), '...and the browser does not put up a bar of its own');
		await c.close();
	}

	console.log('the browser\'s question, one picture after the tap, as the game gets to it');
	for (const [how, set, want] of [['accepted', () => choose('accepted'), 'yes'], ['dismissed', () => choose('dismissed'), 'no'], ['refused', () => 0, 'refused'], ['without a tap', null, 'refused']]) {
		const c = await browser.newContext({ userAgent: CHROME, hasTouch: true, isMobile: true, viewport: { width: 390, height: 844 } });
		await c.addInitScript(offer);
		const p = await c.newPage();
		await p.goto(s.url);
		await p.waitForFunction(() => window.game);
		await p.evaluate((refuse) => {
			window.sulks = refuse;
			const canvas = document.getElementById('canvas');
			kmReady();
			canvas.style.cssText = 'position:fixed;inset:0;width:100%;height:100%';
			for (const t of ['touchstart', 'touchend']) canvas.addEventListener(t, (e) => {   // (Godot takes every touch for itself)
				e.preventDefault();
				if (t === 'touchend') requestAnimationFrame(() => setTimeout(() => kmHome.ask(), 300));   // (a slow phone)
			}, { passive: false });
		}, how === 'refused');
		if (!set) await p.evaluate(() => setTimeout(() => kmHome.ask(), 6500));
		await p.waitForTimeout(6000);   // (what a script of ours does counts as a tap too, for five seconds)
		if (set) await p.touchscreen.tap(200, 400);
		await p.waitForTimeout(1000);
		if (set) await p.evaluate(set);
		await p.waitForTimeout(50);
		const r = await p.evaluate(() => [tapped, kmHome.tell()]);
		ok(r[0] === !!set && r[1].split('|')[1] === want, `${how}: counts as a tap: ${r[0]}, ${r[1]}`);
		ok(r[1].split('|')[0] === (want === 'refused' ? 'ask' : 'wait'), '...and the offer is used up when it was answered');
		if (want === 'yes') {
			await p.evaluate(() => window.dispatchEvent(new Event('appinstalled')));
			ok((await p.evaluate(() => kmHome.tell())).startsWith('have|'), 'then it is there');
		}
		await c.close();
	}

	console.log('the manifest, as the browser reads it');
	{
		const c = await browser.newContext({ userAgent: CHROME });
		const p = await c.newPage();
		await p.goto(s.url);
		const d = await c.newCDPSession(p);
		const m = await d.send('Page.getAppManifest');
		const j = JSON.parse(m.data);
		ok(m.errors.length === 0, `no errors ${JSON.stringify(m.errors)}`);
		const e = (await d.send('Page.getInstallabilityErrors')).installabilityErrors.filter((x) => x.errorId !== 'in-incognito');
		ok(e.length === 0, `it can be installed ${JSON.stringify(e)}`);
		ok(new URL(j.id, s.url).pathname === '/index.html', `the same app as the ones already out there: ${j.id}`);
		ok(j.short_name.length <= 12 && j.lang === 'ms' && j.icons.some((i) => i.purpose === 'maskable') && new URL(j.start_url, m.url).pathname === '/', `${j.short_name}, ${j.lang}, starts at ${j.start_url}`);
		for (const i of j.icons) {
			const b = fs.readFileSync(path.join(one, i.src));
			ok(i.sizes === `${b.readUInt32BE(16)}x${b.readUInt32BE(20)}`, `${i.src}: ${i.sizes}, ${i.purpose}`);
		}
		await c.close();
	}

	const open = async (c, at, stay = 700) => {   // the game opened and closed again: which page, engine and data it ran with
		const p = await c.newPage();
		try {
			await p.goto(s.url + at, { timeout: 10000 });
			await p.waitForFunction(() => window.game, null, { timeout: 10000 });
			await p.waitForTimeout(stay);
			return await p.evaluate(() => window.game);
		} catch (e) {
			return 'did not open: ' + e.message.split('\n')[0];
		} finally {
			await p.close();
		}
	};
	const ONE = 'one one one one', TWO = 'two two two two';
	console.log('a browser\'s tab');
	{
		const c = await browser.newContext();
		ok(await open(c, '/') === ONE && await open(c, '/') === ONE, 'opened twice');
		s.asked = [];
		ok(await open(c, '/') === ONE && !s.asked.includes('/index.pck') && !s.asked.includes('/index.wasm'), 'the third time nothing large is fetched');
		s.down = true;
		for (const at of ['/', '/index.html', '/?fbclid=abc']) ok(await open(c, at) === ONE, `without the internet: ${at}`);
		s.down = false;
		await c.close();
	}
	console.log('from the home screen of an iPhone, with a store of its own');
	{
		const c = await browser.newContext({ userAgent: IPHONE + ' Mobile/15E148' });
		await c.addInitScript(standalone);
		s.asked = [];
		ok(await open(c, '/') === ONE, 'the first start');
		ok(s.asked.filter((a) => a === '/index.pck').length === 1, 'the game is fetched once, not twice');
		s.down = true;
		ok(await open(c, '/') === ONE, 'the second start, without the internet');
		s.down = false;
		s.dir = two;
		ok(await open(c, '/', 4000) === ONE, 'a new version is there: this start still has the old one, all of it');
		const next = await open(c, '/');
		ok(next === TWO, `the next one has the new one, all of it: ${next}`);
		s.down = true;
		const then = await open(c, '/');
		ok(then === TWO, `and that one starts without the internet too: ${then}`);
		s.down = false;
		const p = await c.newPage();
		await p.goto(s.url);
		ok((await p.evaluate(() => caches.keys())).length === 1, 'the old one is not kept');
		await c.close();
		s.dir = one;
	}
	console.log('without the internet before all of it was kept');
	{
		const c = await browser.newContext({ locale: 'en-GB' });
		await open(c, '/');
		s.down = true;
		const p = await c.newPage();
		await p.goto(s.url).catch(() => {});
		await p.waitForTimeout(500);
		const text = await p.evaluate(() => document.body.innerText).catch(() => '');
		ok(text.includes('check your connection'), 'the page says so itself: ' + text.trim().split('\n')[0]);
		s.down = false;
		await c.close();
	}
	console.log('the film behind the loading words');
	{
		// what the page shows of it; and how many pictures the browser has put on the screen
		const look = () => {
			const v = document.getElementById('status-film'), i = document.getElementById('status-still');
			if (!v) return { gone: true };
			const q = v.getVideoPlaybackQuality();
			return { film: v.classList.contains('there') && !v.paused, still: i.classList.contains('there') && i.naturalWidth > 0, wide: (v.videoWidth || i.naturalWidth) > (v.videoHeight || i.naturalHeight),
				n: q.totalVideoFrames - q.droppedVideoFrames, lost: q.droppedVideoFrames, secs: v.duration, covers: v.getBoundingClientRect().width === innerWidth && v.getBoundingClientRect().height === innerHeight };
		};
		const film = '/film-wide.mp4';
		const start = async (options, init, arg) => {
			const c = await browser.newContext({ viewport: { width: 1280, height: 720 }, serviceWorkers: 'block', ...options });
			await c.addInitScript(() => { window.hold = () => new Promise((go) => { window.go = go; }); });   // (the engine has started only when the check says so)
			if (init) await c.addInitScript(init, arg);
			s.asked = [];
			const p = await c.newPage();
			await p.goto(s.url);
			await p.waitForTimeout(2500);
			return [c, p];
		};
		let [c, p] = await start({});
		let r = await p.evaluate(look);
		ok(r.film && r.still && r.wide && r.covers, `it plays, all over the page: ${JSON.stringify(r)}`);
		// the engine at work: the page's thread held up for 4 s, six times over, which is longer than one round of the film
		r = await p.evaluate((look) => new Promise((done) => {
			const q = eval('(' + look + ')');
			const out = [];
			const once = () => {
				const a = q(), t = performance.now();
				while (performance.now() - t < 4000);
				const b = q();
				out.push(Math.round((b.n - a.n) / 4));
				if (out.length < 6) setTimeout(once, 30); else done({ out, lost: b.lost });
			};
			once();
		}), look.toString());
		ok(Math.min(...r.out) >= 20, `and goes on while the page is held up, pictures a second in six stops of 4 s: ${r.out.join(', ')} (${r.lost} left out)`);
		await p.evaluate(() => { window.film = document.getElementById('status-film'); window.go(); });
		await p.waitForFunction(() => window.kmReady);
		await p.evaluate(() => kmReady());
		await p.waitForTimeout(700);
		r = await p.evaluate(() => ({ cover: !!document.getElementById('status'), film: document.querySelectorAll('video').length, src: film.currentSrc && film.hasAttribute('src'), at: film.readyState, note: localStorage.getItem('km-film') }));
		ok(!r.cover && r.film === 0 && !r.src && r.at === 0 && !r.note, `when the kampung stands nothing of it is left: ${JSON.stringify(r)}`);
		await p.reload();   // (here before: asked for at once; "save data" and the rest come first all the same)
		await p.waitForTimeout(1500);
		ok((await p.evaluate(look)).film, 'and at the next start it is there at once');
		await c.close();
		[c, p] = await start({ viewport: { width: 390, height: 844 } });
		r = await p.evaluate(look);
		ok(r.film && !r.wide && r.covers && s.asked.includes('/film-tall.mp4') && !s.asked.includes(film), `a phone held upright gets the upright one, and only that: ${JSON.stringify(r)}`);
		await c.close();
		for (const [why, options, init, arg] of [
			['"save data"', {}, () => Object.defineProperty(navigator, 'connection', { get: () => ({ saveData: true, effectiveType: '4g' }) })],
			['less movement is asked for', { reducedMotion: 'reduce' }],
			['the game is on its Saver', {}, () => localStorage.setItem('km-saver', '1')],
			['the page fell over while it played', {}, () => localStorage.setItem('km-film', 'playing')],
			['a slow line: 300 KB a second', {}, () => {
				window.drip = true;
				let n = 0;
				window.hold = (o) => new Promise(() => setInterval(() => o.onProgress(Math.min(n += 30000, 9e6), 9e6), 100));
			}],
		]) {
			[c, p] = await start(options, init, arg);
			r = await p.evaluate(look);
			ok(!r.film && r.still && !s.asked.includes(film), `${why}: the still, and the film is not even asked for`);
			await c.close();
		}
		[c, p] = await start({}, () => { HTMLMediaElement.prototype.play = () => Promise.reject(new DOMException('no', 'NotAllowedError')); });
		r = await p.evaluate(look);
		ok(!r.film && r.still, 'a browser that will not play it: the still');
		await c.close();
		// a silent game: the cover goes by itself, but not while the game gives signs of life
		[c, p] = await start({}, () => { const every = window.setInterval; window.setInterval = (f, ms) => every(f, ms === 1000 ? 20 : ms); });   // (seconds of 20 ms)
		await p.evaluate(() => window.go());
		await p.waitForFunction(() => window.kmStep);
		const alive = await p.evaluate(() => new Promise((done) => { let k = 0; const t = setInterval(() => { kmStep(); if ((k += 1) > 40) { clearInterval(t); done(!document.getElementById('status').classList.contains('gone')); } }, 100); }));
		await p.waitForTimeout(2200);
		ok(alive && !(await p.evaluate(() => document.getElementById('status'))), 'the cover stays while the game gives signs of life, and goes when none come');
		await c.close();
	}
	await browser.close();
	s.close();
	fs.rmSync(work, { recursive: true });
	console.log(`Page checks finished with ${failures} failures`);
	process.exit(failures ? 1 : 0);
})();
