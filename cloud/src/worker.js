// Kampung Malaysia — hosting and cloud saves.
//
//   GET  /index.wasm        the engine, stored gzip-compressed (the plain file is over the 25 MiB asset limit)
//   POST /api/save          body: the save (JSON)            -> {code, rev}     a new kampung code
//   PUT  /api/save/<code>?rev=N  body: the save (JSON)       -> {code, rev}     overwrite, if save N is still the newest;
//                                                            otherwise 409 {error: "newer", rev, time} and nothing changes.
//                                                            Without rev (older versions of the game) it always overwrites.
//   GET  /api/save/<code>                                    -> {code, rev, updated, data}
//   everything else         static files of the Web build
//
// No accounts: the 12-letter code is the key. Limits keep the free tier safe from abuse.

const MAX_BYTES = 400 * 1024;        // one save; today's saves are a few tens of kB
const NEW_PER_DAY = 10;              // new codes per address per day
const WRITES_PER_DAY = 600;          // saves per address per day (the game saves at most every few minutes)
const LETTERS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";   // no 0 O 1 I: easy to read out and type
const CODE = /^[A-HJ-NP-Z2-9]{12}$/;

const json = (obj, status = 200) =>
  new Response(JSON.stringify(obj), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store", ...CORS },
  });

// The Android and iOS apps call from no web origin; browsers call from the game's own address.
const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET, POST, PUT, OPTIONS",
  "access-control-allow-headers": "content-type",
  "access-control-max-age": "86400",
};

function newCode() {
  const r = crypto.getRandomValues(new Uint8Array(12));
  let s = "";
  for (const b of r) s += LETTERS[b % 32];
  return s;
}

async function who(request) {
  const ip = request.headers.get("cf-connecting-ip") || "local";
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode("kampung:" + ip));
  return [...new Uint8Array(d).slice(0, 12)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

// Counts one action against today's allowance; false when the allowance is used up.
async function allow(env, request, column, most) {
  const id = await who(request);
  const day = Math.floor(Date.now() / 86400000);
  const row = await env.DB.prepare(
    `INSERT INTO limits (who, day, ${column}) VALUES (?1, ?2, 1)
     ON CONFLICT (who, day) DO UPDATE SET ${column} = ${column} + 1 RETURNING ${column} AS n`
  ).bind(id, day).first();
  if (Math.random() < 0.02) await env.DB.prepare("DELETE FROM limits WHERE day < ?1").bind(day - 1).run();
  return row.n <= most;
}

// The body must be a JSON object that looks like a kampung save, within the size limit.
async function readSave(request) {
  const len = Number(request.headers.get("content-length") || 0);
  if (len > MAX_BYTES) return { error: "too_big", status: 413 };
  const text = await request.text();
  if (new TextEncoder().encode(text).length > MAX_BYTES) return { error: "too_big", status: 413 };
  let d;
  try { d = JSON.parse(text); } catch { return { error: "not_json", status: 400 }; }
  if (!d || typeof d !== "object" || Array.isArray(d) || !("res" in d) || !("blds" in d)) return { error: "not_a_save", status: 400 };
  return { text };
}

async function api(request, env, url) {
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
  const parts = url.pathname.split("/").filter(Boolean);   // ["api", "save", code?]
  if (parts[1] !== "save" || parts.length > 3) return json({ error: "not_found" }, 404);
  const code = (parts[2] || "").toUpperCase();
  const now = Math.floor(Date.now() / 1000);

  if (request.method === "POST" && !code) {
    const s = await readSave(request);
    if (s.error) return json({ error: s.error }, s.status);
    if (!(await allow(env, request, "made", NEW_PER_DAY))) return json({ error: "slow_down" }, 429);
    for (let k = 0; k < 4; k++) {
      const c = newCode();
      const r = await env.DB.prepare("INSERT OR IGNORE INTO saves (code, data, rev, created, updated) VALUES (?1, ?2, 1, ?3, ?3)").bind(c, s.text, now).run();
      if (r.meta.changes === 1) return json({ code: c, rev: 1 }, 201);
    }
    return json({ error: "try_again" }, 503);
  }
  if (!CODE.test(code)) return json({ error: "bad_code" }, 400);

  if (request.method === "GET") {
    const row = await env.DB.prepare("SELECT data, rev, updated FROM saves WHERE code = ?1").bind(code).first();
    if (!row) return json({ error: "no_such_code" }, 404);
    return json({ code, rev: row.rev, updated: row.updated, data: JSON.parse(row.data) });
  }
  if (request.method === "PUT") {
    const s = await readSave(request);
    if (s.error) return json({ error: s.error }, s.status);
    if (!(await allow(env, request, "writes", WRITES_PER_DAY))) return json({ error: "slow_down" }, 429);
    const seen = /^[1-9]\d{0,8}$/.test(url.searchParams.get("rev") || "") ? Number(url.searchParams.get("rev")) : null;
    const row = await env.DB.prepare(
      "UPDATE saves SET data = ?2, rev = rev + 1, updated = ?3 WHERE code = ?1 AND (?4 IS NULL OR rev = ?4) RETURNING rev"
    ).bind(code, s.text, now, seen).first();
    if (!row) {   // time: when the newest save was made, so that a device can tell a save of its own
      const there = await env.DB.prepare("SELECT rev, json_extract(data, '$.time') AS time FROM saves WHERE code = ?1").bind(code).first();
      return there ? json({ error: "newer", rev: there.rev, time: there.time }, 409) : json({ error: "no_such_code" }, 404);
    }
    return json({ code, rev: row.rev });
  }
  return json({ error: "method" }, 405);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname.startsWith("/api/")) {
      try { return await api(request, env, url); }
      catch (e) { return json({ error: "server", detail: String(e && e.message || e) }, 500); }
    }
    if (url.pathname === "/index.wasm") {
      const packed = await env.ASSETS.fetch(new Request(new URL("/index.wasm.gz", url), { method: "GET" }));
      if (!packed.ok) return packed;
      return new Response(request.method === "HEAD" ? null : packed.body, {
        encodeBody: "manual",   // the bytes are already gzip: pass them through untouched
        headers: {
          "content-type": "application/wasm",
          "content-encoding": "gzip",
          "cache-control": "public, max-age=3600",
          "etag": packed.headers.get("etag") || "",
          "vary": "accept-encoding",
        },
      });
    }
    return env.ASSETS.fetch(request);
  },
};
