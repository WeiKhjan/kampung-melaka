#!/usr/bin/env python3
"""Pages that search engines can read.   ./pages.py <site folder>   (build.sh runs it)

The game itself is one drawing canvas, with no words a search engine can see. This writes, next to it:
  /ms/ /zh/ /en/   what the game is, with pictures, the 19 festivals (read from the game's own scripts) and questions
  /sitemap.xml /robots.txt
and gives the game's own page a full title, structured data and a text for browsers without JavaScript.
"""
import html, json, pathlib, re, sys

SITE = pathlib.Path(sys.argv[1])
BASE = "https://kampung-malaysia.aitomate.it.com"
TRAILER = "https://weikhjan.aitomate.it.com/kampung-malaysia-trailer/"
APK = "https://github.com/WeiKhjan/kampung-melaka/releases/latest"
CHANGED = "2026-12-27"   # change this when the words below change
SCRIPTS = pathlib.Path(__file__).resolve().parent.parent / "game/scripts"
COL = {"zh": 0, "en": 1, "ms": 2}
CODE = {"ms": "ms", "zh": "zh-Hans", "en": "en"}
NAME = {"ms": "Bahasa Melayu", "zh": "中文", "en": "English"}
e = html.escape

T = {
"ms": dict(
  title="Kampung Malaysia: Permainan Bina Kampung Percuma di Pelayar Web",
  desc="Bina kampung lima kaum pada zaman Kesultanan Melaka. Bertani, berburu dan raikan 19 perayaan Malaysia. Main percuma di pelayar web, tanpa iklan atau akaun.",
  h1="Kampung Malaysia", sub="Permainan bina kampung percuma, berlatarkan Kesultanan Melaka abad ke-15",
  lead="Buka sawah, tangkap ikan, berburu di hutan dan besarkan pondok pertama anda menjadi kota diraja. Kampung Malaysia ialah permainan simulasi yang santai: tiada iklan, tiada pembelian, dan boleh terus dimainkan di pelayar web telefon atau komputer.",
  play="Main sekarang", trailer="Tonton treler", down="Muat turun untuk Android, Windows atau Mac",
  secs=[("Lima kaum, satu kampung", "Melayu, Cina, India, Kadazan-Dusun dan Iban hidup bersama, masing-masing dengan rumah ibadat dan bangunan sendiri: masjid, tokong, kuil, rumah panjang, rumah kedai Baba Nyonya dan rumah Chetti. Dekatkan pandangan untuk melihat mereka menanam padi, menebar jala, menempa keris, menebar roti dan menarik teh."),
        ("Lima tempat untuk bertapak", "Pilih Kuala Melaka, Gunung Kinabalu, Pulau Langkawi, Taman Negara atau Batang Rajang. Setiap tempat ada bentuk muka bumi, sumber dan cabarannya sendiri."),
        ("Monsun, harimau dan lanun", "Musim monsun membawa hujan, banjir dan kapal dagang dari jauh. Latih pendekar untuk menghadapi harimau dan lanun, atau hidupkan tetapan Aman jika anda hanya mahu ketenangan.")],
  alts={"1-perayaan": "Tarian singa Tahun Baru Cina di balai raya dalam permainan Kampung Malaysia", "2-malam": "Istana dan kampung diterangi pelita pada waktu malam", "3-bina": "Menu Bina dengan rumah kampung, gudang, perigi dan rumah panjang", "4-tempat": "Memilih tempat bertapak: Kuala Melaka, Gunung Kinabalu, Pulau Langkawi, Taman Negara atau Batang Rajang", "5-gawai": "Penduduk Iban meraikan Gawai Dayak", "6-raya": "Penduduk kampung berkumpul pada Hari Raya Aidilfitri"},
  pics="Gambar dari permainan", fest="Sembilan belas perayaan dalam permainan ini", faq="Soalan lazim",
  qa=[("Adakah Kampung Malaysia percuma?", "Ya. Permainan ini percuma sepenuhnya, tanpa iklan dan tanpa pembelian."),
      ("Perlukah saya memuat turun atau mendaftar?", "Tidak. Buka laman permainan di pelayar web dan terus bermain. Akaun tidak diperlukan."),
      ("Bolehkah saya bermain di telefon?", "Boleh. Ia berjalan di pelayar web telefon. Untuk Android ada fail APK, dan untuk Windows dan Mac ada aplikasi yang boleh dimuat turun. Di iPhone, buka di Safari dan pilih Tambah ke Skrin Utama."),
      ("Bolehkah saya sambung di peranti lain?", "Boleh. Buat kod kampung dalam tetapan Simpanan awan, kemudian masukkan kod itu di peranti lain."),
      ("Bahasa apa yang disokong?", "Bahasa Melayu, Cina dan Inggeris. Bahasa boleh ditukar pada bila-bila masa.")],
  other="Juga dikenali sebagai 甘榜马来西亚.", privacy="Dasar privasi", by="Dibuat oleh"),
"zh": dict(
  title="甘榜马来西亚：免费网页模拟经营游戏 | Kampung Malaysia",
  desc="在十五世纪马六甲王朝建起一座五个族群的甘榜：耕田、打猎、过十九个马来西亚节日。打开浏览器就能免费玩，没有广告，无需注册。",
  h1="甘榜马来西亚", sub="以十五世纪马六甲王朝为背景的免费建村模拟游戏",
  lead="开田、捕鱼、进森林打猎，把第一间木屋慢慢建成一座王城。《甘榜马来西亚》（Kampung Malaysia）是一款轻松的模拟经营游戏：没有广告，没有内购，用手机或电脑的浏览器打开就能玩。",
  play="马上玩", trailer="看预告片", down="下载安卓、Windows 或 Mac 版",
  secs=[("五个族群，一座甘榜", "马来人、华人、印度人、卡达山杜顺人和伊班人住在一起，各有自己的礼拜场所和建筑：清真寺、华人庙、兴都庙、长屋、峇峇娘惹店屋和仄迪人的房子。拉近镜头，看村民插秧、撒网、打造马来短剑、甩煎饼、拉茶。"),
        ("五个地方，任你落脚", "马六甲河口、京那巴鲁山、浮罗交怡、国家公园或拉让江，各有不同的地形、资源和难处。"),
        ("季风、猛虎与海盗", "季风带来雨水、水灾和远方的商船。你可以训练武士抵御猛虎和海盗；只想安安静静地玩，打开和平模式就好。")],
  alts={"1-perayaan": "甘榜马来西亚游戏里的农历新年舞狮", "2-malam": "夜里点起灯火的王宫和甘榜", "3-bina": "建造菜单：甘榜屋、仓库、水井和长屋", "4-tempat": "选择落脚的地方：马六甲、京那巴鲁山、浮罗交怡、国家公园或拉让江", "5-gawai": "伊班村民庆祝达雅节", "6-raya": "村民在开斋节聚在一起"},
  pics="游戏画面", fest="游戏里的十九个节日", faq="常见问题",
  qa=[("《甘榜马来西亚》是免费的吗？", "是，完全免费，没有广告，也没有内购。"),
      ("需要下载或注册吗？", "不需要。用浏览器打开游戏网址就能玩，无需账号。"),
      ("手机可以玩吗？", "可以，用手机浏览器就能玩。安卓另有 APK 安装包，Windows 和 Mac 也有应用可下载；iPhone 可用 Safari 打开，再选「添加到主屏幕」。"),
      ("换设备能继续玩吗？", "可以。在设置的云存档里生成甘榜码，到另一台设备输入就能继续。"),
      ("支持哪些语言？", "马来文、中文和英文，随时可以切换。")],
  other="马来文名：Kampung Malaysia。", privacy="隐私政策", by="制作："),
"en": dict(
  title="Kampung Malaysia: Free Village-Building Browser Game",
  desc="Build a village of five communities in the 15th-century Malacca Sultanate. Farm, hunt and celebrate 19 Malaysian festivals. Free in your browser, no ads or sign-up.",
  h1="Kampung Malaysia", sub="A free village-building game set in the 15th-century Malacca Sultanate",
  lead="Open paddy fields, fish, hunt in the forest and grow your first hut into a royal city. Kampung Malaysia is a relaxing simulation game with no ads and no purchases, and it plays straight in the browser on a phone or computer.",
  play="Play now", trailer="Watch the trailer", down="Download for Android, Windows or Mac",
  secs=[("Five communities, one kampung", "Malay, Chinese, Indian, Kadazan-Dusun and Iban villagers live side by side, each with their own places of worship and buildings: a mosque, a Chinese temple, a Hindu temple, longhouses, Baba Nyonya shophouses and Chetti houses. Move in close to watch them plant rice, cast nets, forge keris, flip roti and pull tea."),
        ("Five places to settle", "Choose the Malacca river mouth, Mount Kinabalu, Langkawi, Taman Negara or the Rajang River. Each has its own land, resources and challenges."),
        ("Monsoons, tigers and pirates", "The monsoon brings rain, floods and trading ships from far away. Train warriors to face tigers and pirates, or turn on Peaceful if you only want a quiet game.")],
  alts={"1-perayaan": "Chinese New Year lion dance at the village hall in Kampung Malaysia", "2-malam": "The palace and village lit by lamps at night", "3-bina": "The Build menu with a village house, storehouse, well and longhouse", "4-tempat": "Choosing where to settle: Malacca, Mount Kinabalu, Langkawi, Taman Negara or the Rajang River", "5-gawai": "Iban villagers celebrating Gawai Dayak", "6-raya": "Villagers gathering on Hari Raya Aidilfitri"},
  pics="Pictures from the game", fest="The nineteen festivals in the game", faq="Questions",
  qa=[("Is Kampung Malaysia free?", "Yes. It is completely free, with no ads and no purchases."),
      ("Do I need to download it or sign up?", "No. Open the game's page in a web browser and play. No account is needed."),
      ("Can I play on a phone?", "Yes, in the phone's web browser. There is also an APK for Android and an app for Windows and Mac. On an iPhone, open it in Safari and choose Add to Home Screen."),
      ("Can I carry on from another device?", "Yes. Make a kampung code under Cloud save in the settings, then type it in on the other device."),
      ("Which languages does it support?", "Malay, Chinese and English. You can switch at any time.")],
  other="Also known as 甘榜马来西亚.", privacy="Privacy policy", by="Made by"),
}

