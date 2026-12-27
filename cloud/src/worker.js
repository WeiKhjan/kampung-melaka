// Kampung Malaysia — hosting and cloud saves.
//
//   GET  /index.wasm        the engine, stored gzip-compressed (the plain file is over the 25 MiB asset limit)
//   POST /api/save          body: the save (JSON)            -> {code, rev}     a new kampung code
//   PUT  /api/save/<code>   body: the save (JSON)            -> {code, rev}     overwrite
//   GET  /api/save/<code>                                    -> {code, rev, updated, data}
//   POST /api/board         body: {key?, name, parts, shot} -> {id, key, score, rank, of}   post or renew a kampung
//   GET  /api/board?n=50                                    -> {top: [{id, name, score, parts, updated, shot}], of}
//   GET  /api/board/<id>/shot                               -> the kampung's picture (JPEG)
//   DELETE /api/board/<id>  header x-admin-key              -> takes an entry off the board (only with ADMIN_KEY set)
//   everything else         static files of the Web build
//
// No accounts: the 12-letter code is the key. Limits keep the free tier safe from abuse.

const MAX_BYTES = 400 * 1024;        // one save; today's saves are a few tens of kB
const NEW_PER_DAY = 10;              // new codes per address per day
const WRITES_PER_DAY = 600;          // saves per address per day (the game saves at most every few minutes)
const POSTS_PER_DAY = 40;             // scoreboard posts per address per day
const SHOT_BYTES = 120 * 1024;       // a kampung's picture on the board (the game sends about 40 kB)
const NAME_MAX = 40;
const PARTS_MAX = 16;                // rows of a score breakdown
const BOARD_KEY = /^[A-HJ-NP-Z2-9]{16}$/;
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
  "access-control-allow-methods": "GET, POST, PUT, DELETE, OPTIONS",
  "access-control-allow-headers": "content-type, x-admin-key",
  "access-control-max-age": "86400",
};

