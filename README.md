# Railway Simulator · 桌面铁路沙盘

从一张空桌开始，用 33 种 N 规格轨件拼出自己的铁路。接好最后一节，放上黄绿涂装的 RS-1，转动遥控器旋钮，看它从眼前驶过。

**[下载游戏源码 ZIP](https://github.com/XieYoungZ/railway-modeling/archive/refs/heads/main.zip)**　·　[自己拼第一圈](docs/play/README.md#build)　·　[按键与存档](docs/play/README.md#controls)

## 下载后怎么打开

当前版本需要用 Godot 运行。ZIP 里没有游戏 EXE，GitHub Releases 里的旧版展示台和性能测试也不包含这个沙盘。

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

首次进入会看到空桌。点右侧 **线路 → 重铺首盒 → 确认重铺 → 放车**，就能在 16 节的 M1-PC 环线上试车。

按 **空格** 发车或停车，**↑ / ↓** 调速，**C** 跟车，**B** 鸣笛。想自己搭一圈，停车后点「收车」再打开「零件」。

> 已有进度会自动恢复。当前只有一个存档，重铺会替换并保存整张沙盘。想继续上次的线路，直接开车或接着搭就行。

*下图是用 12 节轨件手拼的环线。点击图片查看拼法。*

[![在自己拼好的 12 节环线上，RS-1 等待发车。下方是调速旋钮，右侧是线路面板。](docs/play/images/rs1.png)](docs/play/README.md)

[玩家指南](docs/play/README.md) · [启动遇到问题](docs/play/README.md#help) · [更多文档](docs/README.md)