CSS = """:root{--p:#f6ecd6;--i:#3a2a1e;--r:#8a2b20;--l:#d9c49c}*{box-sizing:border-box}body{margin:0;background:var(--p);color:var(--i);font:17px/1.65 system-ui,-apple-system,"Segoe UI",Roboto,"Noto Sans SC","PingFang SC","Microsoft YaHei",sans-serif}
.w{max-width:960px;margin:0 auto;padding:0 22px}nav{display:flex;flex-wrap:wrap;gap:4px 18px;padding:14px 0}nav a{padding:8px 0}a{color:var(--r)}[aria-current]{color:var(--i);font-weight:700;text-decoration:none}
h1{font-size:clamp(34px,7vw,58px);line-height:1.1;margin:26px 0 8px;letter-spacing:-.01em}h2{font-size:27px;line-height:1.25;margin:52px 0 10px}h3{font-size:18px;margin:0 0 2px}.s{font-size:21px;line-height:1.4;margin:0 0 16px}p{max-width:68ch}
.a{display:flex;flex-wrap:wrap;gap:10px 22px;align-items:center;margin:24px 0 30px}.b{background:var(--r);color:#fff6e4;text-decoration:none;font-weight:700;padding:14px 28px;border-radius:8px}img{display:block;width:100%;height:auto;border-radius:10px}
.g{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,400px),1fr));gap:18px;margin:18px 0}figure{margin:0}figcaption{font-size:15px;margin-top:6px}ul{list-style:none;padding:0;display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,280px),1fr));gap:18px 28px}li p,.q p{margin:0}.q{margin:0 0 18px}
footer{border-top:1px solid var(--l);margin-top:56px;padding:20px 0 50px;font-size:15px}footer a{margin-right:16px}"""

