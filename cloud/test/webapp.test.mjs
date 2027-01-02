// The game as an app on the home screen: what webapp.py makes of Godot's files, and the service worker against a small
// stand-in for the browser's store.   npm test      (in a real browser: tools/test_page.js)
import { test } from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const cloud = fileURLToPath(new URL("..", import.meta.url));
const GODOT = `const CACHE_VERSION = '1|2';
const CACHED_FILES = ["index.html","index.js","index.offline.html","index.icon.png"];
const CACHEABLE_FILES = ["index.wasm","index.pck"];
`;

function built(page, worker = GODOT) {
  const dir = mkdtempSync(join(tmpdir(), "km-webapp-"));
  try {
    for (const f of ["icon-192.png", "icon-maskable-512.png"]) cpSync(join(cloud, "public", f), join(dir, f));
    writeFileSync(join(dir, "index.html"), page);
    writeFileSync(join(dir, "index.service.worker.js"), worker);
    for (const f of ["film-wide.mp4", "film-wide.webp"]) writeFileSync(join(dir, f), "");
    writeFileSync(join(dir, "index.manifest.json"), JSON.stringify({ display: "standalone", name: "Kampung Malaysia", start_url: "./index.html", icons: [{ src: "index.512x512.png", sizes: "512x512", type: "image/png" }] }));
    execFileSync("python3", [join(cloud, "webapp.py"), dir], { stdio: "pipe" });
    return { worker: readFileSync(join(dir, "index.service.worker.js"), "utf8"), manifest: JSON.parse(readFileSync(join(dir, "index.manifest.json"), "utf8")) };
  } finally {
    rmSync(dir, { recursive: true });
  }
}

// The worker, in a browser of a few lines: `net` answers for the server, null is no internet.
function run(source, stores = new Map()) {
  const at = (n) => new URL(typeof n === "string" ? n : n.url, "https://x/").href;
  const env = { net: () => null, asked: [] };
  const heard = {};
  const fetch = async (q) => {
    const path = new URL(at(q)).pathname;
    env.asked.push(path);
    const r = env.net(path);
    if (!r) throw new TypeError("no internet");
    return r;
  };
  const caches = {
    keys: async () => [...stores.keys()],
    delete: async (k) => stores.delete(k),
    open: async (k) => {
      if (!stores.has(k)) stores.set(k, new Map());
      const s = stores.get(k);
      return {
        match: async (n) => s.get(at(n))?.clone(),
        put: async (n, r) => { s.set(at(n), r); },
        delete: async (n) => s.delete(at(n)),
        addAll: async (all) => { for (const n of all) { const r = await fetch(n); if (!r.ok) throw new TypeError("not there"); s.set(at(n), r); } },
      };
    },
  };
  const self = { location: { href: "https://x/index.service.worker.js" }, registration: {}, addEventListener: (k, f) => { heard[k] = f; } };
  vm.runInNewContext(source, { self, caches, fetch, URL, Response, Promise, Request: class { constructor(n) { this.url = at(n); } } });
  const fire = async (kind, more = {}) => {
    const waits = [];
    let answer;
    heard[kind]({ ...more, waitUntil: (p) => waits.push(p), respondWith: (p) => { answer = p; } });
    const r = await answer;
    await Promise.all(waits);
    return r;
  };
  env.start = () => fire("install").then(() => fire("activate"));
  env.get = async (path, mode = "cors") => (await fire("fetch", { request: { url: "https://x" + path, method: "GET", mode } }))?.text();
  env.stores = stores;
  return env;
}
const server = (v) => (path) => path === "/index.html" ? Object.defineProperty(new Response("redirected"), "redirected", { value: true }) : new Response(`${v} ${path}`);

test("the manifest: a name that fits, the whole screen, one icon no phone cuts, no redirected start, the same app as before", () => {
  const m = built("page").manifest;
  assert.ok(m.short_name.length <= 12);
  assert.deepEqual([m.id, m.start_url, m.lang, m.display], ["index.html", "./", "ms", "standalone"]);
  assert.deepEqual(m.icons.map((i) => i.purpose), ["any", "any", "maskable"]);
});

test("the page is kept under its own address, never the redirected one, and opens without the internet by both names", async () => {
  const w = run(built("page").worker);
  w.net = server("one");
  await w.start();
  assert.ok(!w.asked.includes("/index.html") && !w.asked.includes("/index.offline.html"));
  for (const f of ["/index.js", "/index.wasm", "/index.pck"]) assert.equal(await w.get(f), "one " + f);
  w.net = () => null;
  for (const at of ["/", "/index.html", "/?utm=1"]) assert.equal(await w.get(at, "navigate"), "one /");
  for (const f of ["/index.js", "/index.wasm", "/index.pck"]) assert.equal(await w.get(f), "one " + f);
});

test("until all of it is kept the newest page comes, and without the internet the kept one, which says so", async () => {
  const w = run(built("page").worker);
  w.net = server("one");
  await w.start();
  w.net = server("two");
  assert.equal(await w.get("/", "navigate"), "two /");
  w.net = () => null;
  assert.equal(await w.get("/", "navigate"), "one /");
});

test("a new version has a store of its own; the old one goes", async () => {
  const a = built("page"), b = built("another page");
  assert.notEqual(a.worker, b.worker);
  const one = run(a.worker);
  one.net = server("one");
  await one.start();
  await one.get("/index.pck");
  one.stores.set("somebody else's", new Map());
  const two = run(b.worker, one.stores);
  two.net = server("two");
  await two.start();
  assert.equal(two.stores.size, 2);
  assert.ok(two.stores.has("somebody else's"));
  assert.equal(await two.get("/index.pck"), "two /index.pck");
});

test("the film behind the loading words is kept once the page has asked for it, and the game does not wait for it", async () => {
  const w = run(built("page").worker);
  w.net = server("one");
  await w.start();
  for (const f of ["/index.js", "/index.wasm", "/index.pck"]) await w.get(f);
  assert.ok(!w.asked.some((f) => f.startsWith("/film-")));
  w.net = () => null;
  assert.equal(await w.get("/", "navigate"), "one /");
  w.net = server("one");
  await w.get("/film-wide.mp4");
  w.net = () => null;
  assert.equal(await w.get("/film-wide.mp4"), "one /film-wide.mp4");
});

test("everything else goes its own way: saves, other pages, other addresses", async () => {
  const w = run(built("page").worker);
  w.net = server("one");
  await w.start();
  for (const [path, mode] of [["/api/save/ABC", "cors"], ["/privacy/", "navigate"], ["/index.pck?x=1", "cors"], [".evil/index.pck", "cors"]]) assert.equal(await w.get(path, mode), undefined);
});

test("a service worker of Godot's that looks different stops the build", () => {
  assert.throws(() => built("page", "const SOMETHING = 1;"));
});
