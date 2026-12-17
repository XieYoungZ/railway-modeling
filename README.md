# Railway Simulator · 桌面铁路沙盘

在桌上铺一圈 M1-PC，放上黄绿涂装的 RS-1，转动手柄旋钮，看它从眼前驶过。也可以新开一张空桌，用 33 种 N 规格轨件自由拼搭。

**[下载游戏源码 ZIP](https://github.com/XieYoungZ/railway-modeling/archive/refs/heads/main.zip)**　·　[自己拼第一圈](docs/play/README.md#build)　·　[按键与存档](docs/play/README.md#controls)

## 下载后怎么打开

上方链接下载的是游戏源码。解压后用 Godot 运行，源码包里没有 EXE。

1. 安装 [Python 3](https://www.python.org/downloads/)，下载并解压 [Godot 4.7.2 标准版](https://godotengine.org/download/archive/4.7.2-stable/)。运行游戏无需 Blender 或导出模板。
2. 完整解压游戏源码 ZIP，打开能同时看到 `simulator` 和 `assets` 的文件夹。
3. 在这个文件夹打开终端，按系统运行下面的一条命令。看到两行 `OK` 就表示模型已准备好。

   | 系统 | 准备模型 |
   |---|---|
   | Windows（在文件夹空白处右键 → 在终端中打开） | `py -3 simulator/prepare.py` |
   | macOS / Linux | `python3 simulator/prepare.py` |

4. 打开 Godot，在项目管理器点「导入」，选择 **`simulator/project.godot`**。进入编辑器，等资源导入完成，按 **F5** 运行游戏。

下次直接在 Godot 里打开这个项目，按 F5 即可。

## 让第一台车跑起来

1. 在主页点 **新游戏**，给沙盘起名，保留默认的 **M1-PC 环线** 和 **套装模式**。
2. 第一次玩时点 **打开首盒 → 确认领取**，再点 **创建沙盘**。桌上已有一圈 16 节轨道。
3. 把下方的 RS-1 车卡拖到轨道上。按 **F** 可翻转车头，松手放车，按 **空格** 发车。用[掌上 DCC 手柄](docs/play/README.md#handset)调速，按 **C** 跟车、**B** 鸣笛。

想换一张桌子，选 **菜单 → 保存并返回主页**。用「继续游戏」回到上次的沙盘，或在「加载游戏」里挑一张。每张沙盘保留各自的线路和行车进度，都能用到你的全部收藏。

*分段示例里的两条线路。把 RS-1 拖到左边的环线上绕圈，或在右边直线上试试自动停车。*

[![把 RS-1 放在环线弯道上，箭头指示车头方向。](docs/play/images/rs1.png)](docs/play/README.md#placement)

[玩家指南](docs/play/README.md) · [启动遇到问题](docs/play/README.md#help) · [更多文档](docs/README.md)