function newCode(n = 12) {
  const r = crypto.getRandomValues(new Uint8Array(n));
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
async function allow(env, request, column, most, tag = "") {
  const id = (await who(request)) + tag;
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

// ---------- the scoreboard ----------

// A name as it may stand on the board: plain text on one line, no markup, not too long.
function cleanName(s) {
  if (typeof s !== "string") return "";
  return s.replace(/[\u0000-\u001f\u007f<>&"'`\\]/g, " ").replace(/\s+/g, " ").trim().slice(0, NAME_MAX);
}

// The score breakdown: {row: [value, points]}. The total is always worked out here, from the points.
function cleanParts(p) {
  if (!p || typeof p !== "object" || Array.isArray(p)) return null;
  const keys = Object.keys(p);
  if (keys.length === 0 || keys.length > PARTS_MAX) return null;
  const out = {};
  let score = 0;
  for (const k of keys) {
    const v = p[k];
    if (!/^[a-z_]{1,16}$/.test(k) || !Array.isArray(v) || v.length !== 2) return null;
    const value = Math.round(Number(v[0])), points = Math.round(Number(v[1]));
    if (!Number.isFinite(value) || !Number.isFinite(points) || points < 0 || points > 100000 || Math.abs(value) > 1e9) return null;
    out[k] = [value, points];
    score += points;
  }
  return { parts: out, score };
}

function readShot(b64) {
  if (typeof b64 !== "string" || b64.length === 0) return null;
  if (b64.length > SHOT_BYTES * 1.4) return { error: "too_big" };
  let bin;
  try { bin = atob(b64); } catch { return { error: "bad_shot" }; }
  if (bin.length > SHOT_BYTES) return { error: "too_big" };
  const bytes = new Uint8Array(bin.length);
  for (let k = 0; k < bin.length; k++) bytes[k] = bin.charCodeAt(k);
  if (bytes.length < 4 || bytes[0] !== 0xff || bytes[1] !== 0xd8 || bytes[2] !== 0xff) return { error: "bad_shot" };   // JPEG only
  return { bytes };
}

async function rankOf(env, score) {
  const above = await env.DB.prepare("SELECT COUNT(*) AS n FROM board WHERE score > ?1").bind(score).first();
  const all = await env.DB.prepare("SELECT COUNT(*) AS n FROM board").first();
  return { rank: above.n + 1, of: all.n };
}

async function board(request, env, url, parts) {
  const now = Math.floor(Date.now() / 1000);
  if (parts.length === 2 && request.method === "GET") {
    const n = Math.min(100, Math.max(1, Number(url.searchParams.get("n")) || 50));
    const rows = await env.DB.prepare(
      "SELECT id, name, score, parts, updated, shot IS NOT NULL AS shot FROM board ORDER BY score DESC, updated ASC LIMIT ?1").bind(n).all();
    const all = await env.DB.prepare("SELECT COUNT(*) AS n FROM board").first();
    return json({ of: all.n, top: rows.results.map((r) => ({ id: r.id, name: r.name, score: r.score, parts: JSON.parse(r.parts), updated: r.updated, shot: !!r.shot })) });
  }
  if (parts.length === 2 && request.method === "POST") {
    const len = Number(request.headers.get("content-length") || 0);
    if (len > SHOT_BYTES * 2) return json({ error: "too_big" }, 413);
    let d;
    try { d = JSON.parse(await request.text()); } catch { return json({ error: "not_json" }, 400); }
    if (!d || typeof d !== "object" || Array.isArray(d)) return json({ error: "not_json" }, 400);
    const name = cleanName(d.name);
    const p = cleanParts(d.parts);
    if (!name) return json({ error: "bad_name" }, 400);
    if (!p) return json({ error: "bad_parts" }, 400);
    const shot = readShot(d.shot);
    if (shot && shot.error) return json({ error: shot.error }, shot.error === "too_big" ? 413 : 400);
    if (!(await allow(env, request, "writes", POSTS_PER_DAY, ":board"))) return json({ error: "slow_down" }, 429);
    const text = JSON.stringify(p.parts);
    const key = typeof d.key === "string" ? d.key.toUpperCase() : "";
    if (BOARD_KEY.test(key)) {
      const row = shot
        ? await env.DB.prepare("UPDATE board SET name = ?2, score = ?3, parts = ?4, shot = ?5, updated = ?6 WHERE key = ?1 RETURNING id").bind(key, name, p.score, text, shot.bytes, now).first()
        : await env.DB.prepare("UPDATE board SET name = ?2, score = ?3, parts = ?4, updated = ?5 WHERE key = ?1 RETURNING id").bind(key, name, p.score, text, now).first();
      if (row) return json({ id: row.id, key, score: p.score, ...(await rankOf(env, p.score)) });
    }
    for (let k = 0; k < 4; k++) {
      const c = newCode(16);
      const r = await env.DB.prepare("INSERT OR IGNORE INTO board (key, name, score, parts, shot, created, updated) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?6) RETURNING id")
        .bind(c, name, p.score, text, shot ? shot.bytes : null, now).first();
      if (r) return json({ id: r.id, key: c, score: p.score, ...(await rankOf(env, p.score)) }, 201);
    }
    return json({ error: "try_again" }, 503);
  }
  const id = Number(parts[2]);
  if (!Number.isInteger(id) || id < 1) return json({ error: "not_found" }, 404);
  if (parts.length === 4 && parts[3] === "shot" && request.method === "GET") {
    const row = await env.DB.prepare("SELECT shot FROM board WHERE id = ?1").bind(id).first();
    if (!row || !row.shot) return json({ error: "no_picture" }, 404);
    return new Response(new Uint8Array(row.shot), { headers: { "content-type": "image/jpeg", "cache-control": "public, max-age=300", ...CORS } });
  }
  if (parts.length === 3 && request.method === "DELETE") {
    if (!env.ADMIN_KEY || request.headers.get("x-admin-key") !== env.ADMIN_KEY) return json({ error: "forbidden" }, 403);
    const r = await env.DB.prepare("DELETE FROM board WHERE id = ?1").bind(id).run();
    return json({ removed: r.meta.changes });
  }
  return json({ error: "method" }, 405);
}

async function api(request, env, url) {
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
  const parts = url.pathname.split("/").filter(Boolean);   // ["api", "save", code?] or ["api", "board", id?, "shot"?]
  if (parts[1] === "board" && parts.length <= 4) return board(request, env, url, parts);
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
    const row = await env.DB.prepare("UPDATE saves SET data = ?2, rev = rev + 1, updated = ?3 WHERE code = ?1 RETURNING rev").bind(code, s.text, now).first();
    if (!row) return json({ error: "no_such_code" }, 404);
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
