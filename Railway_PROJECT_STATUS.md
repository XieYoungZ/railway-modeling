# Railway · Simulator、建模、Viewer 与 Studio 项目交接

**2026-12-16 · [PP02b Windows 测试预览](docs/PP02b.md)**　C / D 方向已获认可。测试包内可在看车时开关景深，平原、沙漠已加入[沙盘规划](docs/GDD.md)。Windows 实测报告待回传。默认游戏和 main 保留原基线。

**2026-12-16 · [PP02a / PP04a 样片完成](docs/PP02-04.md)**　同一 RS-1 R24 和 M1-PC，6 个机位共 21 张 1080p 截图。继续使用 Godot，保留现行 Compatibility。Windows 性能及最终风格待验收，见[路线图](docs/ROADMAP.md#preproduction)。

**2026-12-16 · [PP01 研究完成](docs/PP01.md)**　保留 Godot，进入[前期制作](docs/ROADMAP.md#preproduction)。[七个系统的职责](docs/ARCHITECTURE.md#proposed)供 PP03 调整。v0.2 运行代码未变，v0.3 车辆开发暂缓。

**2026-12-16 · [M1-PC MVP](simulator/README.md) 已验收**　以 `v0.2.0-mvp` 作为首盒基线。单列遥控器、通用火车音效和自动存档已完成[联动验证](simulator/tests/mvp.log)。下一阶段在 `simulator/v0.3-rolling-stock` 开发。穿模细节暂缓。

**2026-12-16 · [FL06 已完成](docs/FL06.md)**　M1-PC R315 可继续用于 RS-1 单机。最大外侧占用 1.768 m，内侧 1.848 m。仅更新 QA 与文档，模型和实际运行未变。

**2026-12-16 · M1-PC 本地体验版**　[首盒操作](simulator/README.md) · [品番与规格](docs/TRACK_REFERENCE.md) · [路线图](docs/ROADMAP.md#first-layout)。已接入免费开箱、收藏、按图拼轨和 RS-1 双向运行。购买留到经济系统。

**2026-12-16 · FL01 已验证**　[世界坐标、比例和速度](simulator/README.md#fl01)保留为回归场景，用户认可运动效果。

**2026-12-16 · RE01–04**　[PR #6](https://github.com/XieYoungZ/railway-modeling/pull/6) 已合入 GD04 基线。工程整理在 chore/re01-04，见[文档索引](docs/README.md)和第 4 节。该基线仍为 GD04。

**2026-12-16 · 主线确定**　Railway Simulator v0.2 First Layout 以一台 RS-1 和两条直道、两端半圆组成的预拼环线起步。[游戏设计](docs/GDD.md) · [Roadmap](docs/ROADMAP.md)。比例测试与首盒拼装均已通过。

**原型 GD04**　[机械展示台](simulator/README.md) 已实现。用户反馈车速变化时只有枕木后移，地面不动。FL01 已用固定机位验算车辆的世界位移，GD04 保留原展示逻辑。Windows 分发告警见第 8 节。

**2026-12-16 · 独立原型**　[Railway Simulator GD01–03](https://github.com/XieYoungZ/railway-modeling/releases/tag/v0.1.0-alpha.1) 两车静态展示已获用户验收，首个技术预览标签 v0.1.0-alpha.1。Viewer、Studio 及冻结母版保持原版本。

2026-12-15 · RS-1 Phase 1 正式母版 P1 已归档，模型 R12 / Viewer v0.9.7（R24） / GG1 P253 Master / Railway Modeling v1.4 / Railway Studio v0.4.0（RS03 与 RS04 已获用户确认）

**Phase 2 候选 · 2026-12-15**　[RS-1 R24](work/CNW1066_R24/README.md) 已完成 01–07，用户反馈没有问题，已接入 v0.9.7，未另行冻结 P2。恢复入口见第 4 节。

## 1. Project Overview ｜ 项目概览

Railway Simulator（Godot）是主游戏，目标是从桌面扩展到房间的数字 N Gauge 微缩铁路沙盘。以固定规格轨件拼装、自由运行和观赏为主。Railway Viewer（Three.js）用于建模期间检查车辆和材质。Railway Studio 保留 Blender 产品摄影功能，暂缓新增开发。

## 2. Current Version ｜ 版本基线

| 项目 | 当前版本 | 识别方式 |
|---|---|---|
| Railway Simulator 开发分支 | Pre-production · PP02b 预览 | simulator/v0.3-rolling-stock，从 fef0ce8 起步。先做建造、画面与架构验证。 |
| Railway Simulator 主线 | v0.2.0-mvp | M1-PC 16 节，1:160 换算、1.435 m 轨距，RS-1 遥控行车、音效与本地单存档。 |
| Railway Simulator 历史原型 | v0.1.0-gd04 | 双向轮对、原型半径 180 m 弯道展示、GG1 双弓、轮对特写，尚无桌面闭环行驶 |
| Railway Simulator 历史预览 | v0.1.0-gd03 | Godot 4.7.2，R24 与 P253 单车切换、54 m 展示直轨、五种机位、柔光与暖阳 |
| Railway Viewer | v0.9.7 | R24、分车型限速、当前车型进入 Studio v0.4.0、三车切换、B-B 四轴跟轨、 沉浸与局部复位、缩略图与操作提示、 五页重排、声音与做旧二级折叠、 D 版混合轨缝、 加减速动作、制动、补气和升降弓声、自定义轨缝与轴组重音、通用铁路运行声、五场景环境回声、B 版 A-200 #2 参考重制、独立车铃及重混，Phase B 合成鸣笛、GG1 动力声及空间音效，内置 P253、摄影棚圆弧与户外连续弯道、 V18 外观页做旧控制、V21＋V22 交互保持、V17 四层做旧与遮罩检查、双向灯光、四种户外场景、三种风格、四时段 |
| GG1 历史回退 | Phase 2.5.2 | 160,334 三角面、671 节点、31 材质、4096 × 2048 UV 五金线、双端 Janney 与 Pilot |
| PRR GG1 #4935 | Phase 2.5.3 Master | 164,342 三角面、681 节点、31 材质，两端风笛及声源。正式母版 |
| Railway Studio | v0.4.0 已验收 | 三车 WebGL、摄影预设双向 JSON、Blender Cycles 试拍、可编辑工程。v0.1 与 RS02 保留 GG1 P252 |
| ALCO RS-1 C&NW 1066 | R12 · Phase 1 技术验收通过 | 48,904 三角面、321 节点、22 材质，已接入 Viewer v0.9.4，用户实机反馈待收集 |
| ALCO RS-1 C&NW 1066 · Phase 2 候选 | R24 · 涂装、标识与材质 | 167,124 三角面、423 节点、22 材质，v0.9.7 内置，R12 保留在 v0.9.6 |
| RX-00 | Phase 0 | 4,768 三角面，2-C+C-2 测试车 |
| 机械系统 | Level 2 ＋单车线路采样 | 双车架按弦角转向，T05 专项仍待验收 |

## 3. Completed Tasks ｜ 已完成

- [x] 2026-12-16 · PP02a 和 PP04a 完成[同机位对比](docs/PP02-04.md)，没有改动游戏默认画面或车辆几何。
- [x] 2026-12-16 · PP01 三款游戏建造与技术研究，补充换轨、平行吸附和读档对照。Viewer 的七个重复文件已[归档并验证恢复](docs/ARCHIVE.md)。

- [x] 2026-12-16 · FL10 单列遥控器、FL08 通用火车音效、FL09 保存与恢复。[首盒操作](simulator/README.md)与[测试记录](simulator/tests/mvp.log)。

- [x] 2026-12-16 · FL06 单机小半径限界。测量轮廓、侧梯、轮对、车钩和底架，修正两端车钩点的对称假设。

- [x] 2026-12-16 · M1-PC 预设拼装、免费开箱、收藏、双标注、独立轨件和 RS-1 过弯。见[测试记录](simulator/tests/m1.log)及[目录](assets/tracks/kato_catalog.csv)。

- [x] 2026-12-16 · FL01 世界坐标、比例和速度。实测轨距、车长、过线时刻、暂停、反向和复位。见[校验日志](simulator/tests/fl01-scale.log)。

- [x] 2026-12-16 · RE01–04 备份和合入 GD04，重整文档、共享车辆清单和 Godot 工程。详见第 4、9 节。

- [x] 2026-12-16 · 整理 [Digital N Gauge 游戏设计](docs/GDD.md)和[开发路线图](docs/ROADMAP.md)，记录初版正圆方案。最新首盒改为两段平行直道和两端半圆。仅文档。
- [x] 2026-12-16 · GD01–03 完成独立 Godot 工程、模型静态材质与基础环境。见[工程说明](simulator/README.md)和[原生测试](simulator/tests/native.log)。

- [x] 2026-12-15 · Viewer v0.9.7 分车型速度上限。保留 R24、P253 与 RX-00，见第 4 节。

- [x] 2026-12-15 · 07 R24 早期运营涂装、车号及材质。保留 R23 及两版同机位样片。

- [x] 2026-12-15 本地 R22 外凸侧窗及 R23 底架与油水箱，第 4 节记录工程验证。

- [x] 2026-12-15 本地 R20 走行部和 R21 侧窗修正通过工程检查，目视验收另列。见第 4 节。

- [x] 旧阶段已验证 Blender → GLB → Three.js 离线链路，GLB 文件选择与拖放、无匹配骨架的静态预览、灰模和线框。
- [x] v0.2.2 的车辆、运动、环境、外观、检查页签及本地设置。摄影棚底色、网格、地面阴影、冷暖亮度、车钩近景可操作。两台内置车分别记忆姿态。具体测试见 QA.txt。

- [x] 2026-12-13 · v0.3.0 完成 V02–V08。离线 Chromium 通过两套测试，GLB 哈希与 v0.2.2 一致。

- [x] 2026-12-13 · v0.4.1 合并交付 V19 和 V09–V12。三套离线回归通过，12 种组合已截图检查。

- [x] 2026-12-13 · v0.5.0 完成 V13–V15，四套离线测试通过。两份机车 GLB 与 v0.4.1 一致。

- [x] 2026-12-13 · v0.5.1 对 V13–V15 做景观距离精修。湖岸、雪峰、岩台及沿线植被后移，加入远景剪影。通过离线场景和运动回归。

- [x] 2026-12-13 · v0.6.0 完成 V16。检查页支持四个遮罩和参考合成，按车保存参数。离线五套测试通过。GG1 摄影棚侧视截取区域与 v0.5.1 默认画面逐像素相同。

- [x] 2026-12-13 · v0.6.1 完成 V17。GG1 四种单层材质与独立参数渲染一致。默认摄影棚侧视测试区域与 v0.6.0 逐像素相同。已验证遮罩切换、合成、复位、RX-00 参数隔离及移动布局。

- [x] 2026-12-13 · v0.6.2 完成 V21、V22。见 verify_interactions.py 和 QA.txt。模型沿用 Phase 1.1。

- [x] 2026-12-13 · v0.6.3 完成 V18，并移除金色保护和文字、徽标豁免。GG1 的 26 个独立网格改按车漆处理。近景对比见 previews/。

- [x] 2026-12-13 · v0.6.4 · V18a 做旧预览并入外观，四个分项滑块常驻，总强度为零时调分项自动单层预览。

- [x] 2026-12-13 · V23 摄影棚改为统一圆弧，GG1 和 RX-00 各 41 档无局部反弯。GG1 轮对横向中心偏差最大 6.09 mm，模型轮缘余量最小 17.49 mm。
- [x] 2026-12-13 · V20 户外直线和曲线行驶，四景、正反向、暂停、循环接缝及设置恢复通过。GG1 户外抽样中心偏差最大 4.29 mm。v0.7.0 内置 P24，保留车钩和弓架近景。

- [x] 2026-12-14 · Railway Modeling v1.1 已完成 S01–S09，覆盖组件复用、局部法线、运动行程及同机位对照。尚未抽取独立 Blender 零件库。

- [x] 2026-12-14 · Viewer v0.8.0 Phase A 交付 V25–V29。两车 GLB 沿用 v0.7.0。离线 Chromium 138 软件渲染及音频分析通过，结果见 QA.txt、verify_audio.py 及 checks/Audio*.png。Windows Edge 实机与主观听感待反馈。

- [x] 2026-12-14 · Viewer v0.8.1 Phase B，G14a–c、V30–32 完成。P253 双端 A-200 风格风笛，实体定位、单音合成、变压器、风机、双架牵引电机及齿轮声。两弓各 101 档、原节点与贴图、11 个车架姿态、断网音频和显示回归通过。实机听感待反馈。

- [x] 2026-12-14 · v0.8.1a 完成 V30a、V31a 和 V38a。固定音高，去除周期颤音与滑音，降低风机、电气和牵引声，鸣笛远处衰减较慢。默认混音、关闭空间声的 16 秒试听中，待机降低 17.3 dB，鸣笛比牵引段高 14.9 dB。合成音色待用户试听。右上角独立响铃按钮或 B，音量单独保存，响铃状态不保存。

- [x] 2026-12-14 · v0.8.1b V30b。仅 GG1 风笛换为 src/tyfon.js 程序声源，依据用户 S0559 工程的默认音色设置及官方试听重制。工程元数据可读，未提取原始音轨。6 秒 GG1_Horn_AB.wav 前旧后新，已匹配持续段电平，试听待用户确认。P253 模型与车铃、动力声逻辑未变。

- [x] 2026-12-14 · v0.8.2 V30c、V44a。沿用试听 B 的 155.5 Hz 合成循环、均衡与起鸣力度，山区使用 C 的反射时间与相近的扩散尾音。五场景断网渲染通过，关闭空间音效和摄影棚无环境尾音。用户认可 C 试听回声，整合版听感待反馈。

- [x] 2026-12-14 · v0.8.3。GG1 与 RX-00 接入通用运行声。V33 轮轨、V34 有缝轨与无缝轨、V36 弯道、V37 风噪。离线 Chromium 回归、双向轴位调度和试听渲染通过。v0.8.2 鸣笛用户已接受，未来可再调饱满度，当前未改。运行声实机听感待反馈。
- [x] Railway Modeling v1.2 已同步并验证 references/audio.md。新车从最新源码复用声库，勿重复下载或套用 GG1 轴位。

- [x] 2026-12-14 · v0.8.3a V34。用户希望更响且稀疏。36 m 预设单次增益约 +6 dB，72 km/h 时同一车轴每 1.8 秒一次。保留原 12 m 和无缝。两车双向、模式切换与离线渲染通过。实听待反馈。references/audio.md 已同步。

- [x] 2026-12-14 · v0.8.3b V34。自定义间距 5–200 m，0.5 m 步长，保留上次值。按用户反馈保留轴位时序，十轴突出中间两对，撞击由 140 ms 缩至 64 ms，提升中高频。风格待实听。已验证设置、换向和移动端输入。已同步 references/audio.md。上一版源码包漏掉 src/template.html，现已补齐，重建以本版为准。

- [x] 2026-12-14 · v0.8.4 V35、V38b。调速时有牵引、收力、摩擦及停车排气，另有压缩机和受电弓动作音。程序合成。render_actions.py 离线验证事件计数、静音和滑块连续输入，用户听感待确认。references/audio.md 已同步。

- [x] 2026-12-14 · v0.8.5 V34。用户选定 D，GG1 声音阶段收尾。八段 PCM 与 Lab D 逐字节一致，滚动、风噪、弯道 PCM 未变。离线 Chromium 131 双车、轨缝渲染、声源换端、动力和动作声、再导入通过。详见 QA.txt 和 qa085/。用户确认的是 Lab 音色，未记录整合版真机反馈。

### GG1 #4935 · Phase 2 完成，P253 Master

- ☑ G14 · 2026-12-14 P253 升为正式母版，P252 保留。Blender 4.3.2 重导逐字节一致，双端各 101 档间隙、风笛及声源、Viewer 内嵌一致性通过。

- ☑ G01、G02a/b、G03–G04、G07–G09、G10-W　完成实车考据、焊接车壳、走行部、车顶附件、五道金线和内嵌门窗。两端共 680 根竖向格栅，中央横百叶，侧置 I 形雨刮。深色玻璃，未建内饰。
- ☑ G05a–G05h、G06／G06a　双端 Janney、Pilot、管线、可动钩舌与双弓。保留静态弹簧及雨刷。
- ☑ G13　2026-12-14 展示级验收通过，含 §8 例外。重导 GLB 与交付件逐字节一致，复核 52 个凹槽探测点、双弓 101 档、车端 28 个对接姿态和离线 Viewer。历史与测试见 §7 母版包。

### Railway Studio · 独立摄影

- ☑ RS01　2026-12-14 交付 v0.1。可编辑 Blender 工程，含弧形背景、独立轨道、三点布光与长条柔光箱等六灯、清漆及金属材质。74 mm、f/5.6、最高 128 采样，完成 1920 × 1080 前侧四分之三视角 PNG 和 JPEG。已重开工程并用 JSON 重建小样，母版校验未变。

- [x] UI01＋UI02 · 2026-12-14 · v0.9.0。五页 22 组，状态摘要、多组展开、按页全部展开或收起、独立持久化和全局重置。Chromium 离线 GG1、批量切换、键盘、刷新和重置通过，用户实机待验。

- [x] UI03 · 2026-12-14 · v0.9.1。25 个一级组、5 个二级组。各页滚动位置在本次会话保留。车辆信息由配置生成。光照时段与场景灯光归环境，车钩操作留运动，弓架、车钩和风笛特写归检查。检查页新增性能信息。做旧预览可从总强度下方退出。折叠键改为显式 data-fold。离线 Chromium 通过 GG1、RX-00、静态 GLB、遮罩跨场景、二级分组记忆、重置和窄屏测试，尚未做 UI09 全量回归或用户实机验收。

- [x] 2026-12-14 · v0.9.3。UI04–06 已完成。新增 SVG 图标、线路示意、专业设置悬停及键盘焦点提示、15 张 WebP 实景缩略图。缩略图由 v0.9.1 的 GG1、RX-00 实际渲染，固定示例不随外部模型变化。 UI07–09 已完成本轮交互回归。按 I 或右上角沉浸按钮隐藏界面，Esc、I 或移到右侧后点恢复。触屏轻点再点恢复。分组复位只影响对应设置，历史参数、模型和音色保持原协议。

## 4. Current Work in Progress ｜ 当前状态

> RS-1 R17–R23 的早期工作目录没有随当前仓库迁入，历史记录只保留原路径。请从 [R24 交接](work/CNW1066_R24/QA/Handoff.md) 打开已收录的候选版。

### PP02b · 测试预览 Checkpoint · 2026-12-16

- 以 9651d4d 为开发起点，分支 simulator/v0.3-rolling-stock，预览标签 simulator/v0.2.1-pp02b.1 指向 9826c50。用户授权以 XieYoungZ 推送开发分支并公开预览，main 保持首盒 fef0ce8。[下载和运行](docs/PP02b.md)。
- GitHub 允许写入分支、标签与 Release 正文，上传附件的 uploads.github.com 持续返回 HTTP 401。采用独立分支 downloads/pp02b.1（db71dde）和正文首行直链，避免合并二进制文件。公开下载两份 ZIP 均通过 SHA-256 和解压校验。以发布正文和开发分支说明为准，标签上的预留附件链接未启用。
- 四轮测试分别覆盖跟车、弯道与贴轨。报告仅在本机生成。景深为同一摄影方案的开关。木桌之外，后续将尝试平原和沙漠两种桌面环境。
- 核验 Godot 4.7.2 官方完整模板 SHA-512 及 SHA-256，原样使用 Windows x64 发布模板。临时工程导入、导出包回读、Linux 发布模板加载同一 PCK、软件渲染自检和进程重启通过。10 组 Godot 测试和 11 项 Python 测试通过。
- 旧版 GD03 告警未结。新版本未签名，未通过 Windows Defender 或 Windows GPU 实机验收。下一步依据真实 TXT 或 JSON 分析帧时间和资源，见[前期制作](docs/ROADMAP.md#preproduction)。

### PP02a / PP04a · Checkpoint · 2026-12-16

- 在 simulator/v0.3-rolling-stock 上以 9651d4d 为本轮恢复点。v0.2.0-mvp（fef0ce8）、主场景、存档、导出配置、模型母版均未修改。没有发布新安装包。
- [Godot 采集脚本](simulator/tests/photo_study.gd)从首盒场景建起完整环线。A 为现行场景，B 只切 Forward+，C 叠加摄影灯光、材质和分机位景深，D 仅关闭 C 的景深。[离线对比页生成器](tools/photo_gallery.py)核对同机位记录并内嵌 PNG。大图与对比页存放在工作区仓库外。
- 由 Godot 4.7.2 在 Linux 虚拟显示器运行。OpenGL 和 Vulkan 均使用 llvmpipe。六个机位共 21 张 1920 × 1080 原图，镜头与车位记录一致。计时字段在两种后端完成小样本自检。原八组 Godot 回归、11 项 Python 测试及车辆校验通过。对比页的六机位切换、景深开关对照、原图、全屏、触摸与离线检查通过。
- [对照结论与复现](docs/PP02-04.md)保留观赏与施工两套镜头策略。尚未实测 Windows GPU、运行中的景深及大布局，未得到用户对风格的最终确认。当前任务状态以[前期制作](docs/ROADMAP.md#preproduction)为准。

### PP01 · Checkpoint · 2026-12-16

- **版本。** [PR #7](https://github.com/XieYoungZ/railway-modeling/pull/7) 已合并，main 和标签 v0.2.0-mvp 的基线为 fef0ce8。开发分支 simulator/v0.3-rolling-stock 继续使用 Godot 4.7.2。PP01 无游戏运行时代码变更，无新安装包。撤回本轮改动可从该标签恢复。
- **设计。** [研究报告](docs/PP01.md)区分开发者原始资料与本项目建议。借鉴 Rolling Line 的整组端口选择和远端交互、VRMNX 的分类型吸附与设备查询、Tiny Glade 的局部更新和手调覆盖。已核实 NX 免费 Starter Kit 页面与示例 ZIP，未安装三款商业游戏。
- **试验。** 11 项 Python 用例、干净导入和启动、原七套 Godot 回归及[新探针](simulator/tests/layout_probe.gd)通过。等长换轨后两方向过缝均由 64 变为 68，原配方读档器不能独立恢复调整后的布局。V5、M1、V6 两对相邻线路各 1,600 处对照，按对应轨段取样时中心距误差小于 0.000015 m。尚未进行 Windows 同机渲染测试。
- **整理。** 5015251 清理 5 个历史试听和 G14 的两份重复文件。7 项均与旧标签及现存 ZIP 相符。Viewer v0.9.4 副本重建逐字节一致，67 项校验、三车嵌入和 69,156 次采样通过。Viewer 其他版本清单、Studio 和冻结模型清单保留。Git 登录、提交和标签署名按[仓库开发说明](CONTRIBUTING.md)分别核对。

### First Layout · v0.2.0-mvp · Checkpoint · 2026-12-16

- **验收范围。** 用户已试玩首盒并同意合入主线。首次集成包含 RE02–04 的工程整理、FL01 测量场景、M1-PC 首盒及 FL06 检查。保留 Viewer v0.9.7、Studio v0.4.0 和车辆母版。早期 Studio 文件取回方式见[归档记录](docs/ARCHIVE.md)。
- **恢复点。** 首盒来源分支为 `simulator/m1-starter`，里程碑标签为 `v0.2.0-mvp`。v0.3 开发分支 `simulator/v0.3-rolling-stock` 从该标签对应的合并提交起步。上个主线版本为 GD04（6a43ac4），工程整理基线为 9c45628。以下旧记录中的本地状态仅描述当时进度。
- **分发范围。** 本次保存源代码、资源、测试和文档。未上传构建包或新建 GitHub Release。Windows 分发仍受 GD03 告警复核限制。仓库当前为公开可见。

### M1-PC MVP · Checkpoint · 2026-12-16

- **范围。** simulator/m1-starter 本地工作区，基于 9c45628 与先前的 FL01、M1-PC 和 FL06 进度。保留旧版 RailwaySimulator_M1_Godot.zip 供对照。未改冻结模型、Viewer 或 Studio，未提交或推送。
- **遥控器。** RS-1 1066 旋钮范围 0–96.5 km/h，转动即调速。空格停车保留设定，停稳后 F 换向。当前为单机即时响应。机位和显示单位独立于油门。
- **声音。** 通用合成柴油机和鸣笛，轮轨与接缝取自项目既有素材，见[许可记录](simulator/scripts/audio/SOURCES.txt)。按每根车轴通过每个轨段起点的时刻敲击，听音点随视角和缩放移动。
- **存档。** user://starter.cfg v1 保存单套轨件与连接、拼装进度、车辆状态、相机、显示单位和静音。行车时每 3 个模拟秒保存，支持手动保存。旧收藏恢复为整圈停车。较新的存档版本受覆盖保护。
- **验证。** 11 项 Python 测试、模型校验、Godot 4.7.2 干净导入与七套测试通过。Linux 编辑器分别加载 Web 与 Windows 资源包复验，工程 ZIP 解压后独立导入、启动和七套测试也通过。断网 Chromium 通过本地响应载入单文件，核对旋钮、跟车、声音、静音、存档、刷新续跑及停车换向。未测试 Windows 实机和直接 file:// 载入。
- **交付。** 云端 /workspace 保留 RailwaySimulator_MVP.html、RailwaySimulator_MVP_Godot.zip、Railway_MVP_Audio.wav 和 Railway_MVP.sha256。音频为独立的音效场景试听。未生成 Windows EXE，旧 GD03 告警原因未明。

### FL06 · Checkpoint · 2026-12-16

- **范围。** simulator/m1-starter 工作区，M1-PC 配 R24。模型、玩法和上次的 Web 构建保持不变。未提交或推送。首盒实体外摆见[测量说明](docs/FL06.md)，精确数据见[测试日志](simulator/tests/fl06.log)。
- **修正。** 旧测试把钩间距平分。现直接读 Coupling_Point_A/B，分别最大外移 0.44045 和 0.46556 m。外侧 B 端梯板、内侧驾驶室窗框控制全车限界。偏航 ±5.4° 内，纵梁与气缸件保守下界约 5 mm。限于当前水平线路、固定车钩与刚性车身。
- **证据。** 17,116 份姿态采样，404 个网格实例，重复测量数值一致。11 个 Python 用例与四套 Godot 原生回归通过。另测试模拟碰撞和移轨，检查均报错。俯视图由 Godot Compatibility 软件渲染，离线图表在 Chromium 检查。云端 /workspace 下保留 Railway_FL06.html、Railway_FL06.png 和 Railway_FL06_QA.zip。

### M1-PC · Checkpoint · 2026-12-16

- **本地工作区。** simulator/m1-starter 从 9c45628 切出，包含前轮尚未提交的 FL01。未修改冻结模型、Viewer 或 Studio。基线 GD04 见 chore/re01-04。云端文件与 GitHub 主线有别。
- **目录。** KATO 日本 31 个商品页共 354 个独立品番，另补 V5-PC、V6-PC。149 项有数值。33 种固定单线几何与三套配方单列，当前开放 M1-PC 六种。道岔、渡线、转盘仅定义[操作参照](docs/TRACK_REFERENCE.md#controls)。
- **游戏。** 首盒按约定免费，收藏单份。铺满后逐节检查接缝，世界以原型米运算。N 规格只切换读数。F1 仍可到机械展示台。控制目标未来按编组区分。
- **证据。** 八项 Python 校验通过。原生、Windows PCK 和 Web PCK 均通过四套 Godot 测试。正反向共 6,400 个采样，最大轴心横差约 0.037 mm（原型）。当时按对称估算车钩中心横移约 0.453 m，FL06 已按实测节点更正。另测正反向各三圈，单方向累计 1,604.7376 m，起点位置无可测漂移。断网 Chromium 用本地响应载入单文件，实测逐节和快速铺设、发车、跟车、暂停、切换单位及刷新后保留收藏。ZIP 解压后独立导入、启动与四套回归通过。未验证 Windows 实机或直接 file:// 载入。
- **交付。** 云端 /workspace 下的 RailwaySimulator_M1.html、RailwaySimulator_M1_Godot.zip、Railway_KATO_Catalog.html。未打包 Windows EXE。GD03 的 Defender 告警仍待复核。

### FL01 · Checkpoint · 2026-12-16

- **基线。** 本地 simulator/fl01-world-scale 从 chore/re01-04 的 9c45628 开始，main 仍为 6a43ac4。保留未提交修改。回退参考为 RE04，冻结母版、Viewer 与 Studio 未改。
- **运行。** 此阶段默认启动 GD04，选择 RS-1 点「比例测试」或按 F1。独立体验包直接进入测量场景。点击「开始」，F 换向，0 复位，点击速度数字换档。「机械展示」返回 GD04。两场景切换时复位。
- **约定。** [工程结构](docs/ARCHITECTURE.md)记录原型米、布局毫米、世界米和有符号里程。以轨顶为 Y=0，起点在 +Z，+X 朝 A 端。N Gauge 轨距独立取 9 mm。模型父节点统一缩放，固定相机、轨道与网格。
- **验证。** RS-1 R24 两车钩点实测间距 104.7353 mm。R315 mm、36 km/h 对应 62.5 mm/s。30、60、120 Hz 正反向各三圈，首圈约 31.667254 秒。各次过线与理论模拟时间最大偏差 0.0000011 秒。原生渲染已采样五个位置，干净工程、Windows 与 Web 预设资源包、解压工程均通过 GD01–04 和 FL01。五项资产测试通过。Windows 未实机测试，未生成 EXE。
- **体验包。** 云端 /workspace 下的 RailwaySimulator_FL01.html 和 RailwaySimulator_FL01_Godot.zip 直接进入测量场景。HTML 内嵌的 WASM 和 PCK 均已逐字节比对。云端 Chromium 禁止 file:// 直开，已通过断网的 localhost 模拟响应测试同一份 HTML，启停、倒车、复位和返回展示台通过。桌面直接打开仍待实机确认。
- **范围。** 解析测量圆只验证比例与位移。FL03–06 仍要验证轨件、接缝、小半径外摆及沿拼接线路运动。R315 和 1,200 × 750 mm 底板均为候选尺寸。

### RE01–04 · Checkpoint · 2026-12-16

- **恢复点。** 原 main 为 0ef9953。整理前提交 1faac96 经 PR #6 合入 6a43ac4，核对两者目录树一致。基线分支 chore/godot-gd04 的完整历史另存为云端 /workspace/backups/re01/gd04.bundle，旁有 SHA256SUMS。已从备份克隆并执行 git fsck、原模型校验与 Godot 回归。该文件只涵盖基线分支可达历史，不含其他下载分支。
- **工作分支。** chore/re01-04 从 6a43ac4 继续。文档统一在 docs/，共享定义在 assets/，保留 models/ 与 work/ 原路径。RS-1 仍取自 R24 工作目录，哈希固定。按 [资产规范](docs/ASSET_STANDARDS.md) 准备资源，再按 [Simulator 说明](simulator/README.md) 导入工程。
- **历史清理。** Studio v0.2 与 v0.2.1 单文件移出当前目录，共 34,548,561 字节，已从基线独立恢复并按原清单复验。详见[归档](docs/ARCHIVE.md)。保留现用构建、Viewer 测试依赖、冻结母版与 rollback。未改写历史。
- **验证。** 五项 Python 资产测试通过。干净导入、主场景启动、GD01–03 静态检查与 GD04 运动检查通过。Web、Windows x64 预设导出的 PCK 均在 Linux Godot 4.7.2 回读并通过两组检查。GG1 最大轴心偏差约 6.03 mm，双弓 404 次采样。未复测 Windows 实机，未发布程序，告警仍见第 8 节。

### Railway Simulator v0.2 · First Layout 规划

用户认可 FL01 真实运动。首盒按用户提供的 KATO、TOMIX 入门套装图修订为两条平行直道与两端半圆，带一体道床和可见轨件接缝。正圆只留作测试。轨道规格、车长、场景坐标和里程使用现实铁路的 m、km，速度显示 km/h。N 比例负责统一微缩表现。同时保留 KATO 型号和 N 规格读数。FL01 现有运行界面仍使用模型读数。

当前操作以 [M1-PC 首盒](docs/GDD.md#starter-oval)为准。GD06 编组和 GD07 牵引排在 v0.3。

### Railway Simulator GD04 · Checkpoint · 2026-12-16

- [GD03 私有预发布](https://github.com/XieYoungZ/railway-modeling/releases/tag/v0.1.0-alpha.1) 的 annotated tag 指向 e810ab0，main 保持 0ef9953。附件上传域名返回 HTTP 401，发布正文链接独立下载分支 downloads/v0.1.0-alpha.1（8fe9a42）。已重新克隆并验证清单及安装包。不要把下载分支合并入主线。Git 普通文件上限 100 MiB，需在大型版本前解决附件上传权限。
- 本地开发分支 chore/godot-gd04 基于 e810ab0。[试用包](https://github.com/XieYoungZ/railway-modeling/blob/a08125ab1ca987b68fd85e2cd44fcb7eb7b956b8/RailwaySimulator_GD04_Win64.zip?raw=true) 单独放在 downloads/gd04-preview。未发布 GD04 Release。EXE SHA-256 为 b447db724cfbc8ba794ae0f958ab6cf4bbf7741a0c6f9dc3e1dbfa8b2b473cc3。
- 使用恒定曲率与跟车机位，轮相按有符号里程计算。切换曲率和速度即时生效。两车直线、左右 R180、反向、暂停、复位、限速、独立双弓闭合和原有 GD03 检查均通过。见 [原生](simulator/tests/gd04-native.log) 及 [Windows 内嵌包回读](simulator/tests/gd04-windows-pack.log)。GG1 最大轴心偏差约 6.03 mm。未模拟动态轮轨接触。用户已反馈展示台缺少真实位移，计入 v0.2 首圈验收。

### Railway Simulator v0.1.0-gd03 · Checkpoint · 2026-12-16

**GD05a · 2026-12-16**　沿用 GD03 静态场景，新增 Windows x64 单文件 Release 导出预设。RailwaySimulator_GD03.exe SHA-256 为 3d2087dab9c82f6b8080a9bd1201728b45277d21753c26c74aa268e016a301dd。Linux Godot 从 EXE 的内嵌 PCK 直接加载两车并[通过检查](simulator/tests/windows-pack.log)。未签名。用户已反馈下载验收通过，云端未在 Windows 实机上复测。

基线 main 0ef9953，工作分支 chore/godot-gd01-03。当前范围为独立 Godot 原型，按用户授权将已验收的 GD03 发布到私有 GitHub Releases，使用独立标签，保留原 main。单独移除 simulator 即可停用原型，原 Viewer、Studio、模型和回退版本未改。完整工程 ZIP 含两车 GLB，仓库检出后用 simulator/prepare.py 从本仓库按哈希复制。

- Godot 4.7.2 Compatibility 通过 Linux Mesa llvmpipe 实际渲染。原生十张截图覆盖两车全景、侧面、端面、俯视及 A 端车钩。工程 ZIP 解压到空目录重新导入，tests/inspect.gd 通过。
- R24 使用 167,124 三角面、22 材质，P253 使用 164,342 三角面、31 材质。检查两车 4096 × 2048 图集、共 14 根轴心高度、1,435 mm 轨距及车钩位置，未验证动态轮轨关系。RS-1 白色玻璃在运行时近似为烟蓝色，未改 GLB。
- Web 单线程离线 HTML 使用 offline.py 打包。Chromium 断网测试在内存提供页面，390 × 810 下触控切换 RS-1 → GG1 成功，无额外请求或页面异常。云浏览器禁止 file:// 直开，未实测本地双击。未开放云服务。
- GD03 静态展示已获用户验收，后续机械联动见 GD04 记录。

### Railway Viewer v0.9.7 · Checkpoint · 2026-12-15

基线 main a238e82（PR #4，R24 已合入），分支 viewer/per-vehicle-speed-097。用户对 R24 反馈没有问题，要求按车型限制速度并合并更新。保留原 R12 P1 与 GG1 P253 Master。当前 Viewer 直接内置 R24 及其 Studio v0.4.0。

- [x] [联动 HTML](viewer/out/RailwayViewer_v0.9.7.html) · [实现与依据](viewer/v097/README.md) · [验证](viewer/v097/QA.txt) · [回退 v0.9.6](viewer/out/RailwayViewer_v0.9.6.html)。
- [x] 前后方向、启停、切车、旧设置、同车型 GLB 均使用配置上限。RS-1 采用 TP-600 p.201 的 75∶16、60 mph，GG1 采用 24∶77 客运 100 mph。转为 km/h 后向下保留一位小数，分别为 96.5 和 160.9。RX-00 是测试车，保留 160。
- 更新 START_HERE 入口和恢复指引。未改变实际加减速方式、车模、音频或摄影逻辑。v0.9.7 通过独立构建目录复用既有源文件。早期检查点的默认版本和待确认状态仅适用于当时。

### C&NW 1066 · R24 Checkpoint · 2026-12-15

基线 92a4fc8，工作分支 model/cnw1066-phase2-r24。R12 P1、GG1 P253 Master、Viewer v0.9.6 和 Studio v0.4.0 正式工程保持冻结，Skill v1.4。实际合并记录以 GitHub PR 和 main 为准。

- [工程和复现](work/CNW1066_R24/README.md) · [完整交接](work/CNW1066_R24/QA/Handoff.md) · [原生](work/CNW1066_R24/Model/CNW1066_R24.blend) · [GLB](work/CNW1066_R24/Model/CNW1066_R24.glb) · [R23 回退](work/CNW1066_R24/Model/CNW1066_R23.blend)。
- [x] 07 · 参照 1959 年 #1081，以 CNW / 1066 替换窗下徽标和机罩大号数字。增加 F 方向标、端面号牌及宽 V 纹，分离漆面、金属和橡胶的 PBR 响应。保留 cab_dx=0 及 01–06 结构，Studio 副本已修正旧材质映射。
- R24 与 R23 的 423 节点、父级、变换、167,124 个三角面坐标和原五组 UV 一致，22 材质。原生与 GLB 各 930,848 对偏航采样，62 件底架的连续 ±9° 转向保守间隙下界约 11.1 mm。Viewer 69,156 个跟轨采样，Studio 四个预设校准通过。
- 合并对象为可编辑候选。未冻结 P2。旧 Checkpoint 下的早期 work 路径及未提交状态仅描述当时本地环境。Git 归档集中在 work/CNW1066_R24，含 R23 与 R24、R15–R24 构建脚本和精选 QA。HTML 另交付，可从仓库复建。

### C&NW 1066 · R22、R23 Checkpoint · 2026-12-15

本地 model/cnw1066-phase2-01-03，远端 main 92a4fc8。R23 工程、历史依据及 QA 说明（`work/CNW1066_R23/README.md`） · 交接（`work/CNW1066_R23/QA/Handoff.md`） · R21 / R23 对照（`work/CNW1066_R23/CNW1066_R21_R23.html`） · Viewer（`work/CNW1066_R23/RailwayViewer_v0.9.6_CNW1066_R23.html`） · Studio（`work/CNW1066_R23/RailwayStudio_v0.4.0_CNW1066_R23.html`）。未提交，重新克隆不含本地候选。回退底架用同目录 R22，整批回退用 work/CNW1066_R21。

- [x] 05b · R22。用户指出 R21 遗漏外凸结构。复看 #210、#1080、#229 的两端斜视后保留双扇宽高，向外移 173 mm。每侧前后各一扇 116 × 634 mm 圆角窄窗，增加上盖、底托和密封。车顶宽 3048 mm，附件外缘总宽 3408 mm。仅凸窗局部超出通用外廓。未取得 #1066 专属窗图，尺寸及两侧对称性待确认。
- [x] 06 · R23。ALCO TP-600 Fig. 3-2 的 20、24、25 及 Fig. 6-2 的 5–12 纠正旧箱组布局。圆端燃油箱靠短罩，方形蓄电池箱靠长罩，供暖水箱布置在驾驶室下部。重建 38 个固定网格，新增 24 个底架网格，补横梁、吊带、托脚、锁扣、表盘、加注、线束与排放。上箱两根管均置于 +Y 左侧。R21 原 397 节点变换、名称、层级、Atlas 保留，cab_dx=0。
- QA/compare.log 显示接触图未连通组从 48 降至 6，原油水箱与底架分离项已解决。QA/R23_verify.json 原生与 GLB 各 930,848 对偏航采样。QA/clearance.log 对 62 个底架部件验证 ±9° 连续刚性转向包络，最小保守下界约 11.1 mm。网格严格审计、侧梯、连挂、四轮组滚动通过。
- QA/sweep.txt 记录 Viewer 69,156 个跟轨采样，QA/bridge.log 记录四个预设。交付页使用最终 GLB，检查结果见 QA/viewer_final.log、smoke.log、offline.log。R23 候选只修改联动包副本。目视验收和用户设备性能待反馈。

### C&NW 1066 · R20、R21 Checkpoint · 2026-12-15

本地 model/cnw1066-phase2-01-03，main 92a4fc8。由 R19 完整 Model 副本生成 R21 工程（`work/CNW1066_R21/README.md`） · 交接（`work/CNW1066_R21/QA/Handoff.md`） · 五机位对照（`work/CNW1066_R21/CNW1066_R19_R21.html`） · Viewer（`work/CNW1066_R21/RailwayViewer_v0.9.6_CNW1066_R21.html`） · Studio（`work/CNW1066_R21/RailwayStudio_v0.4.0_CNW1066_R21.html`）。未暂存、未提交、未推送，单独克隆 main 不含候选。R19、P1、P253 清单通过。

- [x] 05 · R20，两架新增 22 个网格，共 22,368 三角面。斜面轴箱盖、制动缸、杆叉和短管、弹簧座与吊耳随 FrameA/B 偏航。保留 R19 原网格和接口。初版弹簧座相切，座圈外半径调整到 89 mm 后严格审计通过。
- [x] 05a · R21，参考 1068、1080、1081，229 辅证。双扇侧窗外框 1538 × 970 → 1210 × 775 mm，窗顶 3611 mm 不动，窗台升高 195 mm。配套玻璃、胶条、压条、导轨、锁和拉手重排，窗框截面保留。端窗与上窗、车身与车身图集不变。回退侧窗用本目录 Model/CNW1066_R20.blend，全批回退用 work/CNW1066_R19。
- [x] R21 共 152,404 三角面、397 节点、22 材质，cab_dx=0。R19 原 375 个节点的父级与变换一致。见 QA/compare.log、R21_audit.log、R21_verify.json。原生及 GLB 各 770,336 对偏航采样，四轴滚动、R18 侧梯、R19 四种静态连挂均通过。Viewer 69,156 跟轨样点、三车切换、做旧分区、Studio 四个预设与往返通过。云端端口 3000 的三条路由返回与离线 HTML 相同的字节。
- 待用户目视验收，保留 #1066 原车外观不确定性。制动机构与悬挂是静态细节。未做压力、行程、载荷变形仿真。建议本批结束后带 Handoff 切换 Thread。

### C&NW 1066 · R19 车端 Checkpoint · 2026-12-15

本地 model/cnw1066-phase2-01-03，远端 main 92a4fc8。R19 完整工程说明（`work/CNW1066_R19/README.md`） · 交接（`work/CNW1066_R19/QA/Handoff.md`） · 五机位对照（`work/CNW1066_R19/CNW1066_R18_R19.html`） · Viewer（`work/CNW1066_R19/RailwayViewer_v0.9.6_CNW1066_R19.html`） · Studio（`work/CNW1066_R19/RailwayStudio_v0.4.0_CNW1066_R19.html`）。未提交或推送，单独克隆 main 不含 R19。回退 work/CNW1066_R18。P1、R18 清单通过。

- 04 车端精修。双端 Pilot 加强板、支架、销轴、解钩杆、制动风管、折角塞门和 Gladhand。参照 1080、1081 和 229，具体尺寸与两端配置按照片推定。每端 11 个新增节点，增量合计 19,032 三角面。保留 R18 全部 353 个节点、层级、变换、网格坐标、图集与侧梯。cab_dx=0。
- 首轮 Gladhand 内弯法线异常已重建。原生与 GLB 通过严格几何检查及回读，四种静态对接每种 1,681 对 Pilot 与车钩网格无表面相交。各 724 条侧梯射线、±9° 偏航、69,156 个线路采样、Viewer 浏览器回归、Studio 往返和 Blender 校准通过。机构与风管均为静态外观，未做动态锁闭、连接和软管形变。用户实机待验。

### C&NW 1066 · R18 四角侧梯 Checkpoint · 2026-12-15

继续本地 model/cnw1066-phase2-01-03，main 92a4fc8。由 R17 完整 Model 副本生成 R18 工程（`work/CNW1066_R18/README.md`），未暂存、未提交、未推送。GitHub main 不含 R17 或 R18。回退到 work/CNW1066_Phase2 的 R17，冻结母版仍为 P1 R12。两份原校验清单均通过。

- 用户指出此前车端踏步朝向。R11 为保持走道整板将楼梯纵向外置，R17 延续旧布局。依据 TP-107A p.8 与 1081 侧前方照片，改为两端左右侧入。每角 4 级，中心沿 |Y| 每级外移 0.130 m，级差 0.273 m，明确为推定尺寸。梯箱避开 Pilot 横梁，重建局部走道开口、底架角部、踏板及两侧扶手。机罩抓梯、Pilot、车钩、轴位、cab_dx=0、R17 的 348 个节点名称、父级和变换均保留。
- Blender 4.3.2 与 GLB 分别完成 724 条入口射线、213 个轮廓样点、四轮滚转与 ±9° 偏航、每端 946 对钩周边检查。严格法线、闭合、69,156 个跟轨样点、四个 Studio 预设往返通过。接触图未新增脱离组。未验证人体通行、实车精确级距和连续动态接触。
- 五机位对照（`work/CNW1066_R18/CNW1066_R17_R18.html`） · Viewer v0.9.6 候选（`work/CNW1066_R18/RailwayViewer_v0.9.6_CNW1066_R18.html`） · Studio v0.4.0 候选（`work/CNW1066_R18/RailwayStudio_v0.4.0_CNW1066_R18.html`）。候选打包脚本将 TreadSeats 按底架处理，避开 tread 前缀保护。serve.py 提供根路径、/compare/、/studio/。R18 预设按模型 revision 独立校验，缩略图沿用正式版。

### C&NW 1066 · Phase 2 01–03 Checkpoint · 2026-12-15

本地分支 model/cnw1066-phase2-01-03，基线 main 92a4fc8。候选文件在 work/CNW1066_Phase2（`work/CNW1066_Phase2/README.md`），未暂存、未提交、未推送。正式版仍为 P1 R12、GG1 P253、Viewer v0.9.6 与 Studio v0.4.0。恢复时务必确认本地工作目录或工程 ZIP，单独从 main 克隆不会取得 R17。

- R15 长罩检修门、百叶、散热器与顶网，84,108 三角面。R16 窗框、玻璃、上窗、雨刷及车顶檐沟，87,172 三角面。R17 扶手、抓梯、固定座及格栅踏板，108,124 三角面。回退可用同目录 Model 的 R15、R16 或冻结 P1。母版清单复核通过。
- 参照 1974 年 1068 及 1959 年 1081 的实车照片。百叶排布、雨刷、上窗、踏面与固定件仍属推定。短罩百叶保留 R12，玻璃不透明，无内饰。没有 #79589 同期交付照。
- 三批原生重开和 GLB 回读通过。原有 321 节点名称、变换、父级及图集一致。cab_dx=0，213 个外形采样、四轴滚转、±9° 离散偏航、车钩接触、严格法线与闭合通过。已修复拉手超宽、上窗轨安装间隙。接触图与 R12 相比无新增脱离组，底架与双箱旧组的连接性未进一步考证。
- Viewer 候选（`work/CNW1066_Phase2/RailwayViewer_v0.9.6_CNW1066_R17.html`） 与 Studio 候选（`work/CNW1066_Phase2/RailwayStudio_v0.4.0_CNW1066_R17.html`） 内置 R17。同机位对照（`work/CNW1066_Phase2/CNW1066_R12_R17.html`） 和 QA 范围（`work/CNW1066_Phase2/QA/NOTES.md`）。最终跟轨 69,156 个样点、Chromium 车型切换/行驶/换向/刷新、Studio 往返和 Blender 四个预设投影通过。服务入口为候选目录 serve.py。Studio JSON 校验版本，R12 预设仍需使用正式版。

### RS03 与 RS04 · Studio v0.4.0 / Viewer v0.9.6 Checkpoint · 2026-12-15

开发基线为 GitHub main 的 8d2c088（PR #2），分支 studio/rs03-rs04。RS03 与 RS04 同版交付，用户已确认版本体验并同意合入 main。入口见 [Viewer](viewer/out/RailwayViewer_v0.9.6.html)、[Studio](studio/rs04/RailwayStudio_v0.4.0.html)、[说明](studio/rs04/README.md) 和 [复验](viewer/linked04/README.md)。

- RS03 以 railway.studio/1 交换 36 mm 水平画幅、位置、朝向、景深、曝光、六灯、背景、漆面和输出选项。配套服务只接收参数，生成 960 × 540 的 24 samples Cycles 样片或打包贴图的 Blender 工程。工程内手动运行 Export Studio JSON.py 可导回网页。离线 HTML 支持 WebGL 成图和 JSON，不含 Blender 运行时。原 v0.1 的 Studio.json 继续用原脚本读取。
- RS04 复用 Viewer 原始 GLB 和摄影棚布景。RS-1 R12、GG1 P253、RX-00 各有五个机位，按车型缓存取景。场景运动、实时做旧和灯号留在 Viewer。外部 GLB 仅支持本机 WebGL 展示和拍摄。
- Blender 4.3.2 重开四个工程，120 个投影点的最大误差小于 0.002 px。WebGL 与 Cycles 同构图，阴影和反射有差别。已验证网页 JSON、试拍、工程下载和 Blender 手调后回读。详见 [QA](studio/rs04/QA.txt)。用户设备的显存上限、下载策略与实机听感未专项验证。回退版本为 Viewer v0.9.5 和 Studio v0.2.2。母版、Studio v0.1 与 rollback 未改，未开始 RS-1 Phase 2。

### Viewer v0.9.5 与 Studio v0.2.2 双向切换 Checkpoint · 2026-12-15

本地分支 studio/rs02-interactive，基线 939e1f0。[联动版单文件](viewer/out/RailwayViewer_v0.9.5.html) 顶栏的 Studio 按钮进入 GG1 P252 摄影棚，左上角「返回 Viewer」恢复原场景。Viewer 内的「环境 → 摄影棚」继续用于当前车辆实时展示。首次进入时创建独立 iframe，保留两边的 WebGL 上下文，切换期间暂停 Viewer 里程和音频。鸣笛、铃声停止。仅在同页往返时保留 Studio 参数。Viewer 车型、涂装和运动姿态不传入 Studio。

两次构建逐字节一致。三车 GLB 和独立 Studio HTML 的内嵌内容已核对。Chromium 156 软件渲染通过 test094.py、route094.py、联动往返与内嵌 PDF 下载。原几何采样 69,156 次。见 [构建与操作](viewer/linked/README.md) 和 [QA](viewer/linked/QA.txt)。用户已确认联动体验并同意合入 main。用户设备的显存、听感及联动版高分辨率导出仍未单独验证。可回退独立 Viewer v0.9.4 和 Studio v0.2.2。未改母版，未开始 RS03、RS04 或 RS-1 Phase 2。本次合入范围包含 AGENTS.md 的 Cloud Preview 与离线 HTML 双交付约定。

### Railway Studio · RS02 v0.2.2 导出格式 Checkpoint · 2026-12-15

[单文件摄影棚](studio/rs02/RailwayStudio_v0.2.2.html) 的右上角「4K · PNG」可设格式与分辨率。保留默认无损 PNG。JPEG 画质 50%–100%，默认 92%。PDF 为 16∶9 单页，按所选像素尺寸内嵌 95% 画质 JPEG，铺满 12.8 × 7.2 英寸页面。三种格式共用五档分辨率、WebGL 分块渲染和取消逻辑。无新增运行依赖。

独立构建逐字节一致。Chromium 156 软件渲染已下载 4K JPEG、4K / 8K PDF，取消 8K JPEG 后恢复取景。Poppler 和 pypdf 核验两份 PDF 的单页尺寸与图像，4K PDF 内图片与同机位 95% JPEG 逐字节一致。另用测试画布验证 15 种编码组合。详见 [QA](studio/rs02/QA.txt)。待用户设备验收。回退使用 v0.2.1 HTML。原 Studio v0.1、models、Viewer 与 rollback 共 314 项迁移哈希通过。开发分支为 studio/rs02-interactive。

### Railway Studio · RS02 v0.2.1 高分辨率导出 · 2026-12-15

[v0.2.1 单文件](docs/ARCHIVE.md) 默认导出 4K UHD（3840 × 2160），可选 8K UHD（7680 × 4320），保留三档原分辨率。取景预览与成图分离，按完整画幅分块渲染，支持显示进度、取消和恢复机位。回退使用原 v0.2 HTML。

Chromium 156 软件渲染实测两档 PNG 下载、解码、取消及恢复通过。默认机位共抽查 10 个分块交点，未发现连续接缝。网页输出仍为 WebGL，显存、浏览器画布限制和耗时需用户设备验证。保留现有模型、Viewer 与 Studio v0.1 文件，未开始 RS03、RS04 或 RS-1 Phase 2。

### Railway Studio · RS02 v0.2 Checkpoint · 2026-12-15

本地分支 studio/rs02-interactive，从 PR #1 合并后的 main（939e1f0）开始。交付 [独立 HTML](docs/ARCHIVE.md) 和 [操作及构建说明](studio/rs02/README.md)。仅从 Studio v0.1 临时副本导出 GG1 P252，保留 671 个车辆节点、后弓 0.83、原轨道、弧形背景与相机预设。Viewer v0.9.4、冻结母版和原 Studio 文件未改。回退时使用原 v0.1。RS-1 Phase 2 未启动。

- 已验证两次构建 HTML 字节一致。Chromium 156 软件渲染通过五个机位、绕拍、点选对焦、六灯、材质、背景、摄影轨、复位和三档 PNG 下载测试。详见 [QA](studio/rs02/QA.txt)。
- 待用户实机检查 WebGL 2 性能、画面和本地文件下载。网页使用固定方向近似阴影，和 Cycles 有差异。当前参数仅在页面会话中有效。RS03 和 RS04 均未开始。

### Cloud · P0 构建与 GitHub 工作流 Checkpoint · 2026-12-15

基线为私有仓库 `XieYoungZ/railway-modeling` 的 `main`，Commit `dadd90726c4525f45e1b6a5e89465229f10316b7`。本轮在本地分支 `chore/cloud-workflow` 验证，记录时尚未 Commit 或 Push。模型、Studio、Viewer 发布文件和版本不变，RS-1 Phase 2 未启动。

- Node.js 24.22.3、npm 11.19.1 在 `viewer/` 用 `npm ci` 恢复 esbuild 0.25.0 和 three 0.173.0。锁文件未变。临时副本重建 v0.9.4 与发布版逐字节一致，HTML SHA-256 为 `9d0353b66ed7b78e0e37dadf00364dbe14a35a7ec9492a54399acd296a5cfcd8`。
- `python tools/verify_viewer.py --browser` 通过。核对 67 项清单、三车内嵌 GLB、69,156 次轴心采样。Chromium 156 软件渲染在回环 HTTP 下通过 test094、route094。未验证用户设备或直接以 file 协议打开。
- [开发、备份与发布规范](CONTRIBUTING.md) 和 PR 模板已写入工作区。从远端镜像创建 Git bundle，核对哈希、分支和 Tag 清单（仅 main，无 Tag）。在空目录恢复至 dadd907，git fsck 和 339 项初始快照校验通过。此演练只覆盖已提交的远端历史，未配置异地存储或自动备份。
- 回退点为 dadd907。保留原 MIGRATION.sha256，后续在该 Commit 的独立副本做初始迁移校验。当前工作树的 README、根状态文档和 .gitignore 已按本轮任务调整。

### C&NW 1066 ｜ R13＋R14 · Phase 1 技术验收 Checkpoint · 2026-12-15

**Phase 1 正式母版已冻结**　2026-12-15 · CNW1066_Master_P1.zip。P1 是归档标签，模型仍为 R12。Model/ 保留全部原始工程文件，Viewer/ 含 v0.9.4 离线 HTML，QA/ 含 R13、R14 记录。校验清单为 MANIFEST.sha256。单独交付的 BLEND、GLB 与 R12 源包逐字节一致，Viewer 内嵌 GLB 与其相同。后续在副本上开发，保留 cab_dx=0 及全部接口。Viewer 源码独立归档。用户实机反馈待收集，Phase 2 未启动。

此处为 RS-1 Phase 1 归档记录。R12 模型未修改，R09 比例继续冻结。v0.9.4 离线单文件内置 R12、GG1 P253、RX-00，均核对嵌入字节。首次默认 RS-1，可用 #rs1、#gg1、#rx 指定。模型源包与 Viewer 源包独立维护。回退 Viewer v0.9.3。

**R13 已验证** Blender 4.3.2 重开与 GLB 回读、213 个外形样值、四轴正反转复位、每架 ±9° 半度步进及复位。车钩与固定件每端 825 对仅预期接触。严格法线、退化和闭合检查通过。车钩点距 16.75765 m，轮半径 0.508 m。日志见 Viewer 源包 qa094/R13.json 与 geometry.json。

**R14 已验证** src/rs.json、rig.js、path.js 以四轴弦中点确定刚性车身，Pilot 及车钩固定。直线、摄影棚左右 R180、双向 R320/500/800 含缓和段共 69,156 个轴心采样，中心线横向偏差低于 0.001 mm。Chromium 软件渲染通过三车切换、本地导入、四轴轨缝音频数据、滚动、换向灯、暂停、做旧、场景切换及刷新恢复。GG1 双弓与十轴冒烟测试通过。qa094 含脚本输出与截图。

**未确认及边界** 用户目视、设备性能、实车端纹及灯色仍待确认。灯色采用前白后红演示规则。RS-1 使用通用轮轨与合成风笛，不含柴油机专属声。未做连续物理接触、锁闭或 GG1 手动钩机构迁移。Phase 2 尚未启动。保留成品细节，不因软预算主动减面。

### 历史 · C&NW 1066 ｜ Phase 1.1 R12 Checkpoint · 2026-12-15

交付 CNW1066_R12.blend、同名 GLB、PNG、_Detail.png 与 _Source.zip。采用早期黄绿、重绘 System 徽标、两侧长罩车号、四块号码板和双 V 纹。色值、字样及贴标位置按年代近似，尚无 79589 专属照片验证。已嵌入 4096×2048 sRGB 图集，UV0 为分侧投影，灯镜独立材质。R11 旧记录中的临时涂装及灯镜说明已更新。用户目视待验。

与 R11 导出比对 48,904 三角面坐标及 321 节点变换一致，22 材质。内嵌 PNG 与源图逐字节一致，原生重开及 GLB 回读、法线、退化、闭合边、213 个轮廓样值、四组滚转、两架各 37 档及复位、车钩检查通过。已对照 GLB 侧视。R13 🔵 Medium 最终验收、R14 🔵 Medium Viewer B-B 适配及做旧联动仍待完成。

**长期偏好** 面数目标默认仅作参考。完成的细节即使超标也保留并报告，不为后续预留或追求整数主动减面。用户要求、硬性限制或实测性能问题触发优化时保留原版。

### 历史 · C&NW 1066 ｜ Phase 1.1 R11 Checkpoint · 2026-12-15

R10＋R11 合并交付 CNW1066_R11.blend、同名 GLB、PNG、_Detail.png 与 _Source.zip。以本节更新进度，R09 冻结值继续有效。主版 cab_dx=0。完成分层深色窗、检修门、上下百叶、散热竖栅与顶网、排气与供暖附件、风笛、栏杆、端面抓梯、四角踏步、号码板及 LampA/B。细节依据 Phase0 §02 观察记录与 R03b，具体数量和位置为近似，未证实为 79589 原装。窗不透明、无内饰，灯镜为独立网格共用临时材质，尚未联动。

实测 48,904 三角面、321 节点、15 材质。余 1,096 面、29 节点、9 材质。原生重开和 GLB 回读通过 213 个曲线样值、四组滚转、两架各 −9° 至 +9° 每半度及复位测试。每端 825 对车钩与固定件仅预期接触。GLB 法线、退化与闭合边通过，新增件连接检查通过。用户目视待验。R12 🔵 Medium 应优先利用现有表面，替换临时 UV0，补号码、徽标及黄绿涂装。Viewer 待 R14。

### 历史基线 · C&NW 1066 ｜ Phase 1.0 R09 Checkpoint 与 Phase 1.1 交接 · 2026-12-15

**结论**　R01–R09 完成。冻结 R08 默认灰模的比例与接口。R09 只复核，不另存同内容模型。R10 尚未开始，用户目视反馈未记录。与下方旧阶段摘要有差异时以本节为准。

**冻结范围**　米制 1:1，轨面 Z=0，X=0 在两架中心，+X 朝长罩。主版 cab_dx=0，用供暖舱图。短罩、驾驶室、长罩长 2.52 / 1.85 / 9.67 m，走道、机罩顶、驾驶室顶高 1.5494 / 3.6957 / 4.3942 m。罩宽 1.72 m，走道单侧毛宽 0.59 m，顶宽 3.048 m。保留 R03b 曲线、R05 轴心与枢轴、Pilot 基准及双钩接口。连接点距 16.75765 m，当前网格外长 17.02965 m。新附件独立核对外廓，勿缩放母体。仅有新证据或明确反馈时重开比例。

**复验**　R08 源包中主版 BLEND、GLB、三张成图与单独交付件逐字节一致，JSON 与独立版本相同。R06/R08 GLB 世界坐标对照，Cab 重复顶点数量不同，去重后驾驶室、顶、双罩、走道、底架与八条轮箍位置一致。主版重开和 GLB 回读及备选 GLB 均通过 213 项曲线样值、四轮滚转与接口检查。原点最大偏差 0.00030 mm，仅表示数字回读精度。GLB 法线、退化及闭合边检查通过。

**运动范围**　将源包 verify.py 的偏航序列临时换为 [i/2 for i in range(-18,19)]+[0]。两架各 37 个不同角度加复位，受检部件未见非预期表面相交。排除枢轴座安装接触；中立位四处 Seat 接触 Draft_yoke 合法。仅测离散姿态，不代表实车转角极限、连续跟轨、动态锁闭或 Viewer 已通过。

**未冻结**　窗为占位，附件、格栅、徽标与端纹待考。油水箱、悬挂及 Pilot 局部为近似。暂不做内饰、多涂装、专属音效。注意 Viewer v0.9.3 十轮组与双弓硬编码，勿用假节点。剩 8,772 三角面、53 节点，优先合并静态件。下一批任务与档位见第 9 节。

### ALCO RS-1 · C&NW 1066（第一代） · 2026-12-15 Checkpoint

- R01 已核实 79589、1953 年、四轴、供暖用蒸汽发生器。8/9 月存在记载差异。1953–1960 早期运营黄绿涂装，徽标与端纹未证实。用户确定 C&NW，TS3 仅作线索。
- R02 已整理 TP-600、TP-107A 原厂通用资料及 1068、1081 照片。尚缺 1066 同期照片与专属订单图。1068 晚年已拆供暖设备。不可套用同号 F-M 车或 MLW 表。
- R03a 已换算并校核。详见 CNW1066_Phase0.md、CNW1066_dimensions.json。钩舌内侧间距 16.75765 m，架距 9.4488 m，架内轴距 2.8448 m，轮径 1.016 m。两端 Pilot 悬伸不同。真实 1:1 米制，跨车型不得缩放凑尺寸，Viewer 只调整取景。GG1 连接点距约 24.2316 m，接口间距比 69.16%。
- R03b 已完成。四图外轴距偏差均小于 0.42%。见 CNW1066_R03b.png、CNW1066_Phase0.md §05 与尺寸 JSON 的 r03b。走道面、罩顶、驾驶室顶 Z 分别取 1.5494、3.6957、4.3942 m，保留最大高度 4.4196 m。罩宽约 1.72 m，单侧走道毛宽 0.59 m，车顶用四次曲线。
- 79589 专属外形未确认。按供暖舱布置图暂取驾驶室墙 X 为 −4.66 / −2.81 m，罩端 −7.18 / +6.86 m。另一组图仅将驾驶室与顶沿 +X 平移 0.36 m，联动两罩长度，轮轴与端部不动。
- R04 完成。CNW1066_Janney_R04.blend 已定位两端 P253 子树，共 8,368 三角面，目标 Z=0.880 m，根向 Pilot 内移 15.575 mm。原图疑为 0.8509 m。四种静态对接未检出表面相交，未验证动态锁闭。边梁名义余量仅 15.4 mm，R06 复核。
- R05 完成。详见 CNW1066_Phase0.md §06–07 及尺寸 JSON。P1 目标 5 万面，P2 目标 11 万三角面、24 材质、350 节点，UV0 4096×2048。Viewer v0.9.3 十轮组与双弓限制待适配。
- R06 已完成并回读验证（2026-12-15）。CNW1066_R06.blend、CNW1066_R06.glb、CNW1066_R06.png、CNW1066_R06_Views.png、CNW1066_R06_Source.zip 均在 3D建模。源包含生成、回读及渲染脚本、R04 和尺寸输入、默认和备选工程、verify.json、GLB 检查记录。R07 应基于该包继续。原 Phase 0 文档为历史快照。
- 1:1 米制，主版 cab_dx=0；用 CAB_DX=0.36 重建验证备选，驾驶室与顶联动，机罩头端、车架、轮轴、Pilot 和钩点不动。根属性只记录值。按 R03b 复核 213 项曲线采样。枢轴 X、轴心、Pilot 和连接点回读误差均 <0.001 mm，仅为数字坐标精度。钩点距 16.75765 m，含钩网格外长 17.02965 m，踏面 Z=0，轮缘最低 −0.027 m。
- 车钩保持 R04 几何与层级，仅修正副本部分角点法线。两端中立位各 55 对网格未见车钩与试板/底架表面相交。上下包络高度差 15.4 mm，槽口与 Draft_yoke 双向顶点采样约 17.5 mm。正式承托、动态摆钩、锁闭和曲线净空未验。R07 须复查。
- GLB 严格法线、退化面、闭合边检查通过。四轮组正反 90° 与归零、两架 ±4.5° 和 ±9° 层级采样通过。未做运行时跟轨。窗、转向架、Pilot 和车架仍为占位。UV0 暂作几何检查，R12 重排，Janney 纯材质不变。
- 2026-12-15 R07＋R08 合并完成，R06 作为历史对照。当前基线 CNW1066_R08.blend、CNW1066_R08.glb、CNW1066_R08_Source.zip、CNW1066_R08.png、CNW1066_R08_Views.png 和 CNW1066_R08_Detail.png。默认 cab_dx=0，源包备选 0.36 m 仅用于复测。
- R07 固定底架梁、上水下油双箱、鞍座与绑带、Pilot、角撑及钩尾承托。每端 759 对网格中仅两处 Seat 与 Draft_yoke 设计接触，Z=0.655 m，槽口采样间隙 17.5 mm。R08 侧架、轴箱、均衡梁、弹簧、制动、牵引电机体块及四轮组。油水箱与悬挂外形为推定，未取得 79589 详图。
- Blender 重开与 GLB 回读、严格法线和闭合边通过。车架 0、±4.5、±9° 与复位时，受检底架、车端及轮对对固定件未见非预期表面相交，枢轴安装面除外。未验连续曲线、承载、锁闭或 Viewer 行驶。Phase 1 剩 8,772 三角面，建议 R10 约 3,000、R11 约 4,500、R12 和修正预留 1,272。余 53 节点，合并同材质静态件，避免合并可动根。


- Phase 0 历史规划。GG1 Janney 直接复用，暂不做驾驶室内饰、发动机内部及活动门。材质和 UV 预留涂装能力。跨公司设备差异及涂装切换系统暂缓。

历史版本 v0.9.3。本轮 UI 工作完成，用户实机体验待反馈。v0.9.2 为 UI04–06 回退。Chromium 软件渲染验证键盘和鼠标进退、侧栏保持、局部复位、音频开关与车铃状态、双车及静态 GLB、场景与做旧、记忆、窄屏布局。未进行用户 GPU 性能、全浏览器兼容或声音听感复验。保留五个 Tab，暂不做 Simple / Advanced。地面阴影归展示台，还原灯光归场景灯光。组件、控件归属和测试见源码 UI091.md。

2026-12-14 · Checkpoint。用户认可 D，声音阶段结束。GG1_Rail_Joint_Lab_v1.html、GG1_Joints_ABCD.wav、GG1_Joint_Lab_Source.zip 为选型记录。声音基线为 v0.8.5，不再等待 A–D 选择。

**GG1 P253 为当前 Master。** 从母版副本继续，P252 和 Studio v0.1 保持原样。新版在运动页选择线路，默认直线。室外最小半径可选 320／500／800 m，摄影棚手动曲率最大为 1/180 m。旧版 P24 专用预览和 v0.6.4 保持冻结。

- V23、V20 分开验收。离线 Chromium 软件渲染通过，Windows Edge 硬件待用户反馈。T05、T07 未独立验收。用户暂不做减面、LOD 与游戏适配。
- Studio v0.1 可在 Blender 手调，或用外部 Studio.json 重建。手调不会自动回写 JSON。Viewer 现有摄影棚仅供实时展示。RS02 已单独实现网页摄影控制。WebGL 自 v0.2.1 支持 4K / 8K，v0.2.2 可导出 PNG、JPEG 和 PDF。v0.4.0 已加入双向参数传递，GG1 Cycles 4K 专项试拍仍单列。

- Phase B 完成。点右上角扬声器，运动 → 声音设置 → 高级设置可选负载模拟，检查 → 机械细节可选 A/B 端风笛特写。停驶升弓有待机声。双弓降下模拟断电，滚动时保留齿轮声。已加入轮轨、接缝、弯道和风噪。V35、V38b 已加入。滑块仍即时改变车速，V46 暂未开发。
- 音源规则按用户 2026-12-14 指示，优先同一机车型号，不限具体车号。无可用录音再用通用或按车型调校的合成。风笛未取得明确可分发的同车型实录，采用原创合成。#4935 的实际喇叭子型、数量、位置和气路仍未证实。P253 按 A-200-156 参考对称布置。P252 保持冻结，Studio 未变。

## 5. Architecture & Technical Decisions ｜ 技术决策

- 模型、Viewer 与 Studio 独立版本。Viewer 首次启动默认 RS-1，另内置 GG1 P253 与 RX-00。Studio v0.4.0 采用同样的三车 GLB，v0.2.2 及 v0.1 保留 GG1 P252。按 AGENTS.md 默认同时交付私有 Cloud Preview 和同版离线 HTML。浏览器不上传本地 GLB。
- Three.js / WebGL 2、OrbitControls、GLTFLoader、esbuild。src/rig.js 处理机械结构，src/bench.js 处理展示台，src/settings.js 处理本地设置。实际构建步骤见 README.md。详细坐标、命名和 API 见 ARCHITECTURE.md。
- 车辆前向 +X，Blender 高度 +Z，GLB 高度 +Y。用有符号累计距离 state.m 驱动轮对。src/plains.js 反向移动场景，48 m 轨道和接触网、240 m 农田按有符号里程循环。src/path.js 统一采样，src/corridor.js 按 480 m 周期布置场景，Studio 独立保存曲率。底部视角保留原场景，再点返回上一固定视角，自由视角回退透视。允许穿模。
- 设置保存到当前浏览器 localStorage。记住速度设定，重新打开从暂停开始。临时导入的模型不持久化。外部模型没有同一节点协议时只做静态查看。
- 预留 Level 3 由轨道采样、关节约束和接触网高度自动驱动。GG1 车钩的 Coupling_Point_A/B 局部 +X 朝外，标记高度 0.88 m，间距 24.2316 m。钩舌开合目前在 Blender 的 knuckle_A/B 属性上。

- src/look.js 处理场景照明、头灯投光、材质和基于深度的后处理。写实直出，微缩使用景深，玩具使用塑料材质和轮廓描边。风格、时段全局共享，自动及手动灯光按车保存。

- v0.5.0 在 src/plains.js 共享天空、轨道、接触网及里程循环，src/terrain.js 生成三种新景物。户外切换时释放上一种户外场景资源，设置键升级为 050。

- v0.5.1 山景与沙漠采用 3D 中景和按视线方向绘制的远景剪影。山景近岸 28 m，峰线约 153–157 m，沙漠主岩台中心 114–169 m。远雾范围与可见分块同步扩展。保留原相机和设置协议。

- V16 使用六类区域和初始车体坐标生成四个通道。src/weathering.js 管理参数、绑定及释放，src/weatheringShader.js 定义 coverage 与 applyResponse。window.rx.weathering 提供 get、set、reset、regions。master 默认 0，四个通道各 1，seed 4935。检查模式临时使用全强度，切页、换景和切换时段保留预览，再次点击已选项退出；切车和刷新清除临时预览。设置键为 060。详见 ARCHITECTURE.md。

- V17 在车体静止坐标中生成锈斑与流痕、低处和朝上表面的积尘、轴高附近的油污以及上部漆面褪色。依次混合褪色、锈蚀、积尘、油污。外观页统一提供材质、遮罩、合成和单层预览。预览忽略总强度，分项可实时调节并按车保存。调总强度退出预览，主强度默认 0%，四分项默认 100%，按车保存。

- Studio 在副本中调整材质和摄影参数，独立版本化。脚本依赖 P252 节点及材质命名。当前环境不支持 Cycles 内置降噪，暗部可能有颗粒。

- v0.8.0 的 src/audio.js 采用 Web Audio，按 Body 与相机位置计算立体声、距离衰减和高频衰减。src/audioProfiles.js 管理两车合成音色和临时坐标。设置键 060 增加 audio，首次用户操作激活，保持离线单文件。

- v0.8.1 使用 HornEmitter_A/B 定位，旧车按配置回退。src/gg1Audio.js 用 25 Hz 供电、57 英寸动轮与 24:77 客运齿比估算频率。负载有自动、牵引、滑行，纯声音模拟。audio.drive 默认 65，audio.mode 默认 auto，沿用 060。详见 G14/G14.md 和 ARCHITECTURE.md。

- 环境回声跟随空间音效和场景，鸣笛远处相对反射更明显，车铃和动力声只少量送入。src/acoustics.js 使用预设卷积，非地形模拟。重建音色见 make_loop.py。隧道尚未实现。

- 通用运行声入口为 src/rail.js 的 railSounds 和 src/railBank.js。src/audioProfiles.js 可按车型添加 rail 增益配置。车辆 JSON 优先用 axleOffsets（米，沿 +X），两台内置车使用现有轴位推导。默认 36 m，保留 12 m 与无缝轨，另可自定义 5–200 m。间距仅用于声音。V34 每轴触发，V36 曲率和速度插值，V37 速度插值。v0.8.5 改用 D 版八个单击（小田急 HiSE/VSE 公有领域录音加低频共振和金属余响，非 GG1 原声）。原版参考为 [craigsmith 的 CC0 撞轨素材](https://freesound.org/people/craigsmith/sounds/480813/)，剪出六个变体，滚动声按其频谱合成，弯道及风噪程序合成。授权和重建见 recordings/README.md、make_rail.py、ARCHITECTURE.md。
- 仍为单车音频。主线程严重卡顿可能漏掉接缝。旧 makeRig 有十轴限制，通用声库本身可读不同轴数。

- src/actions.js 按滑块手势触发，合并短时连续输入。降幅达到 12 km/h 且未停车播放制动，降到零播放停车排气。暂停不触发。升弓停车约 1.9 秒后补气，双弓降下停泵。以上为声音预设，不模拟压力或真实速度变化。V46 接入后应从真实运动状态触发，避免重复。

## 6. User Preferences & Constraints ｜ 偏好和约束

中文沟通，保留英文技术名。用户关注五小时额度及周额度，按版本推进，控制重复调研与大段输出。不要虚构配额或上下文百分比。完成阶段后更新本文件。/context 检查健康程度，/checkpoint 更新状态，/handoff 生成完整交接，/resume 读取最近状态。执行项目中最新 AGENTS.md 的显示规则。

游戏优先做可长时间观赏的精致微缩模型，先用通用火车音效。美式货运与日式城市分阶段制作，经营模式远期可选。详见[游戏设计](docs/GDD.md)。

已选背景为分层 3D，以精致微缩沙盘为基础，尽可能共用写实和风格化资产。做旧采用主滑块加高级参数，灯光用四个时段，接触网简化可开关。目标 LOD0 约 75,000 面，非硬限制。优先真实比例、车钩、底盘和可编辑性。

## 7. Important Files & Dependencies ｜ 重要文件

主游戏入口为[设计稿](docs/GDD.md)、[开发路线图](docs/ROADMAP.md)与[当前工程说明](simulator/README.md)。

- 当前 Viewer 入口为 viewer/out/RailwayViewer_v0.9.7.html。新构建与测试见 viewer/v097/，使用 R24 及其相应的 Studio 联动包。

C&NW 1066 正式母版为 3D建模/CNW1066_Master_P1.zip，Model/ 与原 CNW1066_R12_Source.zip 内容一致。Blender 4.3.2。atlas.py 生成图集，build.py 调用 details.py 与 paint.py。GLB SHA-256 为 58994becceef724baf6484229adec20a794af0c97c5ba210899a4ed7a7e035e6。R11 灰模、R08 比例基线可回退。

 
- 已安装 [Railway Modeling v1.4](https://chatgpt.com/skills?skill_id=6b1f405d44488191a7f3692df141c00f)。用 $railway-modeling 调用。references/audio.md 记录运行声调用、音源许可和验收，SKILL.md 记录通用建模方法，references/gg1.md 记录 GG1 基线，scripts/check_glb.py 检查结构，audit_mesh.py 扫描局部几何和分组面数，sweep.py 抽样运动，review.py 渲染同机位画面。用法见 references/qa.md，组件与运行时分别见 components.md 和 viewer.md。进度和范围以本文件最新版及用户后续指示为准。

- v0.9.6 联动版用 viewer/linked04/build.py 在临时副本构建，保留 RailwayViewer_v0.9.4_Source.zip 对应的开发基线。RailwayViewer_v0.9.4.html SHA-256 9d0353b66ed7b78e0e37dadf00364dbe14a35a7ec9492a54399acd296a5cfcd8。
- RailwayViewer_v0.9.3_Source.zip 为Viewer 回退。RailwayViewer_v0.9.3.html SHA-256 4d269eed366c88448ab8940b70f5e8ee77f520f3f37c329ce8ff0e62ef679c06。
- RailwayViewer_v0.9.1_Source.zip 为重排基线。RailwayViewer_v0.9.1.html SHA-256 e304d8babc5a395cd89cace16df9022ca28cb84493ba95a1f042163346405c87。
- RailwayViewer_v0.9.0_Source.zip 为重排前回退。RailwayViewer_v0.9.0.html SHA-256 b6e1f1c6501011018b97f680886690de4e1767013a107fe5cb5a3dd26b4bb02f。
- RailwayViewer_v0.8.5.html 为声音回退版，SHA-256 23ae05a321f4c6ff20ed029cd5d2c8d0fa937da75426d8a01f6f49997177de0e。GG1_Actions_084.wav 为 22 秒动作声试听。
- RailwayViewer_v0.8.5_Source.zip 为声音阶段源码，含 G14/PRR_GG1_4935_P253.blend、G14/G14.md、脚本、QA、截图、前端源码和 out/ 两车 GLB、HTML。PRR_GG1_4935_P253.glb SHA-256 c1db6e8bc276e57cfe338dc341b16b2b96792dca39cd2a448f0d044d5952602b。
- GG1_4935_Master_P253.zip 为正式母版。release/ 内含 .blend 和 .glb，另附验收记录、哈希清单及可鸣笛的 v0.8.5 预览。
- GG1_4935_Master_P252.zip 为历史回退，含 GG1_Master_QA.md、MANIFEST.sha256 和 release/。GLB SHA-256 1311c38bda47d267f8348fad1ee4543e39093846c0d98e7ad0b5b85f219aaa96。
- Railway_Studio_v0_1.zip 含 Railway_Studio_v0_1.blend、Studio.json、studio.py、check.py、README.md、QA.txt 及 GG1_Studio.png。另有 GG1_Studio.jpg。继续摄影优先读此包。
- GG1_P252_Viewer.html 为旧 P252 专用预览。P252 以前的阶段清单见母版包内 Railway_PROJECT_STATUS.md 历史快照，验收及复盘以 GG1_Master_QA.md 为准。
- 新 Thread 按文件名寻找最新版本。不要依赖旧 Thread 的临时目录，也不要假设其他对话全部可见。

## 8. Known Issues & Failed Approaches ｜ 已知问题

GD04 仅演示轮对相对运动。FL01 与首盒均使用固定轨道。首盒仅支持 RS-1 配方闭环，复轨和供电为外观件，速度即时切换。R24 单机 R315 已做几何检查，额外穿模细节暂缓。GG1 上轨、任意布局、牵引与多车尚未接入。Web 存档依赖浏览器本地存储，清理数据或更换地址可能无法读取。

2026-12-16 · 用户截图显示 Defender 检测并移除了 GD03 的 RailwaySimulator_Win64.zip，检测名 Trojan:Script/Sabsik.FL.A!ml。原因待查，GD04 无独立安全结论。此前的功能验收、哈希核对和内嵌包回读均不能证明安全。分发复核见 [Roadmap](docs/ROADMAP.md)。

软件渲染警告无法设置 V-Sync，云端帧率不代表用户硬件。需要支持 WebGL 2 的浏览器或 Godot 4.7.2。

RS-1 #1066 的具体齿比未证实。当前按原厂通用配置限速。v0.9.7 不模拟线路限速与 V46 实际牵引、制动。

尚无 #1066 同期原车照片证实字标、短罩 V 纹或准确色值。附件外宽 3408 mm 为照片估算。保留电机与枢轴座六组未连通几何。未模拟动态悬挂、软管和内饰。离线 HTML 采用 Chromium 断网拦截入口验证，用户设备 file:// 直开和性能待反馈。

RS-1 的历史不确定性及运行时限制见第 4 节 R09、R12、R13＋R14。不要用 cab_dx=0.36 备选工程覆盖主版，改根属性不会重建机罩。


- P252 最终复核。车壳、窗饰、铭文、绝缘子没有零面积或三角全反。全车四个旧 Truck_arch 共 168 个零面积面，按阈值总计 592 个退化面。部分旧件与 Roof supply 有单角法线提示，全车无三角全反。保留待复核。灰模波纹疑似阴影采样，未做开关对照，原因未确认。
- RX-00 的 Mark.001、Mark.003 各有两个零面积面，待复核。

- GG1 金线与主漆共享做旧，Lettering、Keystone 等使用 paint 分区。新车型需复核节点命名。遮罩基于车体高度与表面朝向等近似估算，未逐个定位真实漏油点。未匹配车辆节点协议的 GLB 继续静态查看。

- 四种户外景观共用直线与 480 米弯道循环，较高的近景植被和岩体会随镜头位置压低以减少遮挡，接触线按两台内置车分别设置固定高度，启用时升弓上限为 GG1 86%、RX-00 91%。单车弯道采用展示用导向架横移，动态接触高度未实现。已修复恢复默认设置时平原尚未初始化导致动画中断的问题。

- 老版 v0.2 内置的是 Phase 1.0，33,336 面。不要误用。凸起的独立金线已换成贴图。早期 52° 钩舌会干涉，目前用 30°。
- 文件改名、移动或更换浏览器可能导致设置无法沿用。存储受限时仅当前页面有效。上次固定视角可恢复，自由镜头位置、累计里程和自动环绕不保存。
- 原厂车鼻完整横截面尚未获得。字体、格栅、转向架、车顶设备和 Janney 子型仍属近似。未验证实车规格、曲线动态碰撞或自动锁闭。
- v0.7.0 以离线 Chromium 软件 WebGL 验证。Edge 实机表现待反馈。微缩与玩具模式额外使用深度纹理，静态 GLB 仅支持摄影棚。

## 9. TODO ｜ 持续更新的任务清单

2026-12-13 建立清单。原计数为当时快照，后续以分项记录为准。已交付内容见第 3 节。以下优先级和 Effort 为建议。暂缓项保留原编号，不计作完成。

### 更新规则

- 每轮开始读取本文件最新版。每完成一项，在原行将 ☐ 改为 ☑，保留编号，在“进度与验证”栏写日期、版本、验证结果或证据。回复中列出本轮勾选项。
- 部分完成时拆成子项，编号追加 a、b 等后缀，只勾选已完成部分。实现完成但待测试时写“已实现，待验证”。独立验收项等实际结果确认后再勾选。
- 每个重要阶段同步更新版本、已完成项、当前工作、已知问题和下一步。跨 Thread 读取最新版，避免旧附件覆盖新进度。


### Railway Simulator · 主线

☑ M1-PC 首盒、[PP01](docs/PP01.md) 与 [PP02a / PP04a](docs/PP02-04.md) 完成。未完成任务见[前期制作](docs/ROADMAP.md#preproduction)。建议下一项 PP03 独立按 🔴 Extra High 设计，PP02b 和 PP04b 可共用 Windows 测试，PP05、PP07 分别按 🟠 High 验证。下方保留原型与工具历史清单。

### 工程整理

| Priority | Task | Effort | 推荐理由 | 进度与验证 |
|---|---|---|---|---|
| 完成 | ☑ RE01 保存 GD04 与文档基线 | 🔵 Medium | 保留整理前恢复点 | 2026-12-16 · PR #6 合并，备份恢复通过 |
| 完成 | ☑ RE02 仓库与文档入口 | 🔵 Medium | 明确三个产品分工 | 2026-12-16 · 入口检查与历史归档复验通过 |
| 完成 | ☑ RE03 统一资产规范 | 🟠 High | 固定车辆来源，复用元数据 | 2026-12-16 · RS-1、GG1 已接入，五项资产测试通过 |
| 完成 | ☑ RE04 Godot 工程结构 | 🔵 Medium | 分离场景、脚本和着色器 | 2026-12-16 · 干净导入与两种 PCK 回读通过 |

### Railway Simulator · Godot 独立原型

| Priority | Task | Effort | 推荐理由 | 进度与验证 |
|---|---|---|---|---|
| 完成 | ☑ GD01 工程与渲染环境 | 🔵 Medium | 验证运行链路 | 2026-12-16 · v0.1.0-gd03 · 原生软件渲染与干净导入通过 |
| 完成 | ☑ GD02 RS-1、GG1 静态导入与材质 | 🔵 Medium | 确认资产复用 | 2026-12-16 · 原 GLB 哈希、面数、材质数和图集通过 |
| 完成 | ☑ GD03 相机、轨道与基础环境 | 🔵 Medium | 建立可操作场景 | 2026-12-16 · 五机位、轨距、光照切换与相机复位通过 |
| 完成 | ☑ GD04 轮对、跟轨与受电弓演示 | 🟠 High | 验证机械迁移 | 2026-12-16 · 软件渲染与 EXE 内嵌包测试通过，用户反馈已记入首圈验收 |
| 完成 | ☑ GD05a Windows x64 单文件导出 | 🔵 Medium | 提供免安装运行版本 | 2026-12-16 · PE32+ GUI、内嵌包回读通过，用户下载验收通过 |

### RS-1 Phase 2 · R24 候选

☑ 01 机罩和百叶，☑ 02 驾驶室，☑ 03 扶手、侧梯，☑ 04 车端，☑ 05 走行部，☑ 05a/b 缩窗、外凸及纵向窄窗，☑ 06 底架和箱组，☑ 07 涂装、标识、材质。 2026-12-15 记录见第 4 节。

| Priority | Task | Effort | 推荐理由 |
|---|---|---|---|
| 完成 | ☑ 目视复核 R24 | 🟢 Low | 用户反馈没有问题，保留 R23 |
| P0 | 体验 v0.9.7 三车速度操作 | 🟢 Low | 检查最高速度与续跑手感 |
| 按反馈 | 字标、颜色、粗糙度与局部五金微调 | 🔵 Medium | 可复用现有贴图与参数 |
| 待新证据 | #1066 窗盒尺寸、限界与历史配置核定 | 🟠 High | 需要可量测的原车照片或图纸 |

下一项建议 🟢 Low 体验分车型限速。配色、字标及局部五金反馈可合并为 🔵 Medium。原车尺寸和限界核定建议独立 🟠 High。

### RS-1 Phase 1 · 技术验收完成

| Priority | Task | Effort | 推荐理由 |
|---|---|---|---|
| 完成 | R06 骨架与轮廓验证 | 🟠 High | 灰模完成，待用户目视反馈 |
| 完成 | R07 底架、正式 Pilot、油水箱及车钩承托 | 🔵 Medium | 按试装坐标细化并复测槽口 |
| 完成 | R08 双转向架与四轮组 | 🔵 Medium | 复用已验轴位，替换占位架 |
| 完成 | R09 灰模比例复查与 Phase 1.0 Checkpoint | 🔵 Medium | 比例冻结，R08 为基线 |
| 完成 | R10 窗、格栅、检修门和车顶设备 | 🔵 Medium | 补齐柴油机车特征 |
| 完成 | R11 栏杆、踏步、灯及外部附件 | 🔵 Medium | 完善轮廓 |
| 完成 | R12 C&NW 黄绿涂装、UV 与标识 | 🔵 Medium | 保留历史颜色与徽标不确定性 |
| 完成 | R13 GLB 及机械运动验收 | 🔵 Medium | 回归最终层级与导出 |
| 完成 | R14 Viewer B-B 四轴适配 | 🔵 Medium | 合并灯光、做旧及 GG1 回归 |
| 完成 | Phase 1 Checkpoint 及正式母版 | 🟢 Low | 已归档 CNW1066_Master_P1.zip |
| 暂缓 | 多涂装系统 | 🟠 High | 待首车验证后独立设计 |

Phase 1 历史建议为收集实机反馈后确定 Phase 2 范围，🟢 Low。局部材质与贴标微调可合并 🔵 Medium。复杂机械重构、多涂装系统分别单独 🟠 High，未启动。

### Viewer UI · 2026-12-14

| Priority | Task | Effort | 推荐理由 |
|---|---|---|---|
| 完成 | ☑ UI03 · v0.9.1 五页重排与二级折叠 | 🟠 High | 交互专项已验证 |
| 完成 | ☑ UI04＋UI05 · v0.9.2 SVG、缩略图 | 🔵 Medium | 统一外观，预生成离线图 |
| 完成 | ☑ UI06 · v0.9.2 Tooltip | 🟢 Low | 精简辅助说明 |
| 完成 | ☑ UI07＋UI08 · v0.9.3 沉浸模式与视觉统一 | 🔵 Medium | 扩展现有侧栏隐藏，统一间距与分组复位 |
| 完成 | ☑ UI09 · v0.9.3 回归 | 🔵 Medium | 综合功能验证 |

下一项建议用户体验验收，常规微调 🟢 Low 可合并。V46、T05 各自单独 🟠 High。

### Viewer

| Priority | Task | Effort | 推荐理由 | 进度与验证 |
|---|---|---|---|---|
| P0 | ☑ V01 v0.3.0 用户实机体验验收 | 🟢 Low | 实际使用反馈 | 2026-12-13 · 用户实测总体通过，浏览器型号未注明 |
| P1 | ☑ V02 v0.3 动态场景架构 | 🟠 High | 统一里程和场景切换，保留 Studio | 2026-12-13 · v0.3.0 · 场景切换、静态 GLB 回退通过 |
| P1 | ☑ V03 平原地形、草地、树木 | 🔵 Medium | 按场景规则生成 | 2026-12-13 · v0.3.0 · 桌面与手机视口截图核对 |
| P1 | ☑ V04 轨道与轮速同步 | 🔵 Medium | 复用带符号里程 state.m | 2026-12-13 · v0.3.0 · 72 km/h 前进 1.5 s 为 30 m，轮角一致 |
| P1 | ☑ V05 无限循环与倒车 | 🟠 High | 验证接缝、反向、暂停和速度一致性 | 2026-12-13 · v0.3.0 · 暂停、倒车、正负边界及大里程验证通过 |
| P1 | ☑ V06 前中远景分层 | 🔵 Medium | 调整空间布局与视差 | 2026-12-13 · v0.3.0 · 透视、正面、侧面视角检查 |
| P1 | ☑ V07 简化接触网及开关 | 🔵 Medium | 复用重复结构 | 2026-12-13 · v0.3.0 · 开关、升弓限位与恢复测试通过 |
| P1 | ☑ V08 环境切换 UI 与偏好保存 | 🟢 Low | 扩展现有页签和设置 | 2026-12-13 · v0.3.0 · 刷新、旧设置迁移与禁用存储测试通过 |
| P1 | ☑ V19 双向头灯与红色尾标灯联动 | 🔵 Medium | 分离两端灯光材质，统一换向和手动控制 | 2026-12-13 · v0.4.1 · 两车换向、停车、手动覆盖、刷新通过 |
| P2 | ☑ V21 统一开关行为，跨标签保留状态 | 🔵 Medium | 逐项核对开关、选中态和画面是否同步 | 2026-12-13 · v0.6.2 · 四层、合成、遮罩及独立开关跨页验证通过 |
| P2 | ☑ V22 轨道底部视角保留当前背景 | 🔵 Medium | 检查镜头切换与场景重置的联动 | 2026-12-13 · v0.6.2 · 四种户外场景进出底部视角及沙漠刷新验证通过 |
| P2 | ☑ V23 摄影棚转向时轨道局部扭曲 | 🟠 High | 需同时验证曲线平顺性、轮轨位置及枕木朝向 | 2026-12-13 · v0.7.0 圆弧、枕木切向、轮轨复核通过 |
| P2 | ☑ V20 场景模式直线与曲线行驶 | 🟠 High | 车架、沿线景物与接触网需对齐 | 2026-12-13 · v0.7.0 四景和双车正反向测试通过 |
| P2 | ☐ V24 行驶中实时调整弯道 | 🟠 High | 保持曲率连续、轮轨和接触网同步 | 2026-12-13 · 仅记录。研究行驶中调整弯向、半径及回正，摆脱固定 480 m 左右交替循环。交互方案待定，可与 T05 共用采样测试，独立验收。 |
| P2 | ☑ V09 v0.4 Realistic | 🔵 Medium | 调材质、光照和阴影 | 2026-12-13 · v0.4.1 · 写实光照与原始材质验证 |
| P2 | ☑ V10 Scale Model | 🔵 Medium | 调景深和微缩材质 | 2026-12-13 · v0.4.1 · 深度景深及近景检查 |
| P2 | ☑ V11 Toy | 🔵 Medium | 调色彩和表面质感 | 2026-12-13 · v0.4.1 · 高光、色彩与描边检查 |
| P2 | ☑ V12 早晨、正午、黄昏、夜晚 | 🔵 Medium | 共用灯光预设 | 2026-12-13 · v0.4.1 · 3 × 4 组合截图和刷新通过 |
| P3 | ☑ V13 v0.5 山景 | 🔵 Medium | 复用场景框架 | 2026-12-13 · v0.5.0 · 雪峰、湖岸、松林，透视、侧视及里程循环通过 · v0.5.1 已调整景物距离 |
| P3 | ☑ V14 森林 | 🔵 Medium | 控制植被密度和性能 | 2026-12-13 · v0.5.0 · 针阔混交林与原木堆，透视、侧视及里程循环通过 · v0.5.1 已调整景物距离 |
| P3 | ☑ V15 沙漠 | 🔵 Medium | 替换地形和资产 | 2026-12-13 · v0.5.0 · 砂岩台地、沙丘及仙人掌，透视、侧视及里程循环通过 · v0.5.1 已调整景物距离 |
| P3 | ☑ V16 v0.6 做旧系统设计 | 🟠 High | 协调遮罩、材质层和参数 | 2026-12-13 · v0.6.0 · 分区、参数接口、预览及回归通过 |
| P3 | ☑ V17 锈蚀、灰尘、油污、褪色 | 🔵 Medium | 完善锈斑、流痕、沉积与表面质感 | 2026-12-13 · v0.6.2 · 四层材质、遮罩切换与合成验证通过 |
| P3 | ☑ V18 做旧总滑块与高级设置 | 🟢 Low | 连接已有材质接口 | 2026-12-13 · v0.6.3 · 主滑块、四分项、重置、刷新、移动端与涂装对比通过 |
| P3 | ☑ V18a 做旧预览与滑块整合 | 🟢 Low | 复用分项接口 | 2026-12-13 · v0.6.4 · 单层及合成实时调节，移动端与跨页回归 |

### Viewer 音效 · 2026-12-14

| Priority | Task | Effort | 推荐理由 | 进度与验证 |
|---|---|---|---|---|
| P1 | ☑ V25 Audio Engine | 🟠 High | 集中管理上下文、包络和混音 | v0.8.0 · 2026-12-14 · 断网输出和清理测试通过 |
| P1 | ☑ V26 声音开关及保存 | 🟢 Low | 延用设置接口 | v0.8.0 · 2026-12-14 · 刷新、静音、清除设置通过 |
| P1 | ☑ V27 按钮及 H 键 | 🔵 Medium | 短鸣、长鸣、失焦 | v0.8.0 · 2026-12-14 · 鼠标、键盘、模拟触屏测试通过 |
| P1 | ☑ V28 空间音效 | 🔵 Medium | 立体声与距离 | v0.8.0 · 2026-12-14 · 换端、近远、居中双声道 RMS 通过 |
| P1 | ☑ V29 车型音效配置 | 🔵 Medium | 按 ID 选择音色 | v0.8.0 · 2026-12-14 · GG1 和 RX-00 合成音色切换通过 |
| P1 | ☑ G14a 风笛和音源考据 | 🔵 Medium | 同型号优先 | 2026-12-14 · v0.8.1 · G14/G14.md 已记录证据及限制 |
| P1 | ☑ G14b＋G14c 风笛制作与安装 | 🔵 Medium | P252 副本 | 2026-12-14 · P253 · sweep、audit、compare 通过 |
| P1 | ☑ V30 GG1 专属鸣笛 | 🔵 Medium | 按 A-200 校调 | 2026-12-14 · v0.8.1 · 156 Hz 合成，两个声源及双声道通过 |
| P1 | ☑ V31 电机、风机及变压器 | 🟠 High | 分层混音 | 2026-12-14 · v0.8.1 · 72 km/h 同速牵引对滑行约 +8 dB，双降弓停驶静音通过 |
| P1 | ☑ V32 内置 GG1 升级 | 🔵 Medium | P253 | 2026-12-14 · v0.8.1 · 内嵌一致、再导入、做旧、曲线、静态回退通过 |
| P1 | ☑ V30a＋V31a 音色及动态范围 | 🔵 Medium | 既有音频图调整 | 2026-12-14 · v0.8.1a · 音频回归及分段 RMS |
| P1 | ☑ V30b GG1 鸣笛参考重制 | 🔵 Medium | 调整音色和包络 | 2026-12-14 · v0.8.1b · 合成，非实录，断网回归见 QA.txt |
| P2 | ☑ V38a Bell 独立车铃 | 🔵 Medium | 单独循环及混音 | 2026-12-14 · v0.8.1a · 键鼠、触屏及静音测试 |
| P1 | ☑ V30c＋V44a GG1 重混及场景回声 | 🔵 Medium | 共用 Web Audio 总线 | 2026-12-14 · v0.8.2 · 见 render_rooms.py 和 QA.txt |
| P1 | ☑ V34 轨缝 D 版与声音阶段收尾 | 🔵 Medium | 已选音色接入与回归 | 2026-12-14 · v0.8.5 |
| P2 | ☑ V33＋V34＋V36＋V37 通用运行声 | 🔵 Medium | 共享音源和运行状态 | 2026-12-14 · v0.8.3 · QA.txt |
| P2 | ☑ V35、V38b 制动及辅助设备声音 | 🔵 Medium | 滑块动作与合成音效 | 2026-12-14 · v0.8.4 · QA.txt |

以下为运动控制及 Phase D 剩余工作。

| Priority | Task | Effort | 推荐理由 |
|---|---|---|---|
| P2 | ☐ V46 实际加速、滑行减速与独立制动操作 | 🟠 High | 区分目标车速与实际车速，按实际速度积分里程，联动轮对、接缝和声音，保留即时预览选项 |
| P4 | ☐ GG1 鸣笛饱满度微调 | 🟢 Low | 现版已接受，后续按试听调整 |
| P3 | ☐ V39 柴油、V40 蒸汽音效 | 🟠 High | 负载与轮相分别设计 |
| P3 | ☐ V41 多车音源 | 🟠 High | 接入 T04 编组，区分机车和车厢 |
| P3 | ☐ V42 Audio LOD | 🔵 Medium | 控制远处音源数量 |
| P4 | ☐ V43 多普勒、V44b 环境底噪与未来隧道混响 | 🔵 Medium | 依赖相对运动和场景 |
| P4 | ☐ V45 通用 Sound Pack Import（可选，低优先级） | 🔵 Medium | 先做单车本地音源映射。暂不开发通用导入器或持久化，非 GG1 音色改进的前置条件 |

### Railway Studio 路线图（v0.4.0 已验收）

| Priority | Task | Effort | 推荐理由 |
|---|---|---|---|
| P1 | ☑ RS02 · v0.2.2 与 Viewer v0.9.5 联动体验验收 | 🟢 Low | 用户确认双向切换体验，设备专项测试范围见第 4 节 |
| P2 | ☑ RS03 · JSON 与 Cycles 对接开发 | 🟠 High | 随 v0.4.0 交付，四份预设往返及同机位投影校准通过 |
| P3 | ☑ RS04 · v0.4 多车型摄影棚开发 | 🔵 Medium | 三车 GLB、独立机位和材质映射，支持 Viewer 车型切换 |
| P1 | ☑ RS03 / RS04 · 版本验收 | 🟢 Low | 用户已确认联动版本，测试覆盖范围见第 4 节 |
| 可选 | ☐ RS01a · GG1 4K 试拍 | 🔵 Medium | 复用现有预设，可与底盘补光和噪点检查合并 |

### GG1 后续候选（母版已冻结）

| Priority | Task | Effort | 推荐理由 | 进度与验证 |
|---|---|---|---|---|
| P2 | ☐ G10 历史涂装变体 | 🔵 Medium | 复用模型和 UV | 后续候选，本轮不含 |
| 暂缓 | ☐ G11 LOD0 优化 | 🔵 Medium | 平衡面数与近景质量 | 后续候选，本轮不含 |
| 暂缓 | ☐ G12 LOD1、LOD2 | 🔵 Medium | 简化几何并检查轮廓 | 后续候选，本轮不含 |

### 长期方向

| Priority | Task | Effort | 推荐理由 | 进度与验证 |
|---|---|---|---|---|
| P4 | ☐ T01 新机车型号结构设计 | 🟠 High | 研究比例和机械布局 | 候选 |
| P4 | ☐ T02 同底盘衍生车型 | 🔵 Medium | 复用机械系统 | 候选 |
| P4 | ☐ T03 Chibi 模型 | 🔵 Medium | 独立调整比例 | 候选 |
| P4 | ☐ T04 多车编组与车钩联动 | 🟠 High | 协调车辆间约束 | 候选 |
| P2 | ☐ T05 Level 3 自动跟轨 | 🟠 High | 曲线采样与车架联动 | V20 已有单车跟轨，另验收更广泛的关节约束及连续轮轨关系 |
| P4 | ☐ T06 多车复杂曲线运动学 | 🔴 Extra High | 同时求解多处铰接约束 | 候选 |
| P4 | ☐ T07 受电弓自动跟随接触网 | 🟠 High | 动态接触高度约束 | 候选 |
| 暂缓 | ☐ T08 Transport Fever 适配 | 🟠 High | 整合动画、LOD 和游戏接口 | 候选 |
| 暂缓 | ☐ T09 Cities: Skylines II 适配 | 🟠 High | 核实资产规范和导入路径 | 候选 |

### 交互约定与验收标准

- V21 所有开关再次点击同一项即可取消。切换 Tab、天气、光照时段、背景或视角时，保持无关开关的选中态和实际效果。逐个验证做旧单层、合成和遮罩，切到其他页更换时段与背景后仍可见，返回后再次点击已选项才退出预览。更新原有切页自动退出测试。
- V23 已修复。旧版局部拼接产生反向曲率，新版由轨道决定车架方向。用户原图为 99bdca7b-48ec-441e-972f-ff471e86a242.webp。
- V22 在平原、山景、森林、沙漠分别切入和退出轨道底部视角，保持原场景、背景与轨道可见性设置，不自动切回摄影棚。允许镜头穿过地形或轨道，无需为避免穿模隐藏背景。与 V20 行驶转弯分开验收。

- V19 按用户指定的双向显示规则，前进时 A 端白色头灯、B 端两盏红色尾标灯点亮，其余熄灭。倒退时两端对调。默认自动，停车沿用所选方向，保留手动控制。验证换向、暂停、重载、车辆切换及手动覆盖。
- GG1 已有 LampA/B 和四个 Marker glass，按局部 X 正负配对。四片标灯玻璃共用材质 8，运行时已按端分离。RX-00 仅发现 LampA/B，使用同一盏灯切换白红。历史灯位考证归 G08。
- V20 已交付。使用「运动 → 左弯起步 → 沿线视角」，72 km/h 下 24 秒完成一轮。方向以 A 端为准，里程切换线路时保持。

### 合并执行建议

保留原编号逐项验收。同优先级的 Viewer 和模型任务可独立排期。单项任务沿用上表的 Effort。

| Priority | Task | Effort | 推荐理由 |
|---|---|---|---|
| P2 | 灰模波纹对照检查 | 🔵 Medium | 可与 Viewer 光照回归合并，仅记录，未排期 |
| P2 | T05 自动跟轨专项 | 🟠 High | 采用 V20 的线路采样，单独验证约束范围 |
| 暂缓 | G11＋G12 LOD0–2 | 🔵 Medium | 共用轮廓和面数检查 |
| P4 | T02＋T03 同车系衍生车与 Chibi | 🔵 Medium | 可复用骨架时合并 |

- 若继续 Studio，可选 RS01a（🔵 Medium），可与底盘补光及暗部噪点检查合并。若转新车型，参考图和轴位研究可合并（🔵 Medium）。T05 单独 🟠 High。G11、G12、T08、T09 暂缓。

- UI 完成后候选 V46（🟠 High）独立完成运动控制设计，实际速度与里程和声音联动一并验收。用户目前仅要求登记。后续 V39、V40、V41 分别 🟠 High。

### 常用铁路声音资料 · 后续车型复用

- [ESU Sound Projects 车型库](https://projects.esu.eu/) · [LokSound 5 北美和澳大利亚](https://projects.esu.eu/projectoverviews/18) · 按车型、地区和动力检索，优先检查 Demo sound and Functions 及项目说明，核对使用范围。
- [Digitrax Sound Depot](https://www.digitrax.com/sound-depot/) · 辅助查找同型号和部件录音。
- 用户提供 S0559-LS5H0DCC-Electric-GG-1-V1-R1.esux。F2 / slot 3，SoundCV9=15，Leslie A200 #2。工程只作参考，非浏览器音频文件。通用导入 V45 仍为低优先级。

### 2026-12-14 · 声音参考与范围

- v0.8.1b 只调整 GG1 Horn，保留 H 短鸣及长按、换端和距离衰减。可用同车型样本研究起音、持续段和尾音。Bell 独立 B 键。无车门动作，不安排 Door Slam。V45 暂缓，独立于 V33 和 V34。
- GG1_Sound_Explorer.html 是独立本地试听工具。Digitrax GG1 两版 SPJ 各 31 段 WAV，同名音频一致。GG1 Horns Recording 0/1 与 K5LA 分开。ESU S0559 默认 CV163=15，Leslie A200 #2。研究用，不将第三方录音直接打包分发。资料 https://www.digitrax.com/sound-depot/gg1-pennsylvania-electric-locomotive/ 和 https://projects.esu.eu/projects/print/S0559 。

## 10. Next Thread Starting Prompt ｜ 新 Thread 开场

> /resume 继续 Railway Simulator。先核对 simulator/v0.3-rolling-stock 和 v0.2.0-mvp（fef0ce8），保护未提交修改。阅读[前期制作](docs/ROADMAP.md#preproduction)、[研究报告](docs/PP01.md)、[渲染对照](docs/PP02-04.md)、[PP02b](docs/PP02b.md)、[七个系统](docs/ARCHITECTURE.md#proposed)和本文件第 4、8、9 节。当前保留 Godot，先报告进度，按用户指定范围继续。代表仓库所有者操作前核实 GitHub 与本地 Git 署名。

以下为 Viewer 与建模恢复入口。

> /resume 继续 Railway Modeling · ALCO RS-1 C&NW #1066。核对 GitHub main 最新 SHA 及 R24 合并记录，保护未提交修改。使用 Railway Modeling Skill，读根状态第 4、9 节和 work/CNW1066_R24/QA/Handoff.md，核对 SHA256SUMS，读 viewer/v097/README.md，恢复 Viewer v0.9.7（R24）和 Studio v0.4.0。核对三车限速及合并记录。保留 cab_dx=0、节点、机械接口、左右侧梯、凸窗、底架和冻结母版。先报告现状，等我指定修改。未经新确认不做 Commit、Push、PR、Merge。
