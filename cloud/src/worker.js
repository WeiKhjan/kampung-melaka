// Kampung Malaysia — hosting and cloud saves.
//
//   GET  /index.wasm        the engine, stored compressed (the plain file is over the 25 MiB asset limit): Brotli for
//                           the browsers that take it, gzip for the rest
//   GET  /index.pck         the game's data: when it is over that limit too it is stored in pieces, sent here as one file
//   POST /api/save          body: the save (JSON)            -> {code, rev}     a new kampung code
//   PUT  /api/save/<code>?rev=N  body: the save (JSON)       -> {code, rev}     overwrite, if save N is still the newest;
//                                                            otherwise 409 {error: "newer", rev, time} and nothing changes.
//                                                            Without rev (older versions of the game) it always overwrites.
//   GET  /api/save/<code>                                    -> {code, rev, updated, data}
//   POST /api/board         body: {key?, name, parts, shot} -> {id, key, score, rank, of}   post or renew a kampung
//   GET  /api/board?n=50                                    -> {top: [{id, name, score, parts, updated, shot}], of}
//   GET  /api/board/<id>/shot                               -> the kampung's picture (JPEG)
//   DELETE /api/board/<id>  header x-admin-key              -> takes an entry off the board (only with ADMIN_KEY set)
//   POST /api/play          body: {id, game}                 -> 204             a browser is playing (sent every two minutes)
//   GET  /api/players                                        -> {games: {name: {now, today, days: [{date, players}]}}}   anonymous totals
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

// ---- how many people play ----
// The owner's other browser games report here too, so one place holds all the totals.
const GAMES = ["kampung", "qingchuan", "qingchuan2d", "tiganegara", "ashencrown"];
const PLAY_ID = /^[0-9a-f]{16}$/;    // random, made by the browser, new every day
const PLAYERS_PER_ADDRESS = 300;     // a school or a phone network can share one address
const NOW_SECONDS = 270;             // "playing now": heard from within two beats
const SHOW_DAYS = 14;
const myDay = (seconds) => Math.floor((seconds + 8 * 3600) / 86400);   // the day turns at midnight in Malaysia

async function played(request, env, now) {
  let id = "", game = "";
  try { const b = JSON.parse((await request.text()).slice(0, 200)); id = String(b.id || ""); game = String(b.game || ""); } catch { /* answered below */ }
  if (!PLAY_ID.test(id) || !GAMES.includes(game)) return json({ error: "bad_play" }, 400);
  const day = myDay(now);
  const known = await env.DB.prepare("UPDATE plays SET seen = ?4 WHERE day = ?1 AND game = ?2 AND id = ?3").bind(day, game, id, now).run();
  if (known.meta.changes === 0) {
    const row = await env.DB.prepare(
      "INSERT INTO play_limits (who, day, made) VALUES (?1, ?2, 1) ON CONFLICT (who, day) DO UPDATE SET made = made + 1 RETURNING made"
    ).bind(await who(request), day).first();
    if (row.made > PLAYERS_PER_ADDRESS) return json({ error: "slow_down" }, 429);
    const added = await env.DB.prepare("INSERT OR IGNORE INTO plays (day, game, id, seen) VALUES (?1, ?2, ?3, ?4)").bind(day, game, id, now).run();
    if (added.meta.changes === 1) {
      await env.DB.prepare("INSERT INTO play_days (day, game, players) VALUES (?1, ?2, 1) ON CONFLICT (day, game) DO UPDATE SET players = players + 1").bind(day, game).run();
    }
    if (Math.random() < 0.05) {
      await env.DB.batch([
        env.DB.prepare("DELETE FROM plays WHERE day < ?1").bind(day - 1),
        env.DB.prepare("DELETE FROM play_limits WHERE day < ?1").bind(day - 1),
      ]);
    }
  }
  return new Response(null, { status: 204, headers: CORS });
}

async function players(env, now) {
  const day = myDay(now);
  const [live, totals] = await env.DB.batch([
    env.DB.prepare("SELECT game, COUNT(*) AS n FROM plays WHERE day >= ?1 AND seen > ?2 GROUP BY game").bind(day - 1, now - NOW_SECONDS),
    env.DB.prepare("SELECT day, game, players FROM play_days WHERE day > ?1 AND day <= ?2 ORDER BY day").bind(day - SHOW_DAYS, day),
  ]);
  const games = {};
  for (const game of GAMES) {
    const rows = totals.results.filter((r) => r.game === game);
    const days = [];
    // from the first day that was counted, so that days before the counter existed are not shown as empty
    for (let d = rows.length ? rows[0].day : day; d <= day; d++) {
      days.push({ date: new Date(d * 86400000).toISOString().slice(0, 10), players: rows.find((r) => r.day === d)?.players || 0 });
    }
    games[game] = { now: live.results.find((r) => r.game === game)?.n || 0, today: days[days.length - 1].players, days };
  }
  return json({ games, timezone: "Asia/Kuala_Lumpur" });
}

