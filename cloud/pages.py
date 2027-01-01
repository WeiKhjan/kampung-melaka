#!/usr/bin/env python3
"""What search engines can read.   ./pages.py <site folder>   (build.sh runs it)

The game itself is one drawing canvas, with no words a search engine can see. What the game is stands on a site of its own,
https://aitomate.it.com/kampungmalaysia/ (repository weikhjan-landing). This writes, next to the game:
  /_redirects      the old pages /ms/ /zh/ /en/ now lead to that site
  /sitemap.xml /robots.txt
and gives the game's own page a full title, structured data and a text for browsers without JavaScript.
"""
import html, json, pathlib, re, sys

SITE = pathlib.Path(sys.argv[1])
BASE = "https://kampung-malaysia.aitomate.it.com"
CODE = {"ms": "ms", "zh": "zh-Hans", "en": "en"}
ABOUT = {"ms": "https://aitomate.it.com/kampungmalaysia/", "zh": "https://aitomate.it.com/kampungmalaysia/zh/", "en": "https://aitomate.it.com/kampungmalaysia/en/"}
NAME = {"ms": "Bahasa Melayu", "zh": "中文", "en": "English"}
e = html.escape

T = {
"ms": dict(
  desc="Bina kampung lima kaum pada zaman Kesultanan Melaka. Bertani, berburu dan raikan 20 perayaan Malaysia. Main percuma di pelayar web, tanpa iklan atau akaun.",
  h1="Kampung Malaysia", sub="Permainan bina kampung percuma, berlatarkan Kesultanan Melaka abad ke-15",
  lead="Buka sawah, tangkap ikan, berburu di hutan dan besarkan pondok pertama anda menjadi kota diraja. Kampung Malaysia ialah permainan simulasi yang santai: tiada iklan, tiada pembelian, dan boleh terus dimainkan di pelayar web telefon atau komputer.",
  pics=["1-perayaan", "2-malam", "3-bina", "4-tempat", "5-gawai", "6-raya"]),
"zh": dict(
  desc="在十五世纪马六甲王朝建起一座五个族群的甘榜：耕田、打猎、过二十个马来西亚节日。打开浏览器就能免费玩，没有广告，无需注册。",
  h1="甘榜马来西亚", sub="以十五世纪马六甲王朝为背景的免费建村模拟游戏",
  lead="开田、捕鱼、进森林打猎，把第一间木屋慢慢建成一座王城。《甘榜马来西亚》（Kampung Malaysia）是一款轻松的模拟经营游戏：没有广告，没有内购，用手机或电脑的浏览器打开就能玩。",
  pics=["1-perayaan", "2-malam", "3-bina", "4-tempat", "5-gawai", "6-raya"]),
"en": dict(
  desc="Build a village of five communities in the 15th-century Malacca Sultanate. Farm, hunt and celebrate 20 Malaysian festivals. Free in your browser, no ads or sign-up.",
  h1="Kampung Malaysia", sub="A free village-building game set in the 15th-century Malacca Sultanate",
  lead="Open paddy fields, fish, hunt in the forest and grow your first hut into a royal city. Kampung Malaysia is a relaxing simulation game with no ads and no purchases, and it plays straight in the browser on a phone or computer.",
  pics=["1-perayaan", "2-malam", "3-bina", "4-tempat", "5-gawai", "6-raya"]),
}

def game_data(l="ms"):
    t = T[l]
    return {"@type": "VideoGame", "@id": BASE + "/#game", "name": "Kampung Malaysia", "alternateName": "甘榜马来西亚", "url": BASE + "/",
        "description": t["desc"], "image": BASE + "/og.jpg", "screenshot": [f"{BASE}/pics/{l}-{n}.webp" for n in t["pics"]],
        "genre": ["Simulation", "Village building"], "gamePlatform": ["Web browser", "Android", "Windows", "macOS"], "applicationCategory": "GameApplication",
        "operatingSystem": "Any (web browser), Android, Windows, macOS", "playMode": "SinglePlayer", "inLanguage": ["ms", "zh-Hans", "en"], "isAccessibleForFree": True,
        "offers": {"@type": "Offer", "price": "0", "priceCurrency": "MYR"},
        "author": {"@type": "Person", "@id": "https://weikhjan.aitomate.it.com/#person", "name": "Chan Wei Khjan", "url": "https://weikhjan.aitomate.it.com/"}}

