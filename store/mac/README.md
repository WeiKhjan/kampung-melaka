# Mac

Today players download `KampungMalaysia-Mac.zip`. It is not signed by you, so macOS stops it the first time and they have to allow it in
System Settings > Privacy & Security. With the Apple account from [../apple/README.md](../apple/README.md) (US$99 a year, the same one) that warning goes away.
现在的 Mac 版没有签名，第一次打开会被拦住。有了苹果账号（和 iPhone 同一个，不必再付钱），这个提示就会消失。

## Make the certificate (once) · 制作证书
No Mac is needed. Open [Google Cloud Shell](https://shell.cloud.google.com) in a browser and run

```
openssl genrsa -out mac.key 2048
openssl req -new -key mac.key -out mac.csr -subj "/CN=Kampung Malaysia"
cloudshell download mac.csr
```

Then developer.apple.com > Certificates > **+** > **Developer ID Application** (G2 Sub-CA) > upload `mac.csr` > download `developerID_application.cer`.
Only the account's holder can do this. Upload that file into Cloud Shell (⋮ > Upload) and run

```
curl -O https://www.apple.com/certificateauthority/DeveloperIDG2CA.cer
openssl x509 -inform der -in DeveloperIDG2CA.cer -out g2.pem
openssl x509 -inform der -in developerID_application.cer -out mac.pem
openssl pkcs12 -export -legacy -inkey mac.key -in mac.pem -certfile g2.pem -out mac.p12
base64 -w0 mac.p12 > mac.txt
cloudshell download mac.txt
cloudshell download mac.p12
```

It asks for a new password. Secrets on GitHub: `MAC_CERT_P12_BASE64` = everything in `mac.txt`; `MAC_CERT_PASSWORD` = that password.
Keep `mac.p12` and the password safe, delete the rest: `rm mac.*`.

From then on every build signs the app and has Apple check it ("notarise"), which adds a few minutes. It also uses `APPLE_API_KEY_P8`, `APPLE_API_KEY_ID`
and `APPLE_API_ISSUER_ID` from the iPhone guide. Without the secrets the build does what it does today.

## The Mac App Store · 苹果电脑商店
Possible later with the same account, but it needs another kind of certificate, a "sandbox" around the game, which moves the saved kampungs to another folder, and a build
made with a newer Mac kit than the engine's present one. I would leave it: Mac players can use the download, or Steam.
暂时不建议：要另一种证书和「沙盒」，存档位置也会改变。

[Developer ID](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) · [notarising](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)
