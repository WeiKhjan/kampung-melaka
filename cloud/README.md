# Kampung Malaysia on Cloudflare

One Worker serves the browser game and keeps cloud saves (no accounts: each kampung gets a 12-letter code).

- `src/worker.js` — static files, the gzip-packed engine at `/index.wasm`, and the save API (`/api/save`).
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

Limits built in: one save ≤ 400 kB, 10 new codes and 600 saves per address per day.
The engine file is 38 MB, over Cloudflare's 25 MiB per-file limit, so `build.sh` keeps only a gzip copy (9 MB)
and the Worker passes it through with `Content-Encoding: gzip`.
