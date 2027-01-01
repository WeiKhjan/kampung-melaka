# Putting Kampung Malaysia on Google Play

App ID: `my.kampung.malaysia` (it can never change once the app is published).

## 1. Make the upload key (once)

Do this yourself, so that nobody else ever sees the password. No Mac or Java is needed: open
[Google Cloud Shell](https://shell.cloud.google.com) in a browser and run

```
keytool -genkeypair -storetype PKCS12 -keystore kampung-upload.p12 -alias kampung -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Kampung Malaysia"
base64 -w0 kampung-upload.p12 > kampung-upload.txt
cloudshell download kampung-upload.p12
cloudshell download kampung-upload.txt
```

It asks for a new password. Keep `kampung-upload.p12` and the password somewhere safe (a password manager), and never put
them in this repository, which is public.

## 2. Give the key to the build (once)

In GitHub: Settings > Secrets and variables > Actions > New repository secret. Add three:

| Name | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | everything inside `kampung-upload.txt` |
| `ANDROID_KEYSTORE_USER` | `kampung` |
| `ANDROID_KEYSTORE_PASSWORD` | the password from step 1 |

Then delete `kampung-upload.txt`. The APK on the Releases page is signed with this key from then on too, so a copy
installed before that has to be uninstalled once.

## 3. Make the bundle (every release)

Actions > Google Play bundle > Run workflow, and type the version players will see (for example `1.0.0`). When it is done,
download `google-play-bundle` at the bottom of the run and unzip it: `KampungMalaysia-GooglePlay.aab` is the file to upload.
A file called `TEST-ONLY-do-not-upload.aab` means that the secrets of step 2 are missing.

## 4. Fill in the Play Console

One account costs US$25 once at [play.google.com/console](https://play.google.com/console/signup); Google checks your identity.

- **Main store listing**: the texts are in `ms` (use it as the default language), `zh-CN` and `en-US`; the pictures are
  `icon-512.png`, `feature-graphic-1024x500.png`, and what `tools/make_store_pictures.sh play` takes into `build/play`:
  `phone-<language>` for phones and `tablet` for tablets of 7 and 10 inches. (Google Play takes 9:16 only; those in `../pictures` are for Apple.)
- **App category**: Game, Simulation.
- **Privacy policy**: https://kampung-malaysia.aitomate.it.com/privacy/
- **Ads**: no. **Purchases**: none. **App access**: everything is open without logging in.
- **Content rating**: answer for what is in the game: mild cartoon fighting (tigers, pirates, soldiers with muskets) in which ordinary villagers can die too, of any age, without blood; hunting; and a tavern
  where villagers are seen drinking traditional rice wine and being tipsy (alcohol). No gambling and no chat. **Players do share something**: whoever posts a
  township puts its name, score and one small picture of the game on a scoreboard all players see. Say yes to that; each entry can be reported and hidden.
- **Target age**: 13 and over is the simplest. Choosing younger ages brings in Google's Families rules.
- **Updates**: Google Play does them. The preset `Google Play` carries the feature tag `store`, which leaves the game's own updater (`updater.gd`) out, and it does not ask for the right to install packages. Keep both that way.
- **Data safety**: the game sends data only if the player turns on cloud save or posts to the scoreboard. Read the form's own definitions, then declare,
  under *App activity > Other user-generated content*: collected, **optional**, for app functionality, encrypted on the way, deleted on request (the privacy page says how). The server also
  keeps a hashed IP address for a few days to stop abuse. "My app does not allow users to create an account": tick it; a kampung code is not an account, so the rule about deleting accounts does not apply.

## 5. The test with twelve people · 十二人测试

A personal account opened after 13 November 2023 must first run a **closed test with at least 12 people who stay in it for 14 days in a row**
([Google](https://support.google.com/googleplay/android-developer/answer/14151465)). Only then can you ask for the public release, which Google usually answers within a week.

1. Testing > Closed testing > create a track, upload the bundle, and make a list with the Gmail addresses of 15 to 20 friends (some will drop out).
2. Send them the link that Google shows. Each has to press "Become a tester" **and** install the game, and stay in for the 14 days.
3. Ask them for a few remarks and write them down: Google asks what you learned and changed.

个人账号必须先做封闭测试：至少 12 人连续参加 14 天，之后才能申请公开。请找 15 到 20 位有 Gmail 的朋友，把 Google 给的链接发给他们；每人都要按「成为测试者」并安装，14 天内不要退出。

## 6. Rules that changed in 2026 · 2026 年的新规则

- New apps and updates must be made for **Android 16 (API 36)** since 31 August 2026 ([Google](https://support.google.com/googleplay/android-developer/answer/11926878)): the game is.
- Phones with **16 KB memory pages** ([Android](https://developer.android.com/guide/practices/page-sizes)): the game's 64-bit parts are laid out for them; the workflow checks it every time.
- **Who makes an Android app must be known to Google**, also for apps that are *not* from Google Play. It holds since 30 September 2026 in Brazil, Indonesia, Singapore and Thailand, and in all countries from 2027
  ([Android](https://developer.android.com/developer-verification)). Your own APK on the Releases page will then need your verified name and the app's id with your key. The Play account does this at the same time:
  one more reason to begin here, and to **set the key of step 1 before more people install the present APK**, which is still signed with a throwaway test key.
  2027 年起所有国家的安卓手机都会要求应用的制作者经过 Google 验证，自己放出去的 APK 也一样。所以请尽早设好第 1 步的密钥。
- The first part of the bundle may be 200 MB; the game is about 83 MB.

## 7. Sending updates without uploading by hand (optional)

Google can let the workflow in by itself. There is **no key and no password**: each time, GitHub vouches that it is this workflow of this
repository on `main`, and Google gives it a pass for an hour. It can only reach the test tracks; going public stays your button in the Play Console.

1. In [Google Cloud Shell](https://shell.cloud.google.com) run `tools/android/play_login.sh` of this repository:
   `curl -fsSL https://raw.githubusercontent.com/WeiKhjan/kampung-melaka/main/tools/android/play_login.sh | bash`. It prints an email address and one line.
2. Play Console > Users and permissions > Invite new users: that email address; under *App permissions* add Kampung Malaysia with
   *View app information* and *Release apps to testing tracks* only.
3. GitHub > Settings > Secrets and variables > Actions > **Variables** > New repository variable: `GOOGLE_PLAY_LOGIN`, with that one line.
4. Actions > Google Play bundle > Run workflow > *only test the login*. It lists the tracks and changes nothing.

From then on: *make it and send it to the closed test*. What the testers read as "What's new" is in `whats-new/`, one file for each language, 500 letters at most.
