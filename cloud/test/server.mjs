// The Worker on this computer, for tests: Node's own SQLite stands in for D1. Nothing is kept.
//   node test/server.mjs [port]
// GET /test/log lists the requests; POST /test/lose makes the next PUT arrive but its answer get lost.
import { createServer } from "node:http";
import { DatabaseSync } from "node:sqlite";
import { readFileSync } from "node:fs";
import worker from "../src/worker.js";

// files: what the Web build holds, path -> bytes
export function makeEnv(files = {}) {
  const db = new DatabaseSync(":memory:");
  db.exec(readFileSync(new URL("../schema.sql", import.meta.url), "utf8"));
  const prepare = (sql) => ({
    args: [],
    bind(...a) { this.args = a; return this; },
    async first() { return db.prepare(sql).get(...this.args) ?? null; },
    async run() { return { meta: { changes: Number(db.prepare(sql).run(...this.args).changes) } }; },
  });
  return { DB: { prepare }, ASSETS: { fetch: async (q) => {
    const body = files[new URL(q.url).pathname];
    return body ? new Response(body, { headers: { etag: `"${body.length}"` } }) : new Response("", { status: 404 });
  } } };
}

if (process.argv[1] === new URL(import.meta.url).pathname) {
  const env = makeEnv(), log = [];
  let lose = false;
  createServer(async (q, r) => {
    const chunks = [];
    for await (const c of q) chunks.push(c);
    if (q.url === "/test/log") return r.end(JSON.stringify(log));
    if (q.url === "/test/lose") { lose = true; return r.end("{}"); }
    const a = await worker.fetch(new Request("http://localhost" + q.url, {
      method: q.method, headers: { "content-type": "application/json" }, body: chunks.length ? Buffer.concat(chunks) : undefined,
    }), env);
    log.push(`${q.method} ${q.url} ${a.status}`);
    if (lose && q.method === "PUT") { lose = false; return q.socket.destroy(); }
    r.writeHead(a.status, Object.fromEntries(a.headers));
    r.end(Buffer.from(await a.arrayBuffer()));
  }).listen(Number(process.argv[2] || 8799), "127.0.0.1", () => console.log("ready"));
}
