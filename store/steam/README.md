# Steam

## Ready or not · 准备好了吗
Ready: builds for Windows, Mac and Linux (Steam Deck) without the game's own updater; the upload; covers, icons and pictures; texts.
Not ready · 还没好:

1. **A film of play.** Steam wants at least one trailer that shows the game itself, up to 1920x1080. Record one to two minutes on your PC (Windows key + Alt + R records the window).
2. **Controller.** The game is played with mouse or finger. The keyboard only moves the view, walks (WASD), acts (E or Space) and goes back (Esc); menus need the mouse. There is no controller support.
   On a Steam Deck it works by touch or with the right pad as a mouse, so say **"no controller support"** on the page. It cannot become "Deck Verified" like this, at best "Playable". Real controller support is a job of its own.
3. **Small words on a Deck.** The game is easy to read at 1280x800; only the record for bug reports and one line about the device are small, just above Steam's least size (9 pixels).

需要一段试玩短片（必须）。目前不支持手柄：在 Steam Deck 上只能用触屏或右触控板当鼠标，所以页面上请写「不支持手柄」。

## Steps · 步骤
1. [partner.steamgames.com](https://partner.steamgames.com): join, **US$100** for each game. For a free game this does not come back (it returns after US$1,000 of sales).
   They check your identity, bank account and tax form: days to weeks. After paying there is a wait of about three weeks to a month before a first game can come out.
2. Create the app "Kampung Malaysia". Note its number. GitHub > Settings > Secrets and variables > Actions > **Variables**: `STEAM_APP_ID`.
3. SteamPipe > Depots: three depots, in this order, so that their numbers are the app's number +1, +2, +3: **Windows**, **macOS**, **Linux** (set the system of each). Add all three to the game's package, then Publish.
4. Installation > General. Folder: `Kampung Malaysia`. Launch options:
   Windows `Kampung Malaysia.exe` · macOS `Kampung Malaysia.app` · Linux `KampungMalaysia.x86_64`.
5. Cloud (saved kampungs on every computer) > Steam Auto-Cloud. Quota 100 MB, 200 files. One root path, and two overrides:

   | | Root | Folder | Files | System |
   |---|---|---|---|---|
   | Path | `WinAppDataRoaming` | `Godot/app_userdata/Kampung Malaysia` | `*.json` and a second line with `cloud.cfg` | All OSes |
   | Override | macOS | `MacAppSupport` | same folder | |
   | Override | Linux | `LinuxXdgDataHome` | folder with a small g: `godot/app_userdata/Kampung Malaysia` | |

   Turn **recursive** on, and leave the folders `logs` and `shader_cache` out. Try it with two computers before you trust it.
6. An account only for uploading: make a second Steam account, invite it under Users & Permissions with "Edit App Metadata" and "Publish App Changes To Steam". On your PC get
   [steamcmd](https://developer.valvesoftware.com/wiki/SteamCMD), run `steamcmd +login THAT_ACCOUNT +quit` and type the code Steam sends. Turn the file `config\config.vdf` beside it into text
   (PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("config\config.vdf")) | Set-Clipboard`). Secrets: `STEAM_USERNAME`, `STEAM_CONFIG_VDF`. The login runs out from time to time; then do this step again.
7. GitHub > Actions > **Steam and Microsoft Store** > Run workflow. The builds arrive on the branch `beta` (create it once under Builds). Try it from your Steam library, then set it live for everybody by hand on the Builds page.
8. Store page: `english`, `schinese`, `malay` here hold the short text and "About this game". (If Steam does not offer Malay for the page, put the Malay text below the English one.)
   Covers: `art`. Pictures: `../pictures/wide`, at least five.
9. **Content survey**: alcohol yes, cartoon violence yes, everything else no. It also asks about things made with AI that players see: read [../DECIDE-FIRST.md](../DECIDE-FIRST.md), point 7, and answer truthfully.
10. The page has to stand as "coming soon" for at least two weeks; page and build are each looked at for some 3 to 5 working days.

The covers · 封面: `header_capsule` 920x430, `small_capsule` 462x174, `main_capsule` 1232x706, `vertical_capsule` 748x896, `library_capsule` 600x900, `library_header` 920x430,
`library_hero` 3840x1240 (no words on it), `library_logo` 1280x720 (transparent), `app_icon` 184x184, `shortcut_icon` 256x256.

Steam's pages could only be read through a search engine for this guide, not opened. Their own words count:
[covers](https://partner.steamgames.com/doc/store/assets/standard) · [library](https://partner.steamgames.com/doc/store/assets/libraryassets) · [trailer](https://partner.steamgames.com/doc/store/trailer) ·
[fee](https://partner.steamgames.com/doc/gettingstarted/appfee) · [review](https://partner.steamgames.com/doc/store/review_process) · [cloud](https://partner.steamgames.com/doc/features/cloud) · [Deck](https://partner.steamgames.com/doc/steamdeck/compat)
