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

test("the game's data is sent whole from its parts", async () => {
  const parts = [new Uint8Array(70000).fill(1), new Uint8Array(70000).fill(2), new Uint8Array(123).fill(3)];
  const files = { "/index.pck.parts": JSON.stringify({ sizes: parts.map((p) => p.length) }) };
  parts.forEach((p, k) => { files["/index.pck." + k] = p; });
  const env = makeEnv();
  env.ASSETS = { fetch: async (q) => {
    const f = files[new URL(q.url).pathname];
    return f === undefined ? new Response("", { status: 404 }) : new Response(f, { headers: { etag: '"abc"' } });
  } };
  const r = await worker.fetch(new Request("http://x/index.pck"), env);
  assert.equal(r.status, 200);
  assert.equal(r.headers.get("content-length"), "140123");
  const got = new Uint8Array(await r.arrayBuffer());
  assert.equal(got.length, 140123);
  assert.deepEqual([got[0], got[69999], got[70000], got[139999], got[140000], got[140122]], [1, 1, 2, 2, 3, 3]);
  const head = await worker.fetch(new Request("http://x/index.pck", { method: "HEAD" }), env);
  assert.equal(head.headers.get("content-length"), "140123");
  const again = await worker.fetch(new Request("http://x/index.pck", { headers: { "if-none-match": r.headers.get("etag") } }), env);
  assert.equal(again.status, 304);
});

test("a small game data file is served as it is", async () => {
  const env = makeEnv();
  env.ASSETS = { fetch: async (q) => new URL(q.url).pathname === "/index.pck" ? new Response("whole") : new Response("", { status: 404 }) };
  const r = await worker.fetch(new Request("http://x/index.pck"), env);
  assert.equal(await r.text(), "whole");
});
