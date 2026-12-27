# Kampung Malaysia on Cloudflare

One Worker serves the browser game and keeps cloud saves (no accounts: each kampung gets a 12-letter code).

- `src/worker.js` — static files, the gzip-packed engine at `/index.wasm`, the game's data at `/index.pck` (in one piece or several), and the save API (`/api/save`).
- Players: the game page tells `/api/play` that somebody is playing (the game and a random number, new every day; Qingchuan and Tiga Negara report here too, see `GAMES` in `src/worker.js`); `/api/players` gives the totals shown on weikhjan.aitomate.it.com/play/. Browser only: the Android and Mac apps are not counted.
- `schema.sql` — the D1 database (saves + daily limits).
- `build.sh` — turns the Web build into `./site`.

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

## Two devices on one code

The server counts the saves of each kampung (`rev`). The game sends the last one it has seen (`PUT /api/save/<code>?rev=N`);
if another device has saved since, the server answers 409 `newer`, changes nothing, and the player chooses which to keep.
Versions of the game from before this send no `rev` and still overwrite.

## Tests

`npm test` checks the save API (Node 22 or newer, nothing to install). `tools/test_saves.gd` plays the game's side against
`test/server.mjs`; how to run it is written at its top.

Limits built in: one save ≤ 400 kB, 10 new codes and 600 saves per address per day.
The engine file is 38 MB, over Cloudflare's 25 MiB per-file limit, so `build.sh` keeps only a gzip copy (9 MB)
and the Worker passes it through with `Content-Encoding: gzip`.
The game's data (`index.pck`) grows with the game and hardly compresses (sound, pictures): once it is over 24 MiB
`build.sh` cuts it into pieces of 20 MiB (`index.pck.part0`, `index.pck.part1`, ... listed in `index.pck.json`) and the
Worker sends them one after another as `/index.pck`, with its full length. Nothing has to be changed as it grows further.