def festivals():
    """[(names, words)] of the game's festivals, each in the three languages. The big ones have their own culture card."""
    read = lambda f: (SCRIPTS / f).read_text(encoding="utf-8")
    src, cards, fest = read("lang.gd"), read("cards.gd"), read("festival.gd")
    row = lambda pre: {k: json.loads("[" + v + "]") for k, v in re.findall(r'^\t"%s_(\w+)": \[(.*?)\],?\s*(?:#.*)?$' % pre, src, re.M)}
    names, words = row("fest"), row("fd")
    out = []
    for f, card in re.findall(r'\{"id": "(\w+)", "yd".*?"card": "(\w+)"', fest):
        w = words.get(f)
        if not w:
            m = re.search(r'^\t"%s": \{.*?^\t\t"body": \[\n(.*?)^\t\t\]' % card, cards, re.M | re.S)
            w = json.loads("[" + m.group(1).strip().rstrip(",") + "]") if m else None
        if w and f in names:
            out.append((names[f], w))
    return sorted(out, key=lambda x: -len(x[1][1]))   # the long ones first, so that the rows line up

def game_data(l="ms"):
    t = T[l]
    return {"@type": "VideoGame", "@id": BASE + "/#game", "name": "Kampung Malaysia", "alternateName": "甘榜马来西亚", "url": BASE + "/",
        "description": t["desc"], "image": BASE + "/og.jpg", "screenshot": [f"{BASE}/pics/{l}-{n}.webp" for n in t["alts"]],
        "genre": ["Simulation", "Village building"], "gamePlatform": ["Web browser", "Android", "Windows", "macOS"], "applicationCategory": "GameApplication",
        "operatingSystem": "Any (web browser), Android, Windows, macOS", "playMode": "SinglePlayer", "inLanguage": ["ms", "zh-Hans", "en"], "isAccessibleForFree": True,
        "offers": {"@type": "Offer", "price": "0", "priceCurrency": "MYR"},
        "author": {"@type": "Person", "@id": "https://weikhjan.aitomate.it.com/#person", "name": "Chan Wei Khjan", "url": "https://weikhjan.aitomate.it.com/"}}

