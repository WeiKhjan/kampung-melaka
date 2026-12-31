# Windows

## Your own download: ready · 自己的下载：已经好了
`KampungMalaysia-Setup.exe` installs the game without administrator rights, in the language of the computer (中文, Bahasa Melayu or English), with a Start menu entry and, if wanted, one on the desktop.
The game's own update button goes on working. Removing the game keeps the saved kampungs. `KampungMalaysia-Windows.zip` stays for those who do not want to install.

**The blue warning** "Windows protected your PC" comes because the program has no paid signature and few people have downloaded it yet. Players choose *More info* > *Run anyway*.
蓝色提示「Windows 已保护你的电脑」是因为程序没有付费签名。玩家点「更多信息」>「仍要运行」就可以。

Ways to be rid of it · 怎样去掉它:

| Way 办法 | Cost 费用 | Remark 说明 |
|---|---|---|
| **Microsoft Store** (below 见下) | free 免费 | Microsoft signs it. **The best way for you 最适合你** |
| Microsoft's Artifact Signing (formerly Trusted Signing) | about US$10 a month | Not open to Malaysia: persons only in the US and Canada, companies in a list of countries without Malaysia 马来西亚不能申请 |
| A certificate from a dealer (OV) 向代理商买证书 | roughly US$150–300 a year | The warning still stays until enough people have downloaded the game 提示仍会出现一段时间 |

Sources: [Microsoft on ways of signing](https://github.com/MicrosoftDocs/windows-dev-docs/blob/docs/hub/apps/package-and-deploy/code-signing-options.md),
[Artifact Signing, who may use it](https://github.com/MicrosoftDocs/azure-docs/blob/main/articles/artifact-signing/quickstart.md).

If you do buy a certificate that comes as a `.p12`/`.pfx` file: secrets `WINDOWS_CERT_P12_BASE64` (the file as base64 text) and `WINDOWS_CERT_PASSWORD`; every build then signs by itself.
Most dealers now keep the key on a USB stick or on their own server instead. Then `tools/windows/sign.sh` has to be changed for that dealer: ask before you buy.

## Microsoft Store
1. Done: the account is registered, the name `Kampung Malaysia` reserved, and its product identity stands in `.github/workflows/desktop-stores.yml`.
   已完成：帐号已注册，名字已保留。
2. GitHub > Actions > **Steam and Microsoft Store** > Run workflow, with a version higher than the last one. The run also installs the package on a Windows computer and starts it.
3. Open the finished run, download `microsoft-store-package` under Artifacts, unzip, and upload `KampungMalaysia-MicrosoftStore.msix` in Partner Center > Packages.
4. It asks why the package wants `runFullTrust`. Answer: *A desktop game made with the Godot engine; it runs as an ordinary Windows program.*
5. Age questions: as in [../apple/README.md](../apple/README.md). Texts: the ones in `../google-play` without the word Android; pictures: `../pictures/wide`.

One difference to tell players: when a copy from the Microsoft Store is removed, Windows removes its saved kampungs too. A cloud save code (Settings > Cloud save) keeps them.
从 Microsoft Store 安装的版本，卸载时存档会一起删除；先到「设置 → 云存档」拿一个码。
