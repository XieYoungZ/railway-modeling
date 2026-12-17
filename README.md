# Railway Simulator · 桌面铁路沙盘

## [下载 Windows x64 版 · ZIP · 47 MiB](https://raw.githubusercontent.com/XieYoungZ/railway-modeling/576e97592f23bee22d508882a4b22ff81856aa25/RailwaySimulator-0.4.0-alpha.1-Win64.zip)

**[v0.4.0 Alpha 1](https://github.com/XieYoungZ/railway-modeling/releases/tag/simulator/v0.4.0-alpha.1)**　·　[离线网页版 · HTML · 28 MiB](https://raw.githubusercontent.com/XieYoungZ/railway-modeling/576e97592f23bee22d508882a4b22ff81856aa25/RailwaySimulator-0.4.0-alpha.1.html)　·　[游玩指南](https://github.com/XieYoungZ/railway-modeling/blob/7ca08ab822069bbc4556ebed68652cb71b45729a/docs/play/README.md)　·　[SHA-256](https://raw.githubusercontent.com/XieYoungZ/railway-modeling/576e97592f23bee22d508882a4b22ff81856aa25/SHA256SUMS.txt)

**Windows**　点上方下载链接，右键 ZIP 选择「全部解压」，双击 **`Railway_PP06.exe`**。请将 EXE 和 PCK 保留在同一个文件夹。无需安装 Godot 或 Python。

**网页版**　右键点击「离线网页版」，选择「链接另存为」，保留 `.html` 后缀。用支持 WebGL 2 的桌面浏览器打开。把文件留在固定位置，用同一浏览器继续游戏。

> Windows 包尚未签名。如遇安全警报，请停止运行并保留系统防护。升级前请先[备份存档](https://github.com/XieYoungZ/railway-modeling/blob/7ca08ab822069bbc4556ebed68652cb71b45729a/docs/play/README.md#save)。网页版与 Windows 版的存档各自独立。

![Railway Simulator 游戏主页与 C&NW 1066 号 RS-1](docs/play/images/home.png)

在枫木桌上用 33 种 N 规格轨件拼出自己的铁路。把黄绿涂装的 RS-1 放上轨道，转动手柄旋钮，看它从眼前驶过。

## 让第一台车跑起来

1. 在主页点 **新游戏**，给沙盘起名，保留默认的 **M1-PC 环线** 和 **套装模式**。
2. 第一次玩时点 **打开首盒 → 确认领取**，再点 **创建沙盘**。桌上已有一圈 16 节轨道。
3. 把下方的 RS-1 车卡拖到轨道上。按 **F** 可翻转车头，松手放车，按 **空格** 发车。用[掌上 DCC 手柄](https://github.com/XieYoungZ/railway-modeling/blob/7ca08ab822069bbc4556ebed68652cb71b45729a/docs/play/README.md#handset)调速，按 **C** 跟车、**B** 鸣笛。

想换一张桌子，选 **菜单 → 保存并返回主页**。用「继续游戏」回到上次的沙盘，或在「加载游戏」里挑一张。每张沙盘保留各自的线路和行车进度，都能用到你的全部收藏。

[自己拼第一圈](https://github.com/XieYoungZ/railway-modeling/blob/7ca08ab822069bbc4556ebed68652cb71b45729a/docs/play/README.md#build)　·　[试试尽头停车](https://github.com/XieYoungZ/railway-modeling/blob/7ca08ab822069bbc4556ebed68652cb71b45729a/docs/play/README.md#driving)　·　[按键与存档](https://github.com/XieYoungZ/railway-modeling/blob/7ca08ab822069bbc4556ebed68652cb71b45729a/docs/play/README.md#controls)　·　[启动遇到问题](https://github.com/XieYoungZ/railway-modeling/blob/7ca08ab822069bbc4556ebed68652cb71b45729a/docs/play/README.md#help)

<details>
<summary>从源码运行游戏</summary>

[下载 main 源码 ZIP](https://github.com/XieYoungZ/railway-modeling/archive/refs/heads/main.zip)。GitHub 的 Code → Download ZIP 和 Release 下的 Source code 都是源码包。需要现成的游戏时，请使用页面顶部的下载链接。

1. 安装 [Python 3](https://www.python.org/downloads/)，下载并解压 [Godot 4.7.2 标准版](https://godotengine.org/download/archive/4.7.2-stable/)。运行游戏无需 Blender 或导出模板。
2. 完整解压游戏源码 ZIP，打开能同时看到 `simulator` 和 `assets` 的文件夹。
3. 在这个文件夹打开终端，按系统运行下面的一条命令。看到两行 `OK` 就表示模型已准备好。

   | 系统 | 准备模型 |
   |---|---|
   | Windows（在文件夹空白处右键 → 在终端中打开） | `py -3 simulator/prepare.py` |
   | macOS / Linux | `python3 simulator/prepare.py` |

4. 打开 Godot，在项目管理器点「导入」，选择 **`simulator/project.godot`**。进入编辑器，等资源导入完成，按 **F5** 运行游戏。

下次直接在 Godot 里打开这个项目，按 F5 即可。

**main 源码版** 已加入底部零件盒、画面设置、可扩展桌板和三种地表。打开 **新游戏 → 枫林环线 → 草原 → 创建沙盘** 可直接试跑。[源码版操作说明](docs/play/README.md) · [切换版本前备份存档](docs/play/README.md#save)

[开发文档](docs/README.md)

</details>
