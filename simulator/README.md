# Railway Simulator · v0.1.0 GD04

这是独立的 Godot 4.7.2 标准版工程。当前演示两台机车的轮对、转向架和 GG1 双弓。编组和牵引物理尚未接入。Viewer v0.9.7 与 Studio v0.4.0 仍可独立使用。

[工程结构](../docs/ARCHITECTURE.md) · [游戏设计](../docs/GDD.md) · [Roadmap](../docs/ROADMAP.md) · [项目状态](../Railway_PROJECT_STATUS.md)

**下一版 v0.2 First Layout** 计划让一台 RS-1 沿预拼的正圆弯轨在桌面上实际移动。当前 GD04 仍是机械展示台，机车留在原处，枕木后移，地面保持静止。详见[首圈目标与验收](../docs/ROADMAP.md#first-layout)。

## GD04 原型操作

> **Windows 安全提示**　用户报告 Microsoft Defender 拦截了 GD03 的 RailwaySimulator_Win64.zip，检测名为 Trojan:Script/Sabsik.FL.A!ml。原因尚待复核。GD04 没有独立的安全结论。请勿通过添加排除项或关闭防护来运行被拦截的文件。

先选「轮对」再点「开始」，点速度数字逐档切换。按 F 观察反转。切回全景试左右弯，GG1 可以分别操作 A、B 弓。上一版 [GD03](https://github.com/XieYoungZ/railway-modeling/releases/tag/v0.1.0-alpha.1) 仍保留静态展示。

完整工程 ZIP 已含两台原车 GLB。解压后在 Godot 项目管理器点「导入」，选 project.godot。等首次资源导入完成，按 F5 或点右上角运行项目。场景由脚本在运行时生成，编辑器初始只显示 Railway 根节点。无需 Blender、Python 或导出模板即可在编辑器运行。

| 操作 | 控制 |
|---|---|
| 选择 RS-1 / GG1 | 右上按钮或 1 / 2 |
| 全景、侧面、端面、俯视、A 端车钩、轮对 | 下方六个按钮 |
| 旋转、平移、缩放 | 左键拖动、右键或中键拖动、滚轮 |
| 触摸 | 单指旋转，双指平移与缩放 |
| 回到全景 | 双击场景、R 或全景按钮 |
| 柔光 / 暖阳 | 右上灯光按钮或 L |
| 隐藏 / 恢复界面 | H，Esc 也可恢复 |
| 开始 / 暂停、换向、机械复位 | 空格、F、数字 0，或点下方按钮 |
| 展示速度、轨道形状 | 点速度数字换挡，点直线依次切换左弯、右弯、直线 |
| GG1 受电弓 | 右上 A、B 按钮显示可执行的动作，停车也可以操作 |

## 机械演示

本版在固定机位下移动枕木、垫板和道钉，轨道为直线或 R180 恒定圆弧。切换时直接更换曲率。速度即时改变，切车自动停车。GD04 没有模拟电网供电、摩擦或接触力，也没有惯性。轨道和底座为有限长度的检视台。高速时轮对和枕木可能有频闪，建议用 2–8 km/h 检查。

| 接口 | 数据来源及动作 | 检查 |
|---|---|---|
| RS-1 轮对和 FrameA/B | R24，轮半径 0.508 m，轴距 2.8448 m，两架枢轴距 9.4488 m | 两轴弦中点确定枢轴，四轴贴合圆弧 |
| GG1 轮对、FrameA/B 和 PilotA/B | P253，动轮半径 0.7239 m，导轮半径 0.4572 m。三动轴刚性共架，共用中央铰接点 | R180 内外轴中心偏差平衡，最大约 6.03 mm。导架单独对弦 |
| GG1 双弓 | P253 与 viewer/src/gg1.json，臂长 1.46 m，0.066–0.92 rad，A 初始 0%，B 初始 86% | 两端各 101 档左右臂尖与滑板连接位置复核 |

## 模型与渲染

- 轴向沿用 GLB 的 +X 朝 A 端、+Y 向上。轨顶 0 m，两股轨头各宽 70 mm，内距 1,435 mm，直线展示轨长 54 m。轨枕、垫板和道钉使用 MultiMesh，模型采用原始面数，关闭自动 LOD 与几何压缩。
- CNW1066 R24 保留 167,124 三角面、404 个网格实例和 22 种材质。PRR4935 P253 保留 164,342 三角面、639 个网格实例和 31 种材质。原始彩色图集均为 4,096 × 2,048。两端车钩高 0.88 m。相机依照各车的实际车钩坐标对焦。
- 采用 Compatibility 渲染。GLB 中 RS-1 的 Glass • smoke blue 未写入底色，默认显示纯白。运行时仅对这块玻璃使用烟蓝色 #233a43 近似，未改写 GLB。光照、地面、道砟为展示近似，未做历史色彩标定或移植 Viewer 做旧层。
- 入口为 scenes/main.tscn。scripts/ 下的 core、ui、railway、vehicles 分别负责主场景和机位、界面、展示轨道、车辆机械运动。道砟与地面材质放在 shaders/。按键提示适用于桌面，窄屏建议横向查看。

## 从仓库复现

从仓库检出或更新资产后，在 simulator 目录运行下列命令。prepare.py 使用 Python 3 标准库读取[共享车辆清单](../docs/ASSET_STANDARDS.md)，对照仓库根目录的 assets/models.sha256 校验原模型，再准备两份 GLB 和运行时 stock.json。完整工程包自带生成物，可直接导入。

```sh
python3 prepare.py
godot --headless --import
godot --headless --script tests/inspect.gd
godot --headless --script tests/motion_test.gd
```

有图形显示时可以把 RAIL_SHOTS 环境变量指向已存在的绝对目录，去掉 --headless 运行同一检查，会输出每车五张 PNG。train0 为 RS-1，train1 为 GG1，view0–4 对应界面从左至右。

导出 Web 时使用 Godot 4.7.2 标准版的匹配 Web 模板。offline.py 只适配此版本的单线程模板。生成的 HTML 内嵌引擎与 PCK，不依赖托管服务。

```sh
mkdir -p build
godot --headless --export-release Web build/index.html
python3 offline.py build build/RailwaySimulator_GD04.html
```

模型与涂装沿用原项目资产。Godot 遵循 [MIT 许可](assets/Godot-LICENSE.txt)，依赖许可见 [Godot notices](https://godotengine.org/license/)。中文界面使用 Noto Sans CJK SC 的字形子集，见 [SIL OFL](assets/OFL.txt)。扩展界面文案时需同步补充 assets/glyphs.txt 与 Label.otf。

## Windows x64 单文件版

历史构建 RailwaySimulator_GD04_Win64.zip 内的 RailwaySimulator_GD04.exe 已包含两台车、引擎和工程数据。此原型未签名，需要支持 OpenGL 3.3 的图形驱动。

复现时安装 Godot 4.7.2 官方 Windows x86_64 导出模板，先按上文导入工程，再使用 Windows x64 预设导出。以下最后一条只在 Godot 中检查 EXE 内嵌包，Windows 实机启动需单独验收。

```sh
mkdir -p build
godot --headless --export-release "Windows x64" build/RailwaySimulator_GD04.exe
godot --headless --main-pack "$PWD/build/RailwaySimulator_GD04.exe" --script "$PWD/tests/inspect.gd"
```
