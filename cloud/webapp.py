#!/usr/bin/env python3
"""The game as an app on the home screen.   ./webapp.py <site folder>   (build.sh runs it, after pages.py)

Godot writes a manifest and a service worker that are nearly right. This completes the manifest (a name that fits under an
icon, an icon that no phone cuts, the whole screen, an address that is not redirected) and puts our own service worker
(service.worker.js, which says why) in the place of Godot's. What the page itself does for it is in game/web/shell.html.
"""
import hashlib, json, pathlib, re, sys

here = pathlib.Path(__file__).resolve().parent
site = pathlib.Path(sys.argv[1])

# ---- the manifest
f = site / "index.manifest.json"
m = json.loads(f.read_text(encoding="utf-8"))
m.update({
    "id": "index.html",          # what Chrome took for its name while the manifest had none: the apps that are out there stay the same app
    "start_url": "./",           # ("index.html" is redirected to this)
    "scope": "./",
    "name": "Kampung Malaysia",
    "short_name": "Kampung",     # under the icon there is room for about twelve letters
    "description": "Bina kampung yang damai pada zaman Kesultanan Melaka. 慢慢建一座甘榜。Build a peaceful kampung.",
    "lang": "ms",
    "dir": "ltr",
    "categories": ["games", "simulation"],
    "display": "standalone",
    "display_override": ["fullscreen", "standalone"],   # the whole screen where there is such a thing (Android), as in the app
    "theme_color": "#12191c",
})
for i in m["icons"]:
    i["purpose"] = "any"
for name, purpose in (("icon-192.png", "any"), ("icon-maskable-512.png", "maskable")):
    if not (site / name).is_file():
        sys.exit(f"webapp.py: {name} is missing (cloud/public; tools/make_beach_icons.py makes it)")
    size = name.rsplit("-", 1)[1].split(".")[0]
    m["icons"].append({"src": name, "sizes": f"{size}x{size}", "type": "image/png", "purpose": purpose})
f.write_text(json.dumps(m, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")

# ---- the service worker
f = site / "index.service.worker.js"
was = f.read_text(encoding="utf-8")
def said(name, form):
    got = re.search(rf"^const {name} = ({form});$", was, re.M)
    if not got:
        sys.exit(f"webapp.py: Godot's service worker looks different from before: no {name}")
    return got[1]
stamp = said("CACHE_VERSION", "'[^']*'").strip("'")
at_once = [n for n in json.loads(said("CACHED_FILES", r"\[.*\]")) if not n.endswith(".html")]   # (the page is kept under its own address)
later = json.loads(said("CACHEABLE_FILES", r"\[.*\]"))
extra = sorted(f.name for f in site.glob("film-*"))
new = (here / "service.worker.js").read_text(encoding="utf-8")
# another page or another worker is another version as well, even when the game is the same
stamp += "|" + hashlib.sha256((new + (site / "index.html").read_text(encoding="utf-8")).encode()).hexdigest()[:12]
for mark, text in (("@VERSION@", stamp), ("@AT_ONCE@", json.dumps(at_once)), ("@LATER@", json.dumps(later)), ("@EXTRA@", json.dumps(extra))):
    if new.count(mark) != 1:
        sys.exit(f"webapp.py: {mark} is not in service.worker.js once")
    new = new.replace(mark, text)
f.write_text(new, encoding="utf-8")
(site / "index.offline.html").unlink(missing_ok=True)   # (the game's own page says it, in three languages)
print(f"web app: {stamp}, {len(at_once)} files at once, {', '.join(later)} with the first start, {len(extra)} of the film when asked for")
