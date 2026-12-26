# 满剌加物语 · Kampung Melaka

耕田 · 打猎 · 养成 —— 以十五世纪**马六甲王朝（满剌加苏丹国）**为背景的微缩景观经营游戏。
A cosy farming, hunting and village-raising game set in the 15th-century **Malacca Sultanate**, drawn as a tilt-shift miniature diorama.

| | |
|---|---|
| ![白天的市镇](docs/town-day.jpg) | ![夜里老虎进村，武士迎战](docs/city-night.jpg) |
| ![黄昏时商船靠岸](docs/harbour-sunset.jpg) | <img src="docs/phone-upgrade.jpg" width="300" alt="手机竖屏：建筑升级面板"> |

用 **Godot 4.6** 制作，同一份代码可出 **Android APK**、**浏览器版**（也可在 iPhone 上「添加到主屏幕」）和 **iOS Xcode 工程**。
界面语言：中文 / English / Bahasa Melayu（游戏内随时切换）。

## 玩法 · What you do

| | |
|---|---|
| 🌾 **耕田** | 开垦稻田（sawah）、香料园、牲畜栏、渔栈；下雨时稻田和香料长得更快 |
| 🏹 **打猎** | 建猎人小屋，猎人进丛林追鹿和野鸡；点丛林里的猎物可以指定目标 |
| 🏠 **养成** | 村民增加 → 盖高脚屋 → 升级王宫：甘榜 → 市镇 → 港城 → 王城 → 帝都 |
| ⬆️ **升级** | **每一座建筑都能升级**（资源够、王宫等级够即可），外观随等级变化：旧亚答屋顶 → 金色新亚答 → 铁木瓦顶，加上石基、金饰、旗帜和新的附属建筑 |
| 🥋 **马来武士** | 在武术场（Gelanggang Silat）训练 Pendekar，抵御夜里进村的老虎和从海上来的海盗（lanun） |
| 🏮 **峇峇娘惹** | 峇峇娘惹店屋把香料和稻米做成娘惹糕点和货品，换成金币 |
| ⛵ **海上贸易** | 建港口后，大明宝船和古吉拉特商船会定期靠岸做买卖 |
| ⭐ **英雄** | 蒂玛大婶、猎王贾法、武士阿旺、娘惹美兰、马船长、水师提督，各有加成，可用金币升级 |
| 🦌 **白鼠鹿** | 传说中让拜里米苏拉决定建城的白鼠鹿偶尔现身，点它讨个祥瑞 |

还有昼夜交替、下雨、萤火虫、离线收益，以及 25 个循序渐进的任务。

操作：拖动 = 移动镜头；滚轮 / 双指 = 缩放；点建筑 = 查看 / 升级 / 移动 / 拆除。

## 下载和游玩 · Getting the game

每次推送到 `main`，GitHub Actions（`.github/workflows/build.yml`）会自动构建，并更新 **Releases → latest**：

| 平台 | 文件 | 说明 |
|---|---|---|
| **Android** | `KampungMelaka-Android.apk` | 下载后直接安装（需要允许「安装未知来源应用」）。默认是测试签名；要上架或长期更新，请在仓库 Secrets 里加 `ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_USER`、`ANDROID_KEYSTORE_PASSWORD` |
| **浏览器** | `KampungMelaka-Web.zip` | 解压后放到任何静态网站空间。仓库设为 **public** 后，工作流会自动发布到 GitHub Pages：`https://<用户名>.github.io/kampung-melaka/` |
| **iOS** | `KampungMelaka-iOS-Xcode.zip` | Xcode 工程。需要一台 Mac 和 Apple 开发者账号：打开工程 → 选自己的 Team → 运行到 iPhone。没有 Mac 的话，用 iPhone 的 Safari 打开浏览器版，再「分享 → 添加到主屏幕」即可像 App 一样全屏玩 |

> 仓库是私有的时候，GitHub 免费方案不提供 Pages，所以浏览器版要等仓库公开后才会有网址；在那之前可以下载 zip 自己托管，或在本机运行（见下）。

## 本机运行 · Run it yourself

1. 安装 [Godot 4.6](https://godotengine.org/download)（标准版即可）。
2. 用 Godot 打开 `game/project.godot`，按 F5。

命令行：

```bash
godot --path game                                  # 运行
godot --headless --path game --export-release Web ../build/web/index.html   # 导出浏览器版（需要导出模板）
python3 -m http.server -d build/web 8000           # 然后打开 http://localhost:8000
```

自动检查（工作流里也会跑）：

```bash
# 让内置的自动玩家玩 40 个游戏分钟，任何脚本错误都会显示出来
godot --headless --path game -- --fresh --bot=2400 --speed=20
# 截图（需要显示环境，例如 xvfb-run）
godot --path game -- --fresh --demo=town --t=0.3 --shot=/tmp/town.png --wait=8
```

## 项目结构 · Layout

```
game/
  project.godot, main.tscn, export_presets.cfg
  scripts/
    main.gd      启动、点击分发          game.gd    模拟：资源、建筑、升级、任务、事件、存档
    agents.gd    村民、猎人、武士、动物、海盗、商船   ui.gd      全部界面（代码生成，横竖屏自适应）
    data.gd      建筑 / 英雄 / 任务数值     lang.gd    中 / 英 / 马来文
    models.gd    所有建筑和船的程序化模型（含各等级外观）
    chars.gd     Q 版人物和动物            terrain.gd 地形、河流、瀑布、丛林
    sky.gd       昼夜、天气、移轴后期       mb.gd      网格生成器
    thumbs.gd    用游戏模型渲染图标         sfx.gd     音效和音乐
  shaders/       茅草、木纹、瓦片、水面、移轴等着色器
  assets/audio   音乐和音效（由 tools/make_audio.py 合成）
  assets/fonts   界面字体（霞鹜文楷子集）
tools/
  make_audio.py  合成全部声音      make_icons.py  生成应用图标
```

## 素材和授权 · Credits

- **美术**：全部模型、贴图效果和图标都由本仓库的代码生成，没有使用外部美术素材。
- **声音**：音乐（甘美兰风格）、环境声和音效全部由 `tools/make_audio.py` 合成，没有采样或下载的音频。
- **字体**：[霞鹜文楷 LXGW WenKai](https://github.com/lxgw/LxgwWenKai)（SIL Open Font License 1.1，见 `game/assets/fonts/OFL.txt`），只保留了常用汉字和游戏用到的字符；按 OFL 对修改版的要求，子集字体内部已改名为 “Kampung UI”。
- **引擎**：[Godot Engine](https://godotengine.org)（MIT）。

历史背景参考《马来纪年》里拜里米苏拉与白鼠鹿的建城传说，以及郑和船队到访满剌加的记载；人物和剧情为游戏创作。
