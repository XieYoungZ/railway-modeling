# Railway · Simulator、建模、Viewer 与 Studio 项目交接

**2026-12-17 · [BB02 桌板地表](docs/play/README.md#ground) · 0.4.4-bb02.1**　每盘可选枫木、草原或沙漠，在 [BB01 枫林环线](docs/play/README.md#baseboards) 上可直接比较。包含玩家已确认的 [H6 画面与配色](docs/play/README.md#settings)和 [UX07 底部零件盒](docs/play/README.md#scenery)。main 源码版，未另发 Release。详见第 4 节。

**2026-12-17 · 铁路沙盘 0.4.0-pp06.1**　[v0.4.0 Alpha 1](https://github.com/XieYoungZ/railway-modeling/releases/tag/simulator/v0.4.0-alpha.1) 已发布。启动进入主页，按沙盘单独存档，所有沙盘共享收藏。[验证摘要](docs/planning/ROADMAP.md#verification) · [UX01 已确认](docs/planning/UX01.md#review) · [UX02 已确认](docs/planning/UX02.md#review) · [UX03 已确认](docs/planning/UX03.md#review) · [UX04 试玩通过](docs/planning/UX04.md#review) · [UI01 已选定原版 03](docs/planning/UI01.md#review) · [UI02 试玩通过](docs/planning/UI02.md#system)

2026-12-15 · RS-1 Phase 1 正式母版 P1 已归档，模型 R12 / Viewer v0.9.7（R24） / GG1 P253 Master / Railway Modeling v1.4 / Railway Studio v0.4.0（RS03 与 RS04 已获用户确认）

**Phase 2 候选 · 2026-12-15**　[RS-1 R24](work/CNW1066_R24/README.md) 已完成 01–07，用户反馈没有问题，已接入 v0.9.7，未另行冻结 P2。恢复入口见第 4 节。

## 1. Project Overview ｜ 项目概览

Railway Simulator（Godot）是主游戏，目标是从桌面扩展到房间的数字 N Gauge 微缩铁路沙盘。以固定规格轨件拼装、自由运行和观赏为主。Railway Viewer（Three.js）用于建模期间检查车辆和材质。Railway Studio 保留 Blender 产品摄影功能，暂缓新增开发。

## 2. Current Version ｜ 版本基线

| 项目 | 当前版本 | 识别方式 |
|---|---|---|
| Railway Simulator 主线 | 0.4.4-bb02.1 · 三种地表、可扩展桌板、枫林环线、画面设置、深浅配色、底部零件盒 | [BB02 操作](docs/play/README.md#ground) · main 源码版 |
| Railway Simulator 公开版 | 0.4.0-pp06.1 · 主页、多存档、首盒、零件收藏和单车仓库 | [PP06 操作](https://github.com/XieYoungZ/railway-modeling/blob/7ca08ab822069bbc4556ebed68652cb71b45729a/docs/play/README.md) · v0.4.0 Alpha 1 |
| Railway Simulator 回退点 | 0.3.2-ui02.1 · 掌上 DCC、底栏、托盘和首盒试车 | `5a7f4fe` · 玩家已确认 |
| Railway Simulator 首盒回退点 | v0.2.0-mvp | M1-PC 16 节，1:160 换算、1.435 m 轨距，RS-1 遥控行车、音效与本地单存档。 |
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

- [x] 2026-12-16 · [自由铺轨、通用轨道网络与零件栏](docs/play/README.md)已接入工坊，支持双规格、旋转、吸附、移动、收回、拆除、撤销和存读。
- [x] 2026-12-16 · [PP01 竞品研究](docs/planning/PP01.md)、[架构决策](docs/development/ARCHITECTURE.md#proposed)和[PP02b.2 Windows 四组对照](docs/planning/ROADMAP.md#verification)完成。
- [x] 2026-12-16 · [首盒](docs/planning/ROADMAP.md#first-layout)完成实际行车、M1-PC 套装、旋钮遥控、通用音效、存档恢复及[单机限界检查](docs/reference/FL06.md)。GD01–04 与 RE01–04 记录见第 9 节。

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

### BB02 · 枫木、草原与沙漠 Checkpoint · 2026-12-17

- 在「新游戏」「建造 → 桌板」与「菜单 → 沙盘管理 → 地表」点选，整张沙盘独立保存。行车时保留列车位置与速度、镜头和景物。接板后图案跨缝延续，保留外缘木框。加载列表缩略图与文字反映地表。
- [实现](docs/development/ARCHITECTURE.md#ground)共用板体材质和轨面高度。枫木保留先前的主档格式。草原与沙漠使用 `bb02-ground.1`，切回枫木后旧版仍可能因备份含新地表而只读。回退需[先备份并恢复整个目录](docs/play/README.md#save)。地表独立于建造撤销记录，暂不支持局部涂绘或地形起伏。
- [验证摘要](docs/planning/ROADMAP.md#verification)记录平台、相机、读档和行车检查。上一试玩版为 0.4.3-bb01.1，Git 基线 `7ca08ab` 为 PP06。UX07 至 BB02 作为一批提交至 main，公开下载继续使用 Alpha 1。玩家试玩、Windows 实机和 Defender 待验。后续见[路线图 VS01](docs/planning/ROADMAP.md#preproduction)。

### BB01 · 可扩展桌板与枫林环线 Checkpoint · 2026-12-17

- 从「建造 → 桌板」或「菜单 → 沙盘管理 → 桌板」进入。每块 242 × 132 m，暂定每盘最多 16 块。允许跨缝铺轨和摆景，初始板、被占用的板和拆掉会切断连接的板受保护。行车中可接板、拆空板、撤销和重做。
- 原坐标不变。旧档按原点单板恢复，多板写入 `layout.boards` 和 `bb01-boards.1`。已修正桌板键类型导致的存档失败，保存全景偏好 `view.fit_all`，读档时按实际窗口重新取景。H6 及更早版本无法加载多板，回退请使用[升级前备份](docs/play/README.md#save)。桌板页与普通沙盘共用网页保存状态，等「写入中」消失再刷新或关闭。
- M1-PC 仍为默认。新游戏另有创意模式的「枫林环线」，每次从 `simulator/assets/maple_loop.json` 创建独立副本。五块板、54 节轨道、261 件景物，RS-1 已在车站等候。模板不含玩家存档。
- [验证摘要](docs/planning/ROADMAP.md#verification)记录了接缝、行车、存档、示例和五种窗口的检查。玩家试玩、Windows 实机与 Defender 待验。上一试玩版为 0.4.2-h6.1，Git 基线 `7ca08ab` 为 PP06。UX07、H6、BB01 留在本地工作区，未提交、未推送、未发版。下一项见[路线图 BB02](docs/planning/ROADMAP.md#preproduction)。

### H6 · 设备画面设置和浅色界面 Checkpoint · 2026-12-17

- 按玩家要求仅改变配色，沿用掌上 DCC 的布局和操作。深色仍为默认，浅色使用暖白与浅灰。主页和盘内菜单共用同一设置面板，打开时暂停，关闭后恢复。
- [画面偏好](docs/development/ARCHITECTURE.md#display)与玩家资料及单盘存档分离。桌面支持三档画质、全屏、窗口尺寸和垂直同步。网页提供三档画质和 3D 渲染比例。超时或取消会还原显示。
- [检查摘要](docs/planning/ROADMAP.md#verification)涵盖实际窗口和网页持久化。Windows 实机、Defender、垂直同步实效和玩家配色反馈待验。本轮未提交、未推送、未发版。上一版试玩包为 0.4.1-ux07.1，Git 基线 `7ca08ab` 仍为 PP06，不能用它单独回退到 UX07。后续按[路线图](docs/planning/ROADMAP.md#preproduction)推进 BB01。

### UX07a–d · 底部零件盒 Checkpoint · 2026-12-17

- 采用玩家选定的底部零件盒，沿用掌上 DCC。轨道与建筑景物共用选择、移动、复制和连续摆放。选中可换直轨才出现换轨操作，右击取消，右拖平移。整盘操作移至「菜单 → 沙盘管理」。
- 站房、两层住宅、雪松、路灯和木栅栏暂供创意模式布景。套装仍可领取两节 S124PC 和一张长椅。新景物保存时写入 `ux07-scenery.1`，Alpha 1 无法打开此类沙盘。[回退前先备份整个存档目录](docs/play/README.md#save)。
- [验证记录](docs/planning/ROADMAP.md#verification)包含五种窗口、闭环、行车、布景和浏览器持久化。本轮基于 `7ca08ab` 在本地开发，未推送、未发版。Windows 实机、Defender 和玩家手感待验。下轮建议先做 H6 全局画面设置，UX07e 搜索与 UX07f 批量编辑分开安排。

### REL01 · 首个多沙盘 Alpha 发布 Checkpoint · 2026-12-17

- XieYoungZ 已将 PP06 合入公开 main。发行标签 `simulator/v0.4.0-alpha.1` 指向 `e0e2156`。可从[仓库首页](README.md)或[预发布页](https://github.com/XieYoungZ/railway-modeling/releases/tag/simulator/v0.4.0-alpha.1)下载 Windows 与离线网页版本。UI02 回退点为 `5a7f4fe`。
- GitHub 附件上传返回 401。独立下载标签 `downloads/simulator-v0.4.0-alpha.1` 指向 `576e975`，仅保留游戏包和 SHA-256。两个公开链接已回读。未调整仓库可见性。Windows 实机和 Defender 待验。
- 下一项建议先做 H6 画面设置，再做模块桌板和地表主题。[阶段顺序](docs/planning/ROADMAP.md#preproduction)包含车辆通用化、GG1、棚车及编组。

### PP06a–c · 主页、共享收藏与多沙盘 Checkpoint · 2026-12-17

- 先用 XieYoungZ 提交并推送已验收的 UI02，已确认远端 main 为 [5a7f4fe](https://github.com/XieYoungZ/railway-modeling/commit/5a7f4fe77498f26c138972802f62ae85f664561c)。这是 PP06 开发前的回退点。
- 游戏入口改为 [railway.tscn](simulator/scenes/railway.tscn)。主页沿用掌上 DCC 风格，主图取自自有 R24 模型的 Blender 渲染。玩家可取用共享套装、选择起始布局与玩法、查看 33 种轨件和游戏赠车。选择 RS-1 后可直接选盘。新建 M1-PC 只铺轨，玩家亲手放车。
- [存档规则](docs/development/ARCHITECTURE.md#profile)采用共享资料和独立命名沙盘。首盒领取后取消建盘也可保留。返回主页前确认保存，异常时保留原盘或只读查看。既有工坊存档从加载列表进入。回退前先备份整个存档目录。
- [测试摘要](docs/planning/ROADMAP.md#verification)记录存档、真实输入、导出和平台限制。发行包与源码分开存放。当前每盘可用一台 RS-1，暂不含复制、删除、跨设备同步、开箱动画或自定义编组。

### UI02 · 掌上 DCC 首批接入 Checkpoint · 2026-12-17

- 玩家选定第二轮 03「掌上 DCC」原版，取消混搭。保留 UX01–UX04 的 R1–R12。[控件说明](docs/planning/UI02.md#system)与[玩家指南](docs/play/README.md#handset)已同步。
- 当前工坊已接入旋钮、实速与设定、独立启停和换向保护。手柄可拖动、固定和收起。同步调整底栏、菜单、视角、零件和车辆托盘。空桌可选一键试车，沿用工坊的铺轨与上轨校验。保留手动放车、单工作档与旧场景。正式主页、收藏流程和开箱动画未接入。
- [验证摘要](docs/planning/ROADMAP.md#verification)记录实测与平台限制。试玩包独立交付，仓库仅保留源码、素材和操作说明。Windows 使用原版导出模板和独立 PCK，本轮未签名，尚未在 Windows 或 Defender 验证。
- 上一行车基线 `6442608`。本轮更新 main，未发布 Release。玩家已确认「掌上 DCC」首版试玩通过。下一项为 PP06a 收藏与多存档，尚未开始。

### UI01 · 两套组合试用 Checkpoint · 2026-12-17

- 玩家偏好第二轮 03 的控制器、01 的摄影风格、04 的图标。按此搭配制作「摄影与旋钮」，与「摄影与制图」对照。两套共用模型工坊收藏，仍待选择。[说明与试用路径](docs/planning/UI01.md#review)。
- 随对话交付 `Railway_UI01_Mix.html`。工程副本渲染 300 帧环线用于调速和倒车演示，其余三个机位为静帧。Chromium 离线检查两套方案的调速、停车换向、固定读数、试铺两节、撤销重做与收藏跳转。试铺限制在环内两个固定位置。
- 正式游戏与存档未改，Git 基线 `6442608`。上一批可回看 `Railway_UI01_R2.html`。未进入 UI02。

### UI01 · 第二轮界面研究 Checkpoint · 2026-12-17

- 玩家认为首轮完成度不足，尚未定稿。[研究记录](docs/planning/UI01_RESEARCH.md)按 23 款游戏的公开截图、手册与开发资料区分外部证据和设计判断。UX01–UX04 的 R1–R12 保留。
- [第二轮试选](docs/planning/UI01.md#review)随对话交付 `Railway_UI01_R2.html`，含沿线摄影、线路制图、掌上 DCC 和模型工坊。站台为工程副本内的概念场景，界面叠加在 Godot 静帧上。Chromium 离线验证四款调速读数、停车换向、固定、切工具、机位与隐藏。1024 × 604 下，常驻控件外接矩形并集从首轮约 16.4%–18.2% 变为 11.4%–14.7%，不用于审美评分。
- 仅改本地评审文档。Git 基线 `6442608`、Godot 行车、存档均不变。视觉对照回看 `Railway_UI01.html`，完整操作流程回看 `Railway_UX04.html`。待玩家选择后再按[路线图](docs/planning/ROADMAP.md#ux)进入 UI02。

### UI01 · 首轮视觉方向 Checkpoint · 2026-12-17

- [UX04 已通过 R10–R12](docs/planning/UX04.md#review)。保留底栏与上拉面板、首车遥控器、图钉固定和键盘目标提示。UX01–UX04 的操作决定均已确认。
- [UI01 视觉试选](docs/planning/UI01.md#review)以相同的 RS-1 和 M1-PC 实机静帧比较模型图录、蓝色电源盒、夜行调度和松绿手柄。随对话交付 `Railway_UI01.html`，检查了机位、控件、库存与单位显示。包括原创山林盒面草图。首轮已归档。
- 原型仅作视觉评审。Godot、存档和 Git 基线不变。回到操作验证仍可用 `Railway_UX04.html`。后续 UI02、正式包装与开箱演出见[设计顺序](docs/planning/ROADMAP.md#ux)。

### UX04 · 灰阶交互原型 Checkpoint · 2026-12-17

- 基线为 `main` 的 `6442608`，Godot 仍为 0.3.1 单档工坊，行为与存档不变。独立原型 `Railway_UX04.html` 随本轮对话交付，不随源码发布。回到现版直接使用[原工坊](docs/play/README.md)。
- [UX01 已确认 R1–R3](docs/planning/UX01.md#review)。沿用 B + C，主页可直达仓库，车辆与行车各有入口，同时只开一个临时面板，固定遥控器可独立保留。
- [UX02 已确认 R4–R6](docs/planning/UX02.md#review)。右击按情境开菜单或取消，右拖平移。点车接管键盘，跟车只动镜头。隐藏时保持行车和镜头操作，恢复时复查预览。
- [UX03 已确认 R7–R9](docs/planning/UX03.md#review)。首盘预选已铺好的 M1-PC 和套装。RS-1 由游戏另赠，玩家自己放车和发车。主页预告行车状态，进盘后恢复，离开期间不推进。
- [UX04 试玩与验证记录](docs/planning/UX04.md#checks)覆盖首次开箱、换盘、续玩、独立线路施工和保存重试。已修正右键续铺端口、缺件误放、隐藏时原车消失、固定遥控器接管和拖车时桌面位移。仅验证浏览器原型，双车与故障示例不代表主线功能。
- 玩家已试用通过。视觉方向、原创盒面和可跳过的开箱动画等后续安排统一见[设计顺序](docs/planning/ROADMAP.md#ux)。

### 第三轮 · 0.3.1 主线验收 Checkpoint · 2026-12-17

- 在 `main` 整合 AU01、PP05e-1 和 PP05e-2，前一基线为 `a1144a3`。仅更新源码、配套资源和文档，试玩包和临时检查留在仓库外。本次不创建 Release。
- [整版验收](docs/planning/ROADMAP.md#verification)覆盖音效、上轨、尽头停车、换向与恢复。保留提前制动、到端停稳的手感。Windows 实机与 Defender 检测仍待核实。回退旧版请恢复升级前的存档备份。
- 这一阶段保留原启动入口和存档结构。后续 UI/UX 顺序以 [UX01](docs/planning/ROADMAP.md#ux) 为准。

### 第二轮 · PP05e-2 Checkpoint · 2026-12-17

- 已实现单台 RS-1 在独立线路上双向行驶。按行驶端车钩余量提前减速，到端立即保存，保留调速器设定。按 F 换向后由玩家重新发车。闭环连续绕行，断口不跨接。
- [Session](simulator/scripts/construction/session.gd) 统一推进锚点和有向里程，车辆、轮轴和跟车镜头读取同一位置。音效读取实际速度。制动使用 6 m/s² 的简化保护，按当前余量重算，v3 结构不变。回退到第一轮前请恢复升级前的整个存档目录。
- [验证摘要](docs/planning/ROADMAP.md#verification)记录了会话、场景、交互及导出结果。

### 第一轮 · AU01 与 PP05e-1 Checkpoint · 2026-12-17

- AU01 已移除逐轴过缝求解与八个接缝音样。四路 PCM 包含柴油机、连续轮轨、减速摩擦和鸣笛。以平滑速度差调节加减速音色，保留距离衰减、声像与静音。
- PP05e-1 新增 RS-1 车卡与「车辆」页。按鼠标投影选择轨道和车体中心，F 翻转，两端各自按实际车钩偏移判断余量。移动预览保留原锚点，停止后可改放或收回。车头朝向随 v3 入口保存，行车换向独立。正式车辆仓库和编组仍在后续计划内。
- [玩家操作卡](docs/play/controls.txt)和[验证摘要](docs/planning/ROADMAP.md#verification)已更新。Linux Godot、Web 与 Windows 包内资源回读通过。Windows 实机运行与 Defender 检测待验。回退至 `a1144a3` 前请备份进度，旧版无法读取停在开放线上的车辆。

### 下载与文档整理 Checkpoint · 2026-12-16

- [首页](README.md)面向玩家，提供完整源码 ZIP、Python 资源准备、Godot 4.7.2 导入和首次发车流程。按用户选择仅更新 main，不发布新版本。旧版 Releases 不包含当前工坊。
- [文档目录](docs/README.md)按[游玩](docs/play/README.md)、[规划](docs/planning/README.md)、[开发](docs/development/README.md)与[参考](docs/reference/README.md)分组。Simulator 的任务顺序与验证摘要由路线图维护，原第 9 节的建模和工具清单移至[配套任务](docs/planning/BACKLOG.md)。
- 工坊基线为合并提交 `e7b1dcd`，游戏、模型和存档格式不变。Windows 打包脚本改从 `docs/play/PP05cd.txt` 读取操作卡，包内文件名不变。历史工具仍沿用 [ARCHIVE.md](docs/ARCHIVE.md) 入口。

### PP05c / PP05d 与仓库整理 Checkpoint · 2026-12-16

- 以工坊提交 `5fa1417` 为主线内容，原首盒保留在 `v0.2.0-mvp`（`fef0ce8`）。日常迭代在 `main` 继续。用户说“更新 GitHub”时提交并推送本轮相关改动，再核对远端。本次不发版。清理前的历史测试、旧版 Viewer 与恢复位置见[归档索引](docs/ARCHIVE.md)。
- 新玩家直接进入创意空桌，旧档恢复已有沙盘。首盒为可选的 16 节模板。33 种固定轨件共用真实端口和双单位规格。移动时保留实例 ID，两端重连一次撤销。套装按本盘计算余量，缺件时保留原布局。见[操作卡](docs/play/controls.txt)。
- 工坊仍用 Compatibility 和单台 RS-1。v3 的 network.json 保存单张沙盘，player_profile.json 保存共享收藏。兼容原首盒和 v2 工坊，保留原文件。单文件 Web 在浏览器写入完成后才确认手动保存。
- [验证摘要](docs/planning/ROADMAP.md#verification)保留首盒、渲染、轨道网络、工坊和平台测试结论。删除独立性能测试、采样程序及旧日志后，从暂存源码重新导入 Godot 并导出 Win64 和 Web。包内资源在 Linux 回读。Windows 本版运行与 Defender 检测待确认。
- 已确认下一阶段采用 [DCC 式独立控车](docs/planning/GDD.md#driving)。先把声音简化到通用轮轨声和加减速变化，再做从仓库拖车上轨、让列车随道岔行驶。当前版本仍有逐轴接缝声。主页、多存档、车辆仓库、整列编组与多车控制为计划项。
- 历史基线和当时的决策可查阅[清理前的交接记录](https://github.com/XieYoungZ/railway-modeling/blob/49b4f518037feb613f70581b08e9337ec6370df3/Railway_PROJECT_STATUS.md)。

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

本地分支 studio/rs02-interactive，基线 939e1f0。[联动版单文件](docs/ARCHIVE.md#viewer-095) 顶栏的 Studio 按钮进入 GG1 P252 摄影棚，左上角「返回 Viewer」恢复原场景。Viewer 内的「环境 → 摄影棚」继续用于当前车辆实时展示。首次进入时创建独立 iframe，保留两边的 WebGL 上下文，切换期间暂停 Viewer 里程和音频。鸣笛、铃声停止。仅在同页往返时保留 Studio 参数。Viewer 车型、涂装和运动姿态不传入 Studio。

两次构建逐字节一致。三车 GLB 和独立 Studio HTML 的内嵌内容已核对。Chromium 156 软件渲染通过 test094.py、route094.py、联动往返与内嵌 PDF 下载。原几何采样 69,156 次。见 [构建与操作](https://github.com/XieYoungZ/railway-modeling/blob/v0.2.0-mvp/viewer/linked/README.md) 和 [QA](https://github.com/XieYoungZ/railway-modeling/blob/v0.2.0-mvp/viewer/linked/QA.txt)。用户已确认联动体验并同意合入 main。用户设备的显存、听感及联动版高分辨率导出仍未单独验证。可回退独立 Viewer v0.9.4 和 Studio v0.2.2。未改母版，未开始 RS03、RS04 或 RS-1 Phase 2。本次合入范围包含 AGENTS.md 的 Cloud Preview 与离线 HTML 双交付约定。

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

游戏优先做可长时间观赏的精致微缩模型，先用通用火车音效。美式货运与日式城市分阶段制作，经营模式远期可选。详见[游戏设计](docs/planning/GDD.md)。

已选背景为分层 3D，以精致微缩沙盘为基础，尽可能共用写实和风格化资产。做旧采用主滑块加高级参数，灯光用四个时段，接触网简化可开关。目标 LOD0 约 75,000 面，非硬限制。优先真实比例、车钩、底盘和可编辑性。

## 7. Important Files & Dependencies ｜ 重要文件

主游戏入口为[设计稿](docs/planning/GDD.md)、[PP03 架构](docs/development/ARCHITECTURE.md#proposed)、[开发路线图](docs/planning/ROADMAP.md)与[当前工程说明](simulator/README.md)。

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

[PP05e-2](docs/play/README.md#driving)仅提供一台 RS-1。小半径弯道按中心线估算余量，允许车钩侧向外摆。第一轮程序无法正常读取开放线运行中的主档或备份。改动轨件前请先停车收车。放车按车钩间距检查线路长度，尚无多车碰撞和动态限界检查。PP06 可分别保存多盘，每盘仍只支持一台赠车。

GD04 仅演示轮对相对运动。FL01 与首盒均使用固定轨道。首盒仅支持 RS-1 配方闭环，复轨和供电为外观件，速度即时切换。R24 单机 R315 已做几何检查，额外穿模细节暂缓。GG1 上轨、任意布局、牵引与多车尚未接入。Web 存档依赖浏览器本地存储，清理数据或更换地址可能无法读取。

2026-12-16 · 用户截图显示 Defender 检测并移除了 GD03 的 RailwaySimulator_Win64.zip，检测名 Trojan:Script/Sabsik.FL.A!ml。原因待查，GD04 无独立安全结论。此前的功能验收、哈希核对和内嵌包回读均不能证明安全。分发复核见 [Roadmap](docs/planning/ROADMAP.md)。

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

- [Simulator 开发顺序和验收场景](docs/planning/ROADMAP.md#preproduction)已列出 REL01、H6 画面设置、BB01–02、VS01–03、编组与道岔。另见[底部零件盒和批量编辑](docs/planning/ROADMAP.md#ux)。已完成的验证见[测试摘要](docs/planning/ROADMAP.md#verification)。
- [建模、Viewer 与 Studio 任务清单](docs/planning/BACKLOG.md)保留既有编号、完成记录、更新规则和暂缓项。修改对应产品时在原表更新。

## 10. Next Thread Starting Prompt ｜ 新 Thread 开场

> /resume 继续 Railway Simulator。读第 2、4、6、8、9 节和[近期计划](docs/planning/ROADMAP.md#preproduction)，先核对工作区与 main。main 的 BB02（0.4.4-bb02.1）已接入枫木、草原与沙漠，包含 BB01 可扩展桌板与枫林环线、H6 画面与配色、UX07 底部零件盒，基于 7ca08ab。公开版为 v0.4.0 Alpha 1（PP06）。先报告状态，再按用户指定范围继续。玩家选择 B + C，已确认 UX01–UX04 的 R1–R12。[UI01](docs/planning/UI01.md#review)选定第二轮 03「掌上 DCC」原版，[UI02](docs/planning/UI02.md#system)首批控件已通过玩家试玩。GitHub 写操作核实账号与提交署名均为 XieYoungZ。
