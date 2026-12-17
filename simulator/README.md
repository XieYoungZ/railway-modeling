# Railway Simulator · 沙盘工坊 · 0.4.4-bb02.1

这是独立的 Godot 4.7.2 标准版工程。启动 [railway.tscn](scenes/railway.tscn) 进入主页，从「新游戏」「继续游戏」或「加载游戏」打开一张[沙盘](scenes/workshop.tscn)。保留首盒预设、RS-1 行车和 GD04 机械展示台。编组和牵引物理尚未接入。Viewer v0.9.7 与 Studio v0.4.0 仍可独立使用。

[工程结构](../docs/development/ARCHITECTURE.md) · [游戏设计](../docs/planning/GDD.md) · [Roadmap](../docs/planning/ROADMAP.md) · [项目状态](../Railway_PROJECT_STATUS.md)

## 当前版本 · 沙盘工坊

[下载和启动](../README.md) · [玩家指南](../docs/play/README.md) · [随包说明](../docs/play/controls.txt) · [从源码复现和导出](#source) · [回归记录](../docs/planning/ROADMAP.md#verification)

从 GitHub 下载完整仓库后，先运行 [prepare.py](prepare.py) 准备模型和轨件数据，再在 Godot 导入 [project.godot](project.godot)。按 F5 启动整个游戏。当前源码 ZIP 不附带导出的 Windows 可执行文件。

1. 主页选 **新游戏**，输入名称，保留默认的 **M1-PC 环线** 和 **套装模式**。首次使用套装时选 **打开首盒 → 确认领取**，再点 **创建沙盘**。
2. 16 节轨道已经铺好。把游戏赠车 RS-1 从车卡拖到轨道上，按 F 可翻转，松手放车。空格启停，C 跟车。也可新建空白桌面自行拼轨，或点「首盒试车」一键铺轨并放车。
3. 从 **菜单 → 保存并返回主页** 换盘。「车辆仓库」可先选车再选盘。「我的收藏」显示全局持有量，套装模式下每盘独立扣除已用件。创意模式下可连续摆放 33 种轨件和 6 种景物。
4. 点 **建造 → 建筑与景物**，按车站、楼房、树木和小物件选件。按 Esc 清空手中工具后可点选或拖动物件。整盘操作移到 **菜单 → 沙盘管理**。
5. 在 **建造 → 桌板** 或 **菜单 → 沙盘管理 → 桌板** 中从四边接板。**新游戏 → 枫林环线** 可直接试跑五板 U 形线路。详见[扩建桌面](../docs/play/README.md#baseboards)。
6. 新游戏能选枫木、草原或沙漠。可在 **建造 → 桌板** 或 **菜单 → 沙盘管理 → 地表** 中随时[更换地表](../docs/play/README.md#ground)，按当前沙盘独立保存。

在主页或 **菜单 → 设置** 打开[画面设置](../docs/play/README.md#settings)，可在深色与浅色间切换。桌面版可调窗口、全屏、窗口分辨率、画质和垂直同步，网页版提供画质和 3D 渲染比例。设备偏好保存到 `user://display_settings.json`，各沙盘共用。

共享收藏保存在 `user://player_profile.json`，新盘分别使用 `user://board_<id>.json`，旧盘沿用 `user://network.json`。保存失败时保留当前沙盘。请在升级前[备份整个存档目录](../docs/play/README.md#save)，旧档迁移与库存规则见[存储说明](../docs/development/ARCHITECTURE.md#profile)。

以下操作按历史场景分别列出。

## 原版首盒操作 · v0.2.0-mvp

以下开箱和拼装适用于 [starter.tscn](scenes/starter.tscn)。

第一次玩，点「免费开箱」和「一键铺完」，再按空格。RS-1 会以 36 km/h 发车，按 C 跟车，按 B 鸣笛。想自己拼轨，可在收藏册查看 6 种轨件的数量、品番、铁路等效尺寸与 N 规格，按「铺下一节」后依次点击桌面高亮轨段。16 节闭环通过检查后 RS-1 自动上轨。

| 操作 | 效果 |
|---|---|
| 拖动旋钮 | 设定 0–96.5 km/h，调到正值直接发车，归零停车。也可从旋钮中心向上或向右拖动提速。 |
| 指向旋钮滚动滚轮，或按 ↑ / ↓ | 每次微调 1 km/h。仪表大字显示实际速度，小字显示设定速度。 |
| 发车、停车或空格 | 停车保留设定，再按一次按原设定发车。若设定为零则从 8 km/h 开始。 |
| 停车后点前进、倒车或按 F | 换向。行车中锁定方向。复位或 0 回到近侧直道，前进方向停车，设定 36 km/h。 |
| 鸣笛或 B，静音或 M | 停车时有柴油机怠速。行车用连续轮轨声，加速时柴油机声增强，减速时混入制动声。移近相机听得更清楚。 |
| 保存或 S | 手动写入当前沙盘。下一次打开时，行驶中的列车会自动续跑，停着的车保持停车。 |
| N 规格、铁路尺寸或 N | 切换标注顺序，保留速度、位置和运行时间。 |
| 左键拖动、右键拖动、滚轮、双击 | 分别为旋转、平移、缩放、恢复全景。C 跟车，H 隐藏界面，Esc 恢复全景和界面。 |
| 收藏册 → 重新拼装 | 停车并收回轨件，覆盖本次拼装进度。重新查看或拼装不会重复领取。 |
| F1 | 进入旧机械展示台。从展示台按 M 返回（当前版本为主页，v0.2 为首盒），按 F1 进入 FL01。 |

**本地单存档。** 开箱、铺轨、启停、松开旋钮等操作会保存，行车中每 3 个模拟秒自动保存。记录拼装阶段、已放轨件和连接、机车位置、方向、设定速度、启停、单位、镜头和静音。旧版仅有开箱记录时，首次恢复为完整环线和停好的 RS-1。

原生版使用 `user://starter.cfg`。Web 版依赖浏览器本地存储，建议使用同一浏览器和地址，保存后稍等再关闭。禁用存储、清除数据、移动文件或换浏览器都可能读不到原存档。浏览器可能需要先点击页面才会播放声音。

当前支持一台 RS-1 和 M1-PC 引导拼装，速度即时响应。演示机车单独提供。复轨和供电件是有区别的外观件。尚未开放自由编辑、购买、牵引物理或多车调度。

[首盒实测](../docs/planning/ROADMAP.md#verification)涵盖断口、闭合、轨迹、双向轮相、收藏和复位。两个直道各 109.12 m，R50.40 m，36 km/h 驶完 534.91254 m 用时 53.49125 模拟秒。首盒回归直接读取两端车钩节点。[FL06 单机限界检查](../docs/reference/FL06.md)记录车体、侧梯、转向架、车钩实体与桌边余量。

[MVP 验证记录](../docs/planning/ROADMAP.md#verification)涵盖旋钮、音效、保存和恢复。通用音效的素材与许可见[音源说明](scripts/audio/SOURCES.txt)。

<a id="fl01"></a>
## FL01 · 1:160 比例测试

从首盒按 F1 进入机械展示。在 RS-1 展示界面点击右上角「比例测试」，或按 F1。点击「开始」后，RS-1 会在固定的 R315 mm 测量圆上行驶。橙色圆点是起点，背景网格每格 50 mm。点击右上角「机械展示」可返回 GD04。两个场景切换时各自复位。

| 操作 | 效果 |
|---|---|
| 开始 / 暂停或空格 | 启停。停车时模型速度归零，保留设定档位及其预计圈时。 |
| 点击 km/h 按钮 | 循环切换 8、18、36、60、96.5 km/h。初始 36 km/h。 |
| 前进 / 倒车或 F | 改变行驶方向，保留位置与车头朝向。里程为有符号位移。 |
| 复位或 0 | 回到起点，停车，恢复 36 km/h 前进档。 |

中心显示桌面速度、设定档位的理论圈时、中心线参考点 X/Z 和里程。下表对应 1:160 的候选圆，数据以模拟时间为准。性能不足时，实际等待时间可能变长。

| 验证项 | 实测或计算 |
|---|---|
| RS-1 两车钩点距离 | 原型 16.75765 m，场景测得 104.7353 mm |
| 测量圆 | 半径 315 mm，周长 1979.2034 mm，等效原型 316.6725 m |
| 模型轨距 | 两轨顶内侧面间距约 9.0000 mm |
| 36 km/h | 原型 10 m/s，模型 62.5 mm/s，预计每圈 31.667254 秒 |

[自动测试](tests/scale_test.gd)对照车钩、轨顶网格、四个象限和起点过线时刻。30、60、120 Hz 正反向各三圈，详见[记录](../docs/planning/ROADMAP.md#verification)。本轮仅验证固定测量圆上的比例与速度。正式底板、模块拼轨和小半径外摆检查见[路线图](../docs/planning/ROADMAP.md#first-layout)。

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
- 机械展示入口为 scenes/main.tscn，当前项目入口为 scenes/railway.tscn，沙盘场景为 scenes/workshop.tscn，预设首盒为 scenes/starter.tscn。scripts/ 下的 core、construction、ui、railway、vehicles 分别负责主场景和机位、可编辑布局、界面、轨件和摆件、车辆机械运动。道砟与地面材质放在 shaders/。按键提示适用于桌面，窄屏建议横向查看。

<a id="source"></a>
## 从仓库复现

从仓库检出或更新资产后，在 simulator 目录运行下列命令。prepare.py 使用 Python 3 标准库读取[共享车辆清单](../docs/development/ASSET_STANDARDS.md)，对照仓库根目录的 assets/models.sha256 校验原模型，再准备两份 GLB 和运行时 stock.json，同时复制首盒所用的 tracks.json。完整工程包自带生成物，可直接导入。

```sh
python3 prepare.py
godot --headless --import
godot --headless --script tests/inspect.gd
godot --headless --script tests/motion_test.gd
godot --headless --script tests/scale_test.gd
godot --headless --script tests/starter_test.gd
godot --headless --script tests/audio_test.gd
godot --headless --script tests/save_test.gd
godot --headless --script tests/mvp_test.gd
```

[路线图中的验证摘要](../docs/planning/ROADMAP.md#verification)记录了等长换轨、分段网络、自由拼装、库存和旧档恢复的测试范围及结果。仓库只保留日常复用的检查和打包所需的资源验证。导出包不含 tests 目录。

要直接启动比例测试，可运行 `godot --scene res://scenes/scale_check.tscn`。

有图形显示时可以把 RAIL_SHOTS 环境变量指向已存在的绝对目录，去掉 --headless 运行检查。scale_test.gd 输出起点、各象限与返回起点五帧。inspect.gd 输出每车五张 PNG。train0 为 RS-1，train1 为 GG1，view0–4 对应界面从左至右。

FL01 独立体验版在临时构建副本内将 project.godot 的 run/main_scene 设为 `res://scenes/scale_check.tscn`，config/name 设为 `Railway Simulator FL01`。当前导出默认进入游戏主页。导出 Web 时使用 Godot 4.7.2 标准版的匹配 Web 模板。offline.py 只适配此版本的单线程模板。生成的 HTML 内嵌引擎与 PCK。工坊的网页单文件将浏览器落盘与引擎定期同步排队，保存期间按钮显示「写入中」。手动保存请等到「沙盘已保存」再关页，浏览器禁用本地持久化时请勿依赖重载。

```sh
mkdir -p build
godot --headless --export-release Web build/index.html
python3 offline.py build build/Railway_BB02.html
```

模型与涂装沿用原项目资产。Godot 遵循 [MIT 许可](assets/Godot-LICENSE.txt)，依赖许可见 [Godot notices](https://godotengine.org/license/)。中文界面使用 Noto Sans CJK SC 的字形子集，见 [SIL OFL](assets/OFL.txt)。扩展界面文案时需同步补充 assets/glyphs.txt 与 Label.otf。

## Windows x64 · 独立 EXE 与 PCK

按上文导入工程。安装与 Godot 4.7.2 标准版匹配的 Windows x86_64 导出模板，使用 Python 3.11 或更新版本运行 [打包脚本](../tools/build_pp05.py)。下例从 simulator 目录执行，第一个参数指向官方发布模板。脚本验证哈希、导出入口、运行资源、模板及 ZIP 完整性。Godot 回读检查不覆盖 Windows 真机与安全验收。

```sh
python3 ../tools/build_pp05.py /path/to/windows_release_x86_64.exe build/ux07
```

历史 GD04 使用内嵌资源的单文件 EXE。当前版本需将 Railway_BB02.exe 和 Railway_BB02.pck 放在同一个文件夹。预览包未签名，出现系统安全告警时停止运行，保留防护。
