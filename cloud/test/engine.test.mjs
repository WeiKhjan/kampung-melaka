// How the engine (index.wasm) is sent.   npm test
import { test } from "node:test";
import assert from "node:assert/strict";
import { brotliCompressSync, brotliDecompressSync, gzipSync, gunzipSync } from "node:zlib";
import worker from "../src/worker.js";
import { makeEnv } from "./server.mjs";

const engine = Buffer.from("\0asm" + "the engine ".repeat(400));
const both = { "/index.wasm.gz": gzipSync(engine), "/index.wasm.br": brotliCompressSync(engine) };
async function get(files, accepts, cf) {
  const q = new Request("http://x/index.wasm", { headers: accepts === null ? {} : { "accept-encoding": accepts } });
  if (cf) Object.defineProperty(q, "cf", { value: cf });
  const r = await worker.fetch(q, makeEnv(files), {});
  return { how: r.headers.get("content-encoding"), type: r.headers.get("content-type"), vary: r.headers.get("vary"), body: Buffer.from(await r.arrayBuffer()), status: r.status };
}

test("a browser that takes Brotli gets the smaller copy, and it unpacks to the engine", async () => {
  for (const accepts of ["gzip, deflate, br", "br", "gzip, deflate, br, zstd", "br;q=1.0, gzip;q=0.8"]) {
    const r = await get(both, accepts);
    assert.equal(r.how, "br", accepts);
    assert.ok(brotliDecompressSync(r.body).equals(engine), accepts);
    assert.equal(r.type, "application/wasm");
    assert.match(r.vary, /accept-encoding/i);
  }
});

test("any other browser gets gzip, as before", async () => {
  for (const accepts of ["gzip, deflate", "gzip", "identity", "", null, "br;q=0, gzip", "brotli-ish, gzip"]) {
    const r = await get(both, accepts);
    assert.equal(r.how, "gzip", String(accepts));
    assert.ok(gunzipSync(r.body).equals(engine), String(accepts));
  }
});

test("what the visitor's browser said counts, not what the header became on the way", async () => {
  assert.equal((await get(both, "gzip, br", { clientAcceptEncoding: "gzip, deflate" })).how, "gzip");
  assert.equal((await get(both, "gzip", { clientAcceptEncoding: "gzip, deflate, br" })).how, "br");
});

test("a build without a Brotli copy still serves gzip; without any, not found", async () => {
  const r = await get({ "/index.wasm.gz": both["/index.wasm.gz"] }, "gzip, br");
  assert.equal(r.how, "gzip");
  assert.ok(gunzipSync(r.body).equals(engine));
  assert.equal((await get({}, "gzip, br")).status, 404);
});
