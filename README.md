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

首次进入会看到空桌。**点左下「首盒试车」，再点「发车」**，即可用[掌上 DCC 手柄](docs/play/README.md#handset)控制 RS-1。

想自己放车时，点右侧 **线路 → 重铺首盒 → 确认重铺**。从下方拖动黄绿色的 RS-1 车卡到环线上，按 **F** 选择车头朝向，松手放车。也可以点「车辆」，再点轨道。

按 **空格** 发车或停车，**↑ / ↓** 调速，**C** 跟车，**B** 鸣笛。停车后可以在「线路」页拖动车身换位置，或点「收车」再铺轨。闭环可以连续绕行。开放线路上，车会在尽头前减速并停稳，按 **F** 换向，再按 **空格** 开回去。

> 已有进度会自动恢复。当前只有一个存档，重铺会替换并保存整张沙盘。想继续上次的线路，直接开车或接着搭就行。

*分段示例里的两条线路。把 RS-1 拖到左边的环线上绕圈，或在右边直线上试试自动停车。*

[![把 RS-1 放在环线弯道上，箭头指示车头方向。](docs/play/images/rs1.png)](docs/play/README.md#placement)

[玩家指南](docs/play/README.md) · [启动遇到问题](docs/play/README.md#help) · [更多文档](docs/README.md)
