// The save API.   npm test
import { test } from "node:test";
import assert from "node:assert/strict";
import worker from "../src/worker.js";
import { makeEnv } from "./server.mjs";

const save = (time, pop = 4) => ({ res: {}, blds: [], pop, time });
function client() {
  const env = makeEnv();
  return async (method, path, body) => {
    const r = await worker.fetch(new Request("http://x/api/save" + path, { method, body: body && JSON.stringify(body) }), env);
    return { status: r.status, ...(await r.json()) };
  };
}

test("a kampung gets a code, is saved over and loaded", async () => {
  const call = client();
  const a = await call("POST", "", save(1.5));
  assert.equal(a.status, 201);
  assert.match(a.code, /^[A-HJ-NP-Z2-9]{12}$/);
  assert.equal(a.rev, 1);
  assert.equal((await call("PUT", `/${a.code}?rev=1`, save(2.5, 9))).rev, 2);
  const g = await call("GET", "/" + a.code);
  assert.equal(g.rev, 2);
  assert.equal(g.data.pop, 9);
});

test("a device that has not seen the newest save changes nothing", async () => {
  const call = client();
  const { code } = await call("POST", "", save(1.5));
  await call("PUT", `/${code}?rev=1`, save(1798392380.14614, 9));   // another device
  const late = await call("PUT", `/${code}?rev=1`, save(3.5, 5));
  assert.equal(late.status, 409);
  assert.equal(late.error, "newer");
  assert.equal(late.rev, 2);
  assert.equal(late.time, 1798392380.14614);
  assert.equal((await call("GET", "/" + code)).data.pop, 9);
});

test("without rev it overwrites: older versions of the game, and a player who chose this one", async () => {
  const call = client();
  const { code } = await call("POST", "", save(1.5));
  await call("PUT", `/${code}?rev=1`, save(2.5, 9));
  assert.equal((await call("PUT", "/" + code, save(3.5, 5))).rev, 3);
  assert.equal((await call("PUT", `/${code}?rev=x'`, save(3.5, 6))).rev, 4);
});

test("codes that do not exist, and bodies that are no save", async () => {
  const call = client();
  assert.equal((await call("PUT", "/AAAAAAAAAAAA?rev=3", save(1))).status, 404);
  assert.equal((await call("PUT", "/AAAAAAAAAAAA", save(1))).status, 404);
  assert.equal((await call("GET", "/nope")).status, 400);
  assert.equal((await call("POST", "", { hello: 1 })).status, 400);
});

// The game's data in pieces (index.pck over Cloudflare's per-file limit).
function site(files) {
  const env = makeEnv();
  env.ASSETS = { fetch: async (q) => {
    const p = new URL(q.url).pathname;
    return p in files ? new Response(q.method === "HEAD" ? null : files[p], { headers: { etag: '"e1"' } }) : new Response("", { status: 404 });
  } };
  return (path, method = "GET") => worker.fetch(new Request("http://x" + path, { method }), env);
}
const bytes = (n, from) => Uint8Array.from({ length: n }, (_, k) => (from + k * 7) % 251);

test("the game's data stored in pieces arrives as one file, in order", async () => {
  const a = bytes(70000, 1), b = bytes(70000, 2), c = bytes(123, 3);
  const get = site({ "/index.pck.json": JSON.stringify({ size: 140123, parts: 3 }), "/index.pck.part0": a, "/index.pck.part1": b, "/index.pck.part2": c });
  const r = await get("/index.pck");
  assert.equal(r.status, 200);
  assert.equal(r.headers.get("content-length"), "140123");
  const got = new Uint8Array(await r.arrayBuffer());
  assert.deepEqual(got, Uint8Array.from([...a, ...b, ...c]));
  const h = await get("/index.pck", "HEAD");
  assert.equal(h.status, 200);
  assert.equal(h.headers.get("content-length"), "140123");
  assert.equal((await h.arrayBuffer()).byteLength, 0);
});

test("the game's data in one piece is served as it is", async () => {
  const whole = bytes(5000, 9);
  const r = await site({ "/index.pck": whole })("/index.pck");
  assert.equal(r.status, 200);
  assert.deepEqual(new Uint8Array(await r.arrayBuffer()), whole);
  assert.equal((await site({})("/index.pck")).status, 404);
});

test("a missing piece breaks the download instead of passing for the whole file", async () => {
  const get = site({ "/index.pck.json": JSON.stringify({ size: 200, parts: 2 }), "/index.pck.part0": bytes(100, 1) });
  const r = await get("/index.pck");
  await assert.rejects(r.arrayBuffer());
});

// A visitor who has the files already asks whether they are still the newest.
test("what the browser has and is still the newest is not sent again; a new build of the same size is", async () => {
  const part = bytes(100, 1);
  const visit = async (sum, path, tag) => {
    const env = makeEnv();
    const files = { "/index.pck.json": JSON.stringify({ size: 100, parts: 1, sum }), "/index.pck.part0": part, "/index.wasm.gz": part };
    env.ASSETS = { fetch: async (q) => {
      const p = new URL(q.url).pathname;
      return p in files ? new Response(files[p], { headers: { etag: '"engine-1"' } }) : new Response("", { status: 404 });
    } };
    const r = await worker.fetch(new Request("http://x" + path, { headers: tag ? { "if-none-match": tag } : {} }), env);
    // (a browser that keeps the game an hour unasked hands the old one to the new version's store: it always asks, and a 304 is the answer)
    assert.equal(r.headers.get("cache-control"), "public, no-cache", path);
    return { status: r.status, tag: r.headers.get("etag"), length: (await r.arrayBuffer()).byteLength };
  };
  for (const path of ["/index.pck", "/index.wasm"]) {
    const first = await visit("aaa", path);
    assert.equal(first.status, 200);
    assert.equal(first.length, 100);
    for (const tag of [first.tag, "W/" + first.tag, '"x", ' + first.tag]) {
      const again = await visit("aaa", path, tag);
      assert.equal(again.status, 304, path + " " + tag);
      assert.equal(again.length, 0);
    }
    assert.equal((await visit("aaa", path, '"other"')).status, 200);
  }
  const old = await visit("aaa", "/index.pck");
  assert.equal((await visit("bbb", "/index.pck", old.tag)).status, 200);
});