// The totals are kept for 20 seconds, so a busy page does not read the database for every visitor.
async function playersKept(env, ctx, url, now) {
  const key = new Request(new URL("/api/players", url));
  const hit = await caches.default.match(key);
  if (hit) return new Response(hit.body, { headers: { ...Object.fromEntries(hit.headers), "cache-control": "no-store" } });
  const fresh = await players(env, now);
  const keep = new Response(fresh.clone().body, fresh);
  keep.headers.set("cache-control", "public, max-age=20");
  ctx.waitUntil(caches.default.put(key, keep));
  return fresh;
}

async function api(request, env, url, ctx) {
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
  const parts = url.pathname.split("/").filter(Boolean);   // ["api", "save", code?] or ["api", "board", id?, "shot"?]
  if (parts[1] === "board" && parts.length <= 4) return board(request, env, url, parts);
  if (parts.length === 2 && parts[1] === "play" && request.method === "POST") return played(request, env, Math.floor(Date.now() / 1000));
  if (parts.length === 2 && parts[1] === "players" && request.method === "GET") return playersKept(env, ctx, url, Math.floor(Date.now() / 1000));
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

// Does the visitor's browser have this very file already? (The etag may come back marked as weak, or among others.)
function has(request, etag) {
  const plain = (t) => t.trim().replace(/^W\//, "");
  return !!etag && (request.headers.get("if-none-match") || "").split(",").some((t) => plain(t) === plain(etag));
}

// The game's data (index.pck) grows with the game and can pass the 25 MiB limit as well. build.sh then cuts it into pieces
// and lists them in /index.pck.json {"size": bytes, "parts": n, "sum": SHA-256 of the whole}; here they go out one after another, as the one file the
// game asks for. While the data is small enough there is no list, and the file is served as it is.
async function pack(request, env, url, ctx) {
  const list = await env.ASSETS.fetch(new Request(new URL("/index.pck.json", url), { method: "GET" }));
  let m = null;
  if (list.ok) { try { m = await list.json(); } catch (e) { m = null; } }
  if (!m || !(m.parts > 0) || !(m.size > 0)) return env.ASSETS.fetch(request);
  const headers = {
    "content-type": "application/octet-stream",
    "content-length": String(m.size),
    "cache-control": "public, max-age=3600",
    // (the sum, for the list alone is the same for two builds of the same size)
    "etag": m.sum ? `"${m.sum}"` : "",
  };
  if (has(request, headers.etag)) return new Response(null, { status: 304, headers: { "cache-control": headers["cache-control"], "etag": headers.etag } });
  if (request.method === "HEAD") return new Response(null, { headers });
  // (on Cloudflare a stream of known length, so that the game can show how far the download is)
  const pipe = typeof FixedLengthStream === "function" ? new FixedLengthStream(m.size) : new TransformStream();
  const send = (async () => {
    for (let k = 0; k < m.parts; k++) {
      const part = await env.ASSETS.fetch(new Request(new URL(`/index.pck.part${k}`, url), { method: "GET" }));
      if (!part.ok || !part.body) throw new Error(`piece ${k} of the game's data is missing`);
      await part.body.pipeTo(pipe.writable, { preventClose: true });
    }
    await pipe.writable.close();
  })().catch((e) => pipe.writable.abort(e).catch(() => {}));
  if (ctx && ctx.waitUntil) ctx.waitUntil(send);
  return new Response(pipe.readable, { headers });
}

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    if (url.pathname.startsWith("/api/")) {
      try { return await api(request, env, url, ctx); }
      catch (e) { return json({ error: "server", detail: String(e && e.message || e) }, 500); }
    }
    if (url.pathname === "/index.wasm") {
      // what the visitor's browser takes: Cloudflare may have rewritten the header by the time it gets here
      const takes = String((request.cf && request.cf.clientAcceptEncoding) || request.headers.get("accept-encoding") || "");
      const stored = (ext) => env.ASSETS.fetch(new Request(new URL("/index.wasm." + ext, url), { method: "GET" }));
      let packed = /(^|[\s,])br\s*(;\s*q=(?!0(\.0*)?\s*(,|$))[^,]*)?\s*(,|$)/i.test(takes) ? await stored("br") : null;
      const how = packed && packed.ok ? "br" : "gzip";
      if (how === "gzip") packed = await stored("gz");   // (also when a build has no Brotli copy)
      if (!packed.ok) return packed;
      const etag = packed.headers.get("etag") || "";
      if (has(request, etag)) return new Response(null, { status: 304, headers: { "cache-control": "public, max-age=3600", "etag": etag, "vary": "accept-encoding" } });
      return new Response(request.method === "HEAD" ? null : packed.body, {
        encodeBody: "manual",   // the bytes are already compressed: pass them through untouched
        headers: {
          "content-type": "application/wasm",
          "content-encoding": how,
          "cache-control": "public, max-age=3600",
          "etag": etag,
          "vary": "accept-encoding",
        },
      });
    }
    if (url.pathname === "/index.pck") return pack(request, env, url, ctx);
    return env.ASSETS.fetch(request);
  },
};