def ld(graph):
    return '<script type="application/ld+json">' + json.dumps({"@context": "https://schema.org", "@graph": graph}, ensure_ascii=False).replace("</", "<\\/") + "</script>"

def front():
    """The game's own page, as Godot wrote it: title, language, structured data and the words shown without JavaScript."""
    f = SITE / "index.html"
    s = f.read_text(encoding="utf-8")
    title = "Kampung Malaysia 甘榜马来西亚 · Permainan Bina Kampung Percuma"
    s, a = re.subn(r"<title>.*?</title>", lambda m: f"<title>{title}</title>", s, count=1, flags=re.S)
    s, b = re.subn(r'<html lang="[^"]*"', '<html lang="ms"', s, count=1)
    # the engine renames the page when it starts; this keeps the full title
    keep = "<script>(function(){var t=document.title;try{Object.defineProperty(document,'title',{get:function(){return t},set:function(){},configurable:true})}catch(e){}})();</script>"
    # counts players: once the game has started and has been looked at for ten seconds, then every two minutes while it is on screen.
    # The number is random and new every day (Malaysian time): it says how many play, never who.
    count = """<script>(function(){var seen=0,last=0,mem='';function day(){return new Date(Date.now()+288e5).toISOString().slice(0,10)}
function id(){var v=mem;try{v=localStorage.getItem('km_day')||mem}catch(e){}var d=day();if(v.slice(0,10)!==d){v=d+Array.from(crypto.getRandomValues(new Uint8Array(8)),function(b){return b.toString(16).padStart(2,'0')}).join('');mem=v;try{localStorage.setItem('km_day',v)}catch(e){}}return v.slice(10)}
setInterval(function(){if(document.hidden||document.getElementById('status'))return;seen+=5;if(seen<10||Date.now()-last<12e4)return;last=Date.now();fetch('/api/play',{method:'POST',body:JSON.stringify({id:id(),game:'kampung'}),keepalive:true}).catch(function(){})},5000)})();</script>"""
    s, c = re.subn(r"</head>", lambda m: ld([game_data(), {"@type": "WebSite", "@id": BASE + "/#site", "name": "Kampung Malaysia", "alternateName": "甘榜马来西亚", "url": BASE + "/", "inLanguage": ["ms", "zh-Hans", "en"]}]) + keep + count + "\n</head>", s, count=1)
    words = "".join(f'<section lang="{CODE[l]}"><h2>{e(t["h1"])}: {e(t["sub"])}</h2><p>{e(t["lead"])}</p><p><a href="{ABOUT[l]}">{NAME[l]}</a></p></section>' for l, t in T.items())
    s, d = re.subn(r"<noscript>.*?</noscript>", lambda m: f"<noscript><style>a{{color:#e3b650}}</style><h1>{title}</h1>{words}<p>JavaScript diperlukan untuk bermain. 需要 JavaScript 才能游玩。 JavaScript is needed to play.</p></noscript>", s, count=1, flags=re.S)
    if (a, b, c, d) != (1, 1, 1, 1):
        print(f"::warning::pages.py: the game's page looks different from before (title {a}, lang {b}, head {c}, noscript {d})")
    f.write_text(s, encoding="utf-8")

def main():
    front()
    # _redirects is read by Cloudflare: https://developers.cloudflare.com/workers/static-assets/redirects/
    (SITE / "_redirects").write_text("".join(f"/{l} {u} 301\n/{l}/ {u} 301\n/{l}/index.html {u} 301\n" for l, u in ABOUT.items()), encoding="utf-8")
    urls = [f"<url><loc>{BASE}/</loc><image:image><image:loc>{BASE}/og.jpg</image:loc></image:image></url>", f"<url><loc>{BASE}/privacy/</loc></url>"]
    (SITE / "sitemap.xml").write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">\n' + "\n".join(urls) + "\n</urlset>\n", encoding="utf-8")
    (SITE / "robots.txt").write_text(f"User-agent: *\nAllow: /\nDisallow: /api/\n\nSitemap: {BASE}/sitemap.xml\n", encoding="utf-8")
    print("redirects:", ", ".join(f"/{l}/" for l in ABOUT))

main()