def ld(graph):
    return '<script type="application/ld+json">' + json.dumps({"@context": "https://schema.org", "@graph": graph}, ensure_ascii=False).replace("</", "<\\/") + "</script>"

def alternates():
    return "".join(f'<link rel="alternate" hreflang="{CODE[l]}" href="{BASE}/{l}/">\n' for l in T) + f'<link rel="alternate" hreflang="x-default" href="{BASE}/en/">\n'

def page(l, fests):
    t, url, n = T[l], f"{BASE}/{l}/", COL[l]
    pics = list(t["alts"].items())
    fig = lambda k, a: f'<figure><img src="/pics/{l}-{k}.webp" width="1280" height="720" loading="lazy" alt="{e(a)}"><figcaption>{e(a)}</figcaption></figure>'
    og = {"ms": "ms_MY", "zh": "zh_CN", "en": "en_US"}[l]
    return f"""<!doctype html>
<html lang="{CODE[l]}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{e(t['title'])}</title>
<meta name="description" content="{e(t['desc'])}">
<link rel="canonical" href="{url}">
{alternates()}<link rel="icon" href="/index.icon.png">
<meta name="theme-color" content="#f6ecd6">
<meta property="og:type" content="website">
<meta property="og:site_name" content="Kampung Malaysia">
<meta property="og:locale" content="{og}">
<meta property="og:url" content="{url}">
<meta property="og:title" content="{e(t['title'])}">
<meta property="og:description" content="{e(t['desc'])}">
<meta property="og:image" content="{BASE}/og.jpg?v=2">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image">
{ld([game_data(l), {"@type": "WebPage", "@id": url, "url": url, "name": t['title'], "inLanguage": CODE[l], "about": {"@id": BASE + "/#game"}, "dateModified": CHANGED}])}
<style>{CSS}</style>
</head>
<body><div class="w">
<nav>{"".join(f'<a href="/{k}/" lang="{CODE[k]}" hreflang="{CODE[k]}"' + (' aria-current="page"' if k == l else '') + f'>{NAME[k]}</a>' for k in T)}</nav>
<main>
<h1>{e(t['h1'])}</h1>
<p class="s">{e(t['sub'])}</p>
<p>{e(t['lead'])}</p>
<p class="a"><a class="b" href="/">{e(t['play'])}</a><a href="{TRAILER}">{e(t['trailer'])}</a><a href="{APK}">{e(t['down'])}</a></p>
<img src="/pics/{l}-{pics[0][0]}.webp" width="1280" height="720" fetchpriority="high" alt="{e(pics[0][1])}">
{"".join(f"<h2>{e(h)}</h2><p>{e(p)}</p>" for h, p in t['secs'])}
<h2>{e(t['pics'])}</h2>
<div class="g">{"".join(fig(k, a) for k, a in pics[1:])}</div>
<h2>{e(t['fest'])}</h2>
<ul>{"".join(f"<li><h3>{e(a[n])}</h3><p>{e(b[n])}</p></li>" for a, b in fests)}</ul>
<h2>{e(t['faq'])}</h2>
{"".join(f'<div class="q"><h3>{e(q)}</h3><p>{e(a)}</p></div>' for q, a in t['qa'])}
<p class="a"><a class="b" href="/">{e(t['play'])}</a></p>
</main>
<footer><p>{e(t['other'])} {e(t['by'])} <a href="https://weikhjan.aitomate.it.com/">Chan Wei Khjan</a></p><a href="/privacy/#{l}">{e(t['privacy'])}</a><a href="https://weikhjan.aitomate.it.com/play/">weikhjan.aitomate.it.com/play</a></footer>
</div></body></html>
"""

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
    words = "".join(f'<section lang="{CODE[l]}"><h2>{e(t["h1"])}: {e(t["sub"])}</h2><p>{e(t["lead"])}</p><p><a href="/{l}/">{NAME[l]}</a></p></section>' for l, t in T.items())
    s, d = re.subn(r"<noscript>.*?</noscript>", lambda m: f"<noscript><style>a{{color:#e3b650}}</style><h1>{title}</h1>{words}<p>JavaScript diperlukan untuk bermain. 需要 JavaScript 才能游玩。 JavaScript is needed to play.</p></noscript>", s, count=1, flags=re.S)
    if (a, b, c, d) != (1, 1, 1, 1):
        print(f"::warning::pages.py: the game's page looks different from before (title {a}, lang {b}, head {c}, noscript {d})")
    f.write_text(s, encoding="utf-8")

