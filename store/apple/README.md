# iPhone and iPad: the App Store · 苹果商店

You need no Mac: GitHub's Macs build the app (Actions > **iPhone and iPad app**). You do need an iPhone, your own or a friend's, for one honest try before you publish.
不需要 Mac：GitHub 的 Mac 会替你制作。但发布前一定要在一台真的 iPhone 上试玩一次（自己的或朋友的都行）。

## 1. Open the account (once) · 开户
[developer.apple.com/programs/enroll](https://developer.apple.com/programs/enroll/) — **US$99 a year**. You need an Apple Account with two-factor login and your legal name, which becomes the seller's name everybody sees.
每年 US$99。需要开了双重验证的 Apple 账号。你的法定姓名会作为卖家名称公开显示。

## 2. Four secrets (once) · 四个密钥
1. developer.apple.com > Account > Membership details: copy **Team ID** → secret `APPLE_TEAM_ID`.
2. [appstoreconnect.apple.com](https://appstoreconnect.apple.com) > Users and Access > Integrations > App Store Connect API > Team Keys > **+**. Name: `GitHub`. Access: **Admin** (signing needs it).
3. Download the key: it can be downloaded **once only**. Open the file `AuthKey_….p8` with Notepad, copy everything → secret `APPLE_API_KEY_P8`.
4. Beside the key stands the **Key ID** → secret `APPLE_API_KEY_ID`. Above the list stands the **Issuer ID** → secret `APPLE_API_ISSUER_ID`.

在 GitHub 的 Secrets 里存这四个：团队编号、密钥全文、密钥编号、Issuer ID。密钥文件只能下载一次，请收好，不要发给任何人。

## 3. Make the app's record (once) · 建立应用
1. developer.apple.com > Certificates, Identifiers & Profiles > Identifiers > **+** > App IDs > App. Bundle ID, "Explicit": `my.kampung.malaysia`. No capabilities.
2. App Store Connect > Apps > **+** > New App: iOS, name `Kampung Malaysia`, language Malay (or English), that bundle id, SKU `kampung-malaysia`.

## 4. Build it · 制作
GitHub > Actions > **iPhone and iPad app** > Run workflow > type a version such as `1.0.0`. After roughly half an hour the app is in App Store Connect > **TestFlight**.
Install Apple's TestFlight app on an iPhone, invite yourself, and try: turn the phone every way, start a kampung, close and open the game, use cloud save, switch language.

## 5. Fill in the page · 填写页面
- Texts: `ms`, `zh-Hans` and `en` in this folder. Pictures: `../pictures/phone/<language>` for iPhone 6.3", `../pictures/tablet` for iPad 13". Every other size is made from these.
- Category: Games > Simulation. Price: free. Privacy policy: https://kampung-malaysia.aitomate.it.com/privacy/ · Support: https://weikhjan.aitomate.it.com/#contact
- **Age questions**: alcohol: infrequent. Cartoon or fantasy violence: infrequent. Everything else: none. Things players make and share: yes (the scoreboard). Chat, gambling, loot boxes, ads: no. This should give 13+; Apple works it out.
- **App privacy**: Data collected: *Gameplay Content* (cloud save and scoreboard, both only when the player asks). For: App Functionality. Linked to the person: no. Tracking: no.
  The file inside the app says the same.
- **Encryption**: the app already answers this: only the usual https, nothing of its own.
- **Account deletion** ([5.1.1(v)](https://developer.apple.com/app-store/review/guidelines/)) counts for apps in which one can *create an account*. The game has none: a kampung code is not tied to a person and asks for nothing.
  The privacy page still says how to have a cloud save deleted.
- **EU**: Apple asks whether you are a "trader". A free game by a private person is usually "not a trader"; you decide and answer.
- **Notes for the reviewer**, ready to paste: *No login is needed. Cloud save and the scoreboard are optional, under Settings. On the scoreboard, open any entry to see Report and Hide. The game is complete in the app and downloads no code.*

Then "Add for Review". Apple says most are looked at within a day or two; the first one can take longer.

## What was looked after · 已经处理好的
Icon 1024 without a transparent layer; launch screen; privacy manifest; three languages; every way of holding iPhone and iPad; nothing under the camera hole; no updater and no download links of other systems; licences inside the game (Settings > Licences).

## Rules this follows
[SDK: Xcode 26 since 28 April 2026, iOS 13 or newer](https://developer.apple.com/news/upcoming-requirements/) ·
[picture sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications) ·
[review guidelines](https://developer.apple.com/app-store/review/guidelines/) · [age ratings](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions)
