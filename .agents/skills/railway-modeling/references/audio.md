# Railway Viewer 通用音效库

先读最新独立 Railway_PROJECT_STATUS.md 的版本和重要文件，打开对应 RailwayViewer 源码包，核对 README、ARCHITECTURE、QA 和 recordings/README.md。以下接口始于 v0.8.3。调整现有 Viewer 时保持旧版和模型母版不变。无需从旧 HTML 反编译或让用户重传录音。

## 当前声音基线 · v0.8.5

用户选定轨缝试听 D，GG1 声音阶段收尾。以后优先复用最新 Viewer 的 src/rail.js、src/railBank.js 及 recordings/，不主动重调。V46 属于独立运动控制。下文 v0.8.3b 的 64 ms 六切片仅用于旧版对照与能量标定。

- D 是两段小田急公有领域录音中八个单次撞击叠加合成低频共振和金属余响，每个 24 kHz 单声道 4800 帧。它是通用轨缝素材，不代表 GG1 实录。重建时保留原来的 CC0 参考和两份 OGG，核对出处、哈希及输出。
- 使用模型实际轴位与每轴重音，禁止将原车成对节奏重复嵌入单击。先隔离轨缝等响对照，再以整车混音复核 72 km/h、12 m、36 m、无缝、自定义、倒车和暂停。只换接缝时对比其他声库字节和原有时间调度。保留独立 Lab 作音色参考。

## 新车型接入

1. 按当前 Viewer 的车辆注册与绑定流程核对车辆 ID、Body 局部坐标、米制轴位和车型配置。src/audioProfiles.js 的 profiles 以车辆 ID 为键。src/audio.js 中 trainAudio.bind 连接已注册的动态车辆。静态 GLB 没有这些控制。当前 makeRig 仍有十轴校验，其他轴式要另行适配机械绑定。未配鸣笛的车辆先检查界面和触发路径，不能直接假定支持无动力编组。
2. 通用层直接复用 src/rail.js 和 src/railBank.js。新车可在车辆 JSON 填 axleOffsets 数组，每根车轴一个沿局部 +X 的有符号轴位，以车体原点为零，单位米。优先从直线姿态实测并核对轴数和轮距。旧式对称车使用 drivers 和 pilotPivot + pilots 后镜像。不得沿用 GG1 的十轴布局给其他车型。
3. 可在车型 profile 加 rail 对象，例 `rail: {roll:1, joint:1, curve:1, wind:1}`，均为增益倍率，默认 1。v0.8.3a 起音频设置的 spacing 默认为 36 m，保留 12 m。36 m 预设的单次撞击增益提高约 6 dB，72 km/h 时每 1.8 秒一组，按速度变化。这是听感预设。用 render_joints.py 对照。无缝模式只关闭规律撞击。不要按车轮分别触发左右两次。
4. 动力和专属层单独配置。GG1 的 gg1Drive 仅适合对应电力配置，柴油、蒸汽和多车辆分别看 V39–41。鸣笛优先同车型，不限车号，找不到可用录音再合成并标注。参考来源包含 Freesound、Digitrax Sound Depot 和 ESU。逐项核对许可与可分发范围，记录来源、作者、处理方法和校验值。不得把试听权当作分发许可。保持背景克制，避免盖住鸣笛和牵引变化。复用现有空间衰减、环境回声和总静音。

## 调音与验证

从 v0.8.3b 起，保留 36 m、12 m 和无缝预设，另有自定义间距 5–200 m，步长 0.5 m，customGap 独立保存。轨缝声要清脆、有强弱，避免每轴等响。保留实际轴位时序，按升序轴位在 profile.rail.accents 填入各轴相对响度倍率。十轴默认强调中间两对，其他轴式要按实听调整。make_rail.py 的撞击片段长 64 ms。交付源码须包含 src/template.html，从解压目录重建并核对 HTML 哈希。

- V33 速度控制滚动层。V34 按有符号里程、轴位和音频时钟安排接缝，检查前进、倒退、跨零、暂停、快速换向和整段跳转。V36 使用实际线路曲率或摄影棚转向与速度，V37 使用速度插值。核对 UI 音量与设置保存。预设与合成音色不能标为实录。
- 原始 CC0 接缝声和授权记录在 recordings/。需要重建才运行 python make_rail.py，依赖 FFmpeg、NumPy 和 SciPy。正常构建用 npm ci 和 node src/pack.cjs。检查输出 HTML、两份 GLB、脚本和源文件，交付包应可离线运行。
- 执行 node test_crossings.mjs。设置 CHROME 指向 Chromium，运行 python render_rail.py、python verify_rail.py、python verify_drive.py、python verify_audio.py。检查实际输出波形、远近、切车和声部隔离，用 window.rx.audio().rolling 查看状态。新车型追加该车的轴位和验收用例。更新独立项目 MD，标明哪些结论来自自动化、哪些待实听。

## v0.8.4 · 动作声音

- src/actions.js 提供合成收力、制动、停车排气、牵引起音、空压机和受电弓声音。只有用户调速及升降弓从 viewer.js 传入 audio.action(id, before, after)。不从导入、换车、复位或暂停推断刹车。电力车核对 profile.traction、受电弓位置和速度单位。非电力车应沿用通用制动，另按动力类型设计专属动作。
- GG1 在自动模式用滑块 0 → 36 → 88 → 80 → 28 → 0，检查两次牵引、一次轻收力、明显制动、一次停车排气以及留弓停车后补气。降双弓时停泵，辅助音量管空压机及受电弓，制动音量管摩擦与排气。音源采用程序合成，触发阈值与压缩机计时是试听预设。
- 用 python render_actions.py 离线渲染 GG1_Actions_084.wav。另跑 verify_drive.py、verify_rail.py、verify_audio.py。V46 定义未来实际加减速和独立制动操作，当前仍瞬时改速。接入 V46 时改用实际速度、加速度与制动状态，保留瞬时预览并避免重复触发。