def main():
    fests = festivals()
    if len(fests) != 19:
        print(f"::warning::pages.py: found {len(fests)} festivals, but the words say nineteen")
    for l in T:
        (SITE / l).mkdir(exist_ok=True)
        (SITE / l / "index.html").write_text(page(l, fests), encoding="utf-8")
    front()
    alt = "".join(f'<xhtml:link rel="alternate" hreflang="{CODE[l]}" href="{BASE}/{l}/"/>' for l in T) + f'<xhtml:link rel="alternate" hreflang="x-default" href="{BASE}/en/"/>'
    urls = [f"<url><loc>{BASE}/</loc><image:image><image:loc>{BASE}/og.jpg</image:loc></image:image></url>"]
    for l in T:
        im = "".join(f"<image:image><image:loc>{BASE}/pics/{l}-{k}.webp</image:loc></image:image>" for k in T[l]["alts"])
        urls.append(f"<url><loc>{BASE}/{l}/</loc><lastmod>{CHANGED}</lastmod>{alt}{im}</url>")
    urls.append(f"<url><loc>{BASE}/privacy/</loc></url>")
    (SITE / "sitemap.xml").write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml" xmlns:image="http://www.google.com/schemas/sitemap-image/1.1">\n' + "\n".join(urls) + "\n</urlset>\n", encoding="utf-8")
    (SITE / "robots.txt").write_text(f"User-agent: *\nAllow: /\nDisallow: /api/\n\nSitemap: {BASE}/sitemap.xml\n", encoding="utf-8")
    print("pages:", ", ".join(f"/{l}/" for l in T), len(fests), "festivals")

main()
