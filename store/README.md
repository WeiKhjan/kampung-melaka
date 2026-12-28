# Putting the game into the shops · 把游戏放上商店

Checked against the shops' own rules in December 2026. Rules and prices change: look once more on the day.
What to decide before publishing is in [DECIDE-FIRST.md](DECIDE-FIRST.md). Please read it first; some of it can never be changed later.

已按 2026 年 12 月各商店的规则核对过。规则和价钱会变，提交当天请再看一眼。
发布前要先决定的事写在 [DECIDE-FIRST.md](DECIDE-FIRST.md)，请先读它，有些事以后不能再改。

| Shop 商店 | Ready? 准备好了吗 | Still missing 还缺什么 | Cost 费用 | Waiting 等候 | Only you can do 只有你能做 |
|---|---|---|---|---|---|
| **Windows**, own download 自己的下载 | Yes 可以了 | Nothing. Windows may show a blue warning 没有缺；Windows 可能出现蓝色提示 | Free 免费 | None 不用等 | Nothing 不用做 |
| **Google Play** | Nearly 快了 | Your key; 12 testers for 14 days 你的密钥；12 位测试者连续 14 天 | US$25 once 一次 | about 3–5 weeks 约 3–5 星期 | Account, identity check, key, testers 开户、验证身份、密钥、找测试者 |
| **Microsoft Store** | Nearly 快了 | Account and its three names 账号和它给的三个名称 | Free 免费 | some days 几天 | Account, identity check 开户、验证身份 |
| **iPhone / iPad** | Built, not yet tried on a real one 可以制作，还没在真机试过 | Apple account, 4 secrets, a try on a real iPhone 苹果账号、4 个密钥、在真 iPhone 上试玩 | US$99 a year 每年 | account some days, review often 1–3 days 开户几天，审核通常 1–3 天 | Account, key, questions about the game 开户、密钥、回答问卷 |
| **Mac**, own download 自己的下载 | Works, with a warning 可以用，但会有提示 | Apple certificate, 2 more secrets 苹果证书，再加 2 个密钥 | in the US$99 已包含在 US$99 内 | minutes 几分钟 | Make the certificate 制作证书 |
| **Steam** | Partly 一部分 | Account; a short film of play (required); better controller support 账号；试玩短片（必须）；手柄支持 | US$100 once 一次 | 4–8 weeks 约 4–8 星期 | Account, bank and tax forms, questions 开户、银行和税务表、问卷 |

The waiting times are estimates from what the shops write, not promises. 等候时间是按商店的说明估计的，不是保证。

## The order I would take · 建议的顺序

1. **Windows** is done: players download `KampungMalaysia-Setup.exe` from the Releases page.
2. **Google Play**, because you have an Android phone to try it on. Begin looking for the 12 testers today: that is the longest wait. → [google-play/README.md](google-play/README.md)
3. **Microsoft Store**: free, and players there never see the blue warning. → [windows/README.md](windows/README.md)
4. **Apple**: one account pays for the iPhone, the iPad and the Mac together. → [apple/README.md](apple/README.md), then [mac/README.md](mac/README.md)
5. **Steam** last: it needs a film, and players there expect a controller to work. → [steam/README.md](steam/README.md)

1. **Windows** 已经好了：玩家在 Releases 页面下载 `KampungMalaysia-Setup.exe`。
2. **Google Play**：你有安卓手机可以试。今天就开始找 12 位测试者，这一步等得最久。
3. **Microsoft Store**：免费，从那里安装不会出现蓝色提示。
4. **苹果**：一个账号同时用于 iPhone、iPad 和 Mac。
5. **Steam** 放最后：需要短片，那里的玩家也希望能用手柄。

## Secrets · 密钥

A key or password goes into **GitHub only**: your repository > Settings > Secrets and variables > Actions > New repository secret.
Never put one in a chat, an email or a file of this repository, which everyone can read. If one ever slips out, cancel it with
the shop and make a new one. GitHub never shows a secret again, so keep your own copy in a password manager.

密钥和密码**只放在 GitHub**：你的仓库 > Settings > Secrets and variables > Actions > New repository secret。
不要放进聊天、电邮或仓库里的文件，仓库是所有人都看得到的。万一泄露了，到商店作废它，再做一个新的。
GitHub 存进去后不会再显示，所以请自己在密码管理器里留一份。

| Secret 名称 | For 用于 | Guide 说明 |
|---|---|---|
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_USER`, `ANDROID_KEYSTORE_PASSWORD` | Android | [google-play](google-play/README.md) |
| `APPLE_TEAM_ID`, `APPLE_API_KEY_P8`, `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID` | iPhone, iPad, Mac | [apple](apple/README.md) |
| `MAC_CERT_P12_BASE64`, `MAC_CERT_PASSWORD` | Mac | [mac](mac/README.md) |
| `STEAM_USERNAME`, `STEAM_CONFIG_VDF`, and the *variable* `STEAM_APP_ID` | Steam | [steam](steam/README.md) |
| the *variables* `MSSTORE_NAME`, `MSSTORE_PUBLISHER`, `MSSTORE_PUBLISHER_NAME` (not secret) | Microsoft Store | [windows](windows/README.md) |
| `WINDOWS_CERT_P12_BASE64`, `WINDOWS_CERT_PASSWORD` | Windows, optional 可选 | [windows](windows/README.md) |

Every build also works with none of them set; then nothing is signed and nothing is sent.
一个都不设，也能制作；只是没有签名，也不会送去任何商店。

## What is in here · 这里有什么

- `google-play`, `apple`, `steam`, `windows`, `mac`: a guide each, and the texts in Bahasa Melayu, 中文 and English.
- `pictures`: pictures of the game as it runs, taken by `tools/make_store_pictures.sh`. `phone` is for the iPhone and Google Play,
  `tablet` for the iPad and Android tablets, `wide` for Steam and the Microsoft Store.
- `steam/art`: Steam's covers, made by `tools/make_store_art.py` from the game's own picture.
- `python3 tools/check_store_texts.py` says whether every text and picture is within the shops' limits.
