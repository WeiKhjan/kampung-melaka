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

- **Main store listing**: the texts are in `ms` (use it as the default language), `zh-CN` and `en-US`; the pictures are
  `icon-512.png` and `feature-graphic-1024x500.png`.
- **App category**: Game, Simulation.
- **Privacy policy**: https://kampung-malaysia.aitomate.it.com/privacy/
- **Ads**: no. **Purchases**: none. **App access**: everything is open without logging in.
- **Content rating**: answer for what is in the game: mild cartoon fighting (tigers, pirates), hunting, and a tavern
  that serves traditional rice wine (alcohol). No gambling, no chat, nothing shared between players.
- **Target age**: 13 and over is the simplest. Choosing younger ages brings in Google's Families rules.
- **Updates**: Google Play does them. The preset `Google Play` carries the feature tag `store`, which leaves the game's own updater (`updater.gd`) out, and it does not ask for the right to install packages. Keep both that way.
- **Data safety**: the game sends data only if the player turns on cloud save. Read the form's own definitions, then declare
  the saved game progress (optional, for app functionality, encrypted on the way, can be deleted on request). The server also
  keeps a hashed IP address for a few days to stop abuse.
