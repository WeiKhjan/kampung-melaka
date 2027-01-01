# Kampung Malaysia on Cloudflare

One Worker serves the browser game and keeps cloud saves (no accounts: each kampung gets a 12-letter code).

- `src/worker.js` — static files, the compressed engine at `/index.wasm`, the game's data at `/index.pck` (in one piece or several), and the save API (`/api/save`).
- Players: the game page tells `/api/play` that somebody is playing (the game and a random number, new every day; Qingchuan and Tiga Negara report here too, see `GAMES` in `src/worker.js`); `/api/players` gives the totals shown on weikhjan.aitomate.it.com/play/. Browser only: the Android, Windows and Mac apps are not counted.
- `schema.sql` — the D1 database (saves + daily limits).
- `build.sh` — turns the Web build into `./site`.
- `webapp.py`, `service.worker.js` — the game as an app on a phone's home screen: `build.sh` completes Godot's manifest with the one and puts the other in the place of Godot's service worker, which could not open the game here once it had kept all of it (why: at its top).

## Try it locally

```sh
npm install
./build.sh /path/to/KampungMalaysia-Web.zip
# for local runs any id works: put 00000000-0000-0000-0000-000000000000 in wrangler.jsonc
npm run db:local
npm run dev            # http://localhost:8787
```

## Deploy (free plan is enough)

```sh
npx wrangler login
npx wrangler d1 create kampung-saves      # paste the printed database_id into wrangler.jsonc
npm run db:remote
./build.sh /path/to/KampungMalaysia-Web.zip
npm run deploy
```

## The scoreboard

The same Worker and database keep a scoreboard across all players (table `board` in `schema.sql`, created by the
next deploy). A township is posted from the game's Settings → Scoreboard: its name, its score row by row and a
small JPEG of the view (about 40 kB, kept in the database, so no extra storage service is needed).

- `POST /api/board` posts or renews an entry (the server hands out a key with the first post and works out the total itself);
  `GET /api/board?n=50` lists the top; `GET /api/board/<id>/shot` is the picture.
- To take an entry off the board, set a secret once (`npx wrangler secret put ADMIN_KEY`) and call
  `DELETE /api/board/<id>` with the header `x-admin-key`. Without the secret nothing can be deleted this way.
- Scores come from the game itself, so a determined player can post a made-up one; names come from the game's
  word lists, but the picture is whatever the posting device sends (JPEG only, at most 120 kB, 40 posts per address per day).

## Two devices on one code

The server counts the saves of each kampung (`rev`). The game sends the last one it has seen (`PUT /api/save/<code>?rev=N`);
if another device has saved since, the server answers 409 `newer`, changes nothing, and the player chooses which to keep.
Versions of the game from before this send no `rev` and still overwrite.

## Tests

`npm test` checks the save API and what is kept on the phone (Node 22 or newer and Python 3, nothing to install). `node ../tools/test_page.js`
plays the game's page in a real Chromium: home screen, start without the internet, a new version (needs Playwright). `tools/test_saves.gd` plays the game's side against
`test/server.mjs`; how to run it is written at its top.

Limits built in: one save ≤ 400 kB, 10 new codes and 600 saves per address per day.
The engine file is 38 MB, over Cloudflare's 25 MiB per-file limit, so `build.sh` keeps only compressed copies: Brotli (7 MB)
for the browsers that take it and gzip (9 MB) for the rest. The Worker passes the right one through with its `Content-Encoding`.
The game's data (`index.pck`) grows with the game and hardly compresses (sound, pictures): once it is over 24 MiB
`build.sh` cuts it into pieces of 20 MiB (`index.pck.part0`, `index.pck.part1`, ... listed in `index.pck.json`) and the
Worker sends them one after another as `/index.pck`, with its full length. Nothing has to be changed as it grows further.
