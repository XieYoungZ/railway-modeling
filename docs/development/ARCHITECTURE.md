# Railway 工程结构

[文档索引](../README.md) · [设计验证](../planning/ROADMAP.md#verification) · [运行与验证](../../simulator/README.md) · [资产规范](ASSET_STANDARDS.md)

<a id="proposed"></a>
## Railway Simulator · 七个系统

**PP03 采用七个职责边界，共用一份运行中的沙盘。** M1-PC 是开箱模板。第一次铺轨以后，玩家保存的实例、连接和车辆决定下次打开的世界。建造、开车和观赏切换输入工具及视角，沙盘一直存在。

Godot 4.7.2 继续负责场景树、输入、绘制、音频和平台导出。布局、建造规则和运行计算优先用可单独测试的 GDScript 数据对象。主场景组装依赖，持有当前会话和物理时钟。先在单线程的物理步边界提交编辑，避免界面、运行和自动保存各自改写同一份数据。[PP03 验证](../planning/ROADMAP.md#verification)覆盖等长换轨与跨进程读档。[工坊](../play/README.md)已把等长换轨、多种景物和独立存档接进正式场景。

| 系统 | 子系统 | 谁能改什么 |
|---|---|---|
| Asset Library · 资产库 | Rolling Stock、Track、Infrastructure、Building、Scenery | 提供只读的车辆、轨道、设施、建筑与景物规格。维护资产版本、模型引用、几何、端口及套装清单。 |
| Layout System · 沙盘系统 | Baseboard、Object Placement、Track Network、Inventory | 持有本盘底板、摆放实例、外部连接和手工覆盖。库存查询读取玩家共享持有量，结合当前沙盘实例推导本盘已用及可用数量。 |
| Construction System · 建造系统 | Preview、Snapping、Validation、Undo / Redo | 生成临时预览、定位吸附口、给出缺件及阻塞原因。复核后提交一次布局变更，维护当次会话的编辑历史。 |
| Simulation · 模拟系统 | Train、Coupling、Traction、Routing、Signalling | 持有车辆实例、编组、方向、沿轨位置、运行时道岔状态和路径锁定。提供占用查询，按固定时间步推进车辆。 |
| Presentation · 表现系统 | Rendering、Audio、Camera、Environment | 把实例和运行快照变成模型、声源、镜头和环境。视距、静音、景深和主题只影响表现。 |
| Interface · 操作界面 | Home、Controller、Builder、Collection | 主页选择新游戏、加载游戏与收藏。盘内 Parts 复用同一目录，遥控器向选定编组发送意图。 |
| Persistence · 数据持久化 | Player Profile、Save / Load、Blueprint、Sharing | 分开持久化玩家资料和各个沙盘。沙盘保存同一时刻的布局与运行状态。校验和迁移通过后才切换会话。 |

<a id="baseboards"></a>
### 桌板与初始布局 · BB01

[Baseboards](../../simulator/scripts/construction/baseboards.gd) 以整数网格定位桌板，格心在世界 XZ 平面上的位置为 `(242 × x, 132 × z)`。原点固定。只允许共边连通的 1–16 块。多板布局使用 `layout.boards` 坐标对数组。枫木多板的内容版本是 `bb01-boards.1`。缺少该字段的旧档隐式使用一块原点板。枫木沙盘收回最后一块扩展后，写入兼容单板的内容版本。

- [Layout](../../simulator/scripts/construction/layout.gd) 对所有待放的实际轮廓检查缺板区域。直线道床、旋转景物、弯轨扇环、复轨器斜面、馈线插口分别校验。接缝上不增加轨道连接。运行路径仍只由真实轨件及其接头决定。
- [桌板工具](../../simulator/scripts/ui/board_editor.gd) 将俯视图与真实板面投影对齐，调用 Session 的预览、提交和历史接口。先校验连通性，再以候选板形重新编译现有布局，禁止拆除被任何物件使用的板。重铺和清空只替换桌面内容。
- [工坊](../../simulator/scripts/core/workshop.gd) 在板形变化时更新板体，保留列车沿轨位置。全景按投影后外廓、可用窗口和工具栏位置取景。多板的 `view.fit_all` 允许重开时重新取景，临时俯视编辑器不会改写玩家视角。
- [枫林环线](../../simulator/assets/maple_loop.json) 只含板形、轨件、连接和景物。新建时按普通布局校验，单独生成机车和盘名。存档持有可编辑副本，后续读档不依赖蓝图。

<a id="ground"></a>
### 桌板地表 · BB02

- [Session](../../simulator/scripts/construction/session.gd) 单独保存整盘的 `ground`。新建、导入旧盘默认 `maple`。枫木省略该键，按板形和景物决定最低兼容版本。草原 `grass` 与沙漠 `desert` 使用 `bb02-ground.1`，旧读档器会提示版本较新。主档切回枫木时，旧版仍可能因备份含新版内容而只读。玩家收藏和显示设置没有地表字段。
- [桌板几何](../../simulator/scripts/railway/pc_track.gd) 在顶面顶点编码四个方向的外缘距离，内缝沿用原 UV。共边不生成双木框。侧壁、底面和轮廓窄边保留枫木。[地表材质](../../simulator/shaders/ash.gdshader) 用世界 XZ 取样，按屏幕投影过滤近景纹理。地表切换只更新当前盘的材质参数，不重建网格，不改变拾取平面和轨面高度。
- [地表色样](../../simulator/scripts/ui/ground_style.gd)供新游戏、桌板、沙盘管理和存档预览共用。工坊更换地表后走普通保存流程，不改变操作历史、手中零件、列车锚点和镜头。地表与初始布局独立，枫林环线可配任意地表。

<a id="display"></a>
### 设备画面偏好 · H6

[主场景](../../simulator/scripts/core/railway.gd)启动时读取 [display_preferences.gd](../../simulator/scripts/core/display_preferences.gd) 管理的 `user://display_settings.json`。文件损坏时使用默认值。写入先在同目录验证临时文件，再重命名。网页复用已有的浏览器持久化队列。资料与沙盘文件不含设备选项。

- [display_settings.gd](../../simulator/scripts/ui/display_settings.gd) 同时服务主页和工坊。打开时记录实际窗口并暂停原场景。切换主题通过 [dcc_style.gd](../../simulator/scripts/ui/dcc_style.gd) 和控件重绘即时预览。单独换色不调用渲染或窗口切换接口。
- 窗口模式或尺寸变化时先试用，再按单调时钟倒计时 15 秒。确认后记录实际尺寸。取消、超时或保存失败时还原显示和配色。全屏使用桌面尺寸，保留窗口尺寸供切回使用。
- 桌面画质由 MSAA、平行光阴影贴图和 3D 超采样控制。精细档最高 125%，额外采样受长边 4096 和总像素预算限制。网页调节 MSAA 和阴影，并独立设置 3D 渲染比例。两端都保持原有 2D 输入坐标与文字绘制分辨率。

<a id="profile"></a>
### 玩家资料和沙盘存档 · PP06

共享范围为同一份本地玩家资料下的所有沙盘。主场景加载一次玩家资料，主页、收藏册和建造工具查询相同的持有数量。切换沙盘只替换当前布局和仿真会话。详见[双存档示例](../planning/GDD.md#home)。

| 数据归属 | 持久记录 | 写入边界 |
|---|---|---|
| 资产库 | 规格 ID、模型、品番、尺寸、套装配方 | 随游戏内容发布。查询目录不会改变任何人的收藏。 |
| 玩家资料 | 首盒和扩展的领取记录、持有量。RS-1 为每盘一台的固定赠车 | 每次发放按稳定来源 ID 去重。发放时把领取记录和物品数量一起保存。建造、读档、撤销和复制沙盘都无权发放物品。 |
| 沙盘存档 | 独立文件 ID、名称、玩法、布局、物体、端口、车辆状态、视角、保存时间 | 新建生成独立 ID，名称仅供显示。保存与备份只针对当前 ID。每个沙盘用自身实例统计已用数量。 |
| 运行时查询 | 本盘剩余数量、建造候选、可见缩略图列表、历史栈 | 从当前资料与选中沙盘重新计算。切换沙盘后不沿用上一张桌子的占用与撤销栈。 |

**开箱与读档。** 在 A 中领取免费扩展，B 下次打开即使用更新后的资料。只有套装模式检查本盘剩余量。创意模式的放置不改变玩家资料。旧档缺少某规格或超出当前持有量时提示冲突，保留原档，避免用存档内容覆盖收藏或静默删件。

**兼容 PP05。** 工坊的 [Session](../../simulator/scripts/construction/session.gd) 从 [PlayerProfile](../../simulator/scripts/construction/player_profile.gd) 读取持有量。v3 沙盘只含本盘状态，另保留 v1 和 [v2](../../simulator/scripts/construction/legacy_v2.gd) 专用读取器。导入时先用[旧版回读规则](../../simulator/scripts/core/workshop_save.gd)区分主档与备份，主档和备份代表同一张沙盘。v1 首盒和由其复制而来的工坊进度按领取来源去重。只有确认有效的发放可以进入玩家资料，不能把多个旧档的数量相加。

**UX07 景物实例。** 新景物共用 `layout.props`，每个实例保存稳定 ID、资产码、X/Z 和偏航角。保留旧 `bench1` 的尺寸和限界。枫木单板含新版景物实例时写 `ux07-scenery.1`，旧读档器会将它识别为较新的内容版本。玩家资料和 v3 文件结构不变。预览使用本盘编译出的空间索引，移动时跳过原实例。提交、撤销和回读重新校验边界、轨道间距、景物交叠及套装余量。

**存档发现与迁移。** [BoardLibrary](../../simulator/scripts/core/board_library.gd) 从同目录的 `board_<id>.json`、`network.json` 与各自的 `.bak` 读取目录，按每盘的 `board.stamp` 排序。名称只用于显示与重名检查。缩略图直接取自轨件几何和车辆锚点。遇到版本过新或损坏的盘时，保留其他盘的入口。回退到备份或备份损坏时只读查看，避免自动覆盖。每次保存先校验再写共享资料，最后替换本盘。仅保存时间变化时保留上一份有实际差异的备份。

旧工坊 `network.json` 在原位置接入，新版首次写入时增加名称与时间。没有该档时才查找 `workshop.json` 或 `starter.cfg`，首次成功保存到固定的 `network.json`，保留原始文件。读取和取消不写入。旧首盒仅有领取记录或拼装未完成时，只恢复持有量。玩家资料或游戏进度异常时不会用示例回填。

### 换轨时谁先做什么

```mermaid
flowchart TD
    UI[操作界面] -->|选中实例与操作| Edit[建造系统]
    Asset[资产库] -->|几何和兼容端口| Edit
    Layout[沙盘系统] -->|版本、连接和库存| Edit
    Sim[模拟系统] -->|当前占用与锁定| Edit
    Edit -->|预览或拒绝原因| UI
    Edit -->|确认时复核并提交| Layout
    UI -->|按编组 ID 调速| Sim
    Layout -->|已验证的连接变动| Sim
    Layout -->|变化的实例| View[表现系统]
    Sim -->|姿态与速度| View
    Layout -->|布局快照| Save[数据持久化]
    Sim -->|同一时刻的运行快照| Save
```

图中箭头表示数据流。主场景协调读写顺序，模拟系统向建造工具提供只读占用查询。任何一步失败，保留上一次有效布局、车辆和历史。只有提交成功才通知表现系统及自动保存。

<a id="contracts"></a>
### 关键边界

- **规格、收藏与实例。** 四节 S248PC 共用一条规格。各沙盘分别分配自己的实例 ID。移动只改变本盘位姿，拆除只增加本盘可用数，玩家持有量不变。
- **铺轨校验。** [端口求解](../../simulator/scripts/construction/track_snap.gd)在指针周围 19 个界面逻辑像素内选择最近的空闲端口，保持轨件原始长度和半径。另一端同时满足位置与切线容差才接通。移动时临时开放旧邻居的端口，整次移动与重连可一次撤销。[提交校验](../../simulator/scripts/construction/session.gd)复查桌边、长椅、库存和连接。[轨件重叠检查](../../simulator/scripts/construction/track_clearance.gd)按照 4 m 宽道床判断，暂不含复轨侧坡、供电插座外凸和车辆动态限界。
- **连接与行车。** 轨道图保存端口关系。按弧长采样车架与轮对。规划中的 [DCC 控制](../planning/GDD.md#driving)按编组寻址，列车前进或后退时沿当前接通的道岔行驶。累计里程用于轮转和统计，列车位置保存在当前轨段上。
- **生成与手调。** 围栏、碎石及草地按局部规则生成。移动或隐藏某个细节会留下人工覆盖记录。更新附近布景时优先保留这些选择。
- **恢复与回退。** 先验证版本和资产，建立实例和连接，再定位车辆、验证占用并恢复视角。旧档迁移使用独立槽位。[多档迁移](#profile)按来源去重。
- **编辑事务。** 预览只保存意图与布局版本。提交时重算目标轨件的两端连接、库存、板边与占用，任一校验失败便保留原布局。撤销与重做同样复查当前列车和持有量。车辆由轨件 ID、进入端及局部里程定位，布局重排时保留轮转里程。
- **音效。** AU01 只接收运行速度、在轨与静音状态、听音距离和声像。连续轮轨声叠加柴油机声，利用平滑车速与当前车速的差值控制加速负荷和减速摩擦声。移车预览关闭原机车的播放。

## 从仓库到运行画面

| 范围 | 入口 | 责任 |
|---|---|---|
| 车辆来源 | [models](../../models/) · [work](../../work/) | 冻结母版和建模工作副本。模型保持原型比例。 |
| 共用资产 | [assets](../../assets/) · [校验工具](../../tools/rail_assets.py) | 保存清单、版本、模型路径和校验值。 |
| 导入 | [prepare.py](../../simulator/prepare.py) | 选择 GD04 支持的车辆，校验并生成 Godot 可用的资源。 |
| 游戏 | [simulator](../../simulator/) | 独立 Godot 工程。运行阶段只读取工程内的资源。 |
| 配套工具 | [Viewer](../../viewer/v097/) · [Studio](../../studio/rs04/) | 保留原有源码、构建链和验收版本。 |
| 历史 | [归档](../ARCHIVE.md) · [rollback](../../rollback/) | 回退资料，游戏不依赖这些目录。 |

根目录 assets 保存跨产品定义。simulator/assets 是 Godot 的资源目录，包含受版本控制的导入设置、贴图、图标、字体和许可，以及本地准备出的 GLB、stock.json 和 tracks.json。当前两份导出预设包含全部工程资源，允许按清单中的路径加载 GLB。以后如果改为只导出场景依赖，需显式包含动态引用的模型。

## Godot 4.7.2 · M1-PC、GD04 和 FL01

| 文件 | 职责 |
|---|---|
| [project.godot](../../simulator/project.godot) → [railway.tscn](../../simulator/scenes/railway.tscn) | [场景切换](../../simulator/scripts/core/railway.gd)在启动时只开[主页](../../simulator/scripts/ui/home.gd)。切换沙盘前校验存档。返回时暂停当前场景，确认写入成功后再释放。 |
| [收藏与车辆仓库](../../simulator/scripts/ui/home_collection.gd) / [线路缩略图](../../simulator/scripts/ui/board_plan.gd) | 查询玩家持有量、33 种轨件与赠车信息，按选中的存档绘制线路。 |
| [workshop.tscn](../../simulator/scenes/workshop.tscn) | [工坊主场景](../../simulator/scripts/core/workshop.gd)沿用首盒控制和相机，绑定当前列车、布局、轨道显示节点、景物预览和独立存档。 |
| [layout.gd](../../simulator/scripts/construction/layout.gd) / [session.gd](../../simulator/scripts/construction/session.gd) | 按 A/B 端口建立开口与闭环线路，校验各件位姿、连接、车钩占用和景物范围。通过预览、确认、撤销与重做管理编辑。 |
| [session.gd](../../simulator/scripts/construction/session.gd) → [workshop.gd](../../simulator/scripts/core/workshop.gd) | 工坊只在 Session.tick 推进沿轨位置和带方向的轮轴里程。线路里程递增方向对着 A 端，倒车按 B 端测距。开放线按中心线计算剩余量 d，限速 √(2ad)，a 取 6 m/s²。跨入制动区时分段积分，触及终点就停车并保存。闭环则在接缝处回绕。制动进度由锚点和方向推导，无需增加 v3 字段。 |
| [vehicle_placement.gd](../../simulator/scripts/construction/vehicle_placement.gd) / [train_snap.gd](../../simulator/scripts/construction/train_snap.gd) | 在屏幕上搜索 22 个逻辑像素内的直线与弧线。预览以机车中心定位，车钩分别为 +8.302625 m 与 −8.455025 m。翻转会对调两端余量。确认时再校验并将轨件、入口、偏移写入 v3 锚点。开放线和闭环共用锚点，均可恢复行驶状态。 |
| [build_tool.gd](../../simulator/scripts/construction/build_tool.gd) / [track_snap.gd](../../simulator/scripts/construction/track_snap.gd) | 处理自由摆放、拖动、取消和端口吸附。指针选空口，通过刚体变换对齐接入端，另一端重用存档的接头位置及切线校验。 |
| [track_clearance.gd](../../simulator/scripts/construction/track_clearance.gd) / [track_preview.gd](../../simulator/scripts/railway/track_preview.gd) | 校验候选件与现有道床的重叠。着色预览使用独立材质，不写入布局。移动保持实例 ID，两端重连一次提交。 |
| [parts_tray.gd](../../simulator/scripts/ui/parts_tray.gd) | 读取 tracks.json 和[景物目录](../../simulator/scripts/construction/scenery_catalog.gd)生成可翻页的底部零件盒和首盒快捷入口，按当前沙盘计算可用量。[工坊操作与约束](../play/README.md) |
| [workshop_hud.gd](../../simulator/scripts/ui/workshop_hud.gd) / [scenery.gd](../../simulator/scripts/railway/scenery.gd) | 显示工坊工具、可用数量和锚定到轨道的屏幕标记，按桌面射线预览景物与朝向，复用各类景物的网格。 |
| [workshop_save.gd](../../simulator/scripts/core/workshop_save.gd) | 独立的 `player_profile.json`、`board_<id>.json`、原有 `network.json` 和各自的 `.bak`。读取前校验依赖与实例图，异常时只读保护。 |
| [offline.py](../../simulator/offline.py) | 对应单线程 Web 模板。打包时把显式存档和引擎的定期同步串行写入同一 IndexedDB。工坊等本批写入完成再显示手动保存结果。 |
| [starter.tscn](../../simulator/scenes/starter.tscn) | [首盒基类](../../simulator/scripts/core/starter.gd)保留 v1 开盒、预设铺轨、启停、观察和本地收藏。 |
| [starter_route.gd](../../simulator/scripts/railway/starter_route.gd) 与 [pc_track.gd](../../simulator/scripts/railway/pc_track.gd) | 读取配方，建立端口、里程及三维轨件，检查各端口闭合。 |
| [rs1_path.gd](../../simulator/scripts/vehicles/rs1_path.gd) | 先求每个转向架轮轴间弦，再匹配车架枢轴间距。 |
| [starter_hud.gd](../../simulator/scripts/ui/starter_hud.gd) | 绘制封面、配方引导和收藏册，处理双标注。 |
| [power_pack.gd](../../simulator/scripts/ui/power_pack.gd) | 270° 旋钮、微调、速度、启停与换向。旋钮保留设定速度，表盘和声音读取实际速度，重绘不下发指令。 |
| [train_audio.gd](../../simulator/scripts/audio/train_audio.gd) | 固定使用柴油机、轮轨、制动和喇叭四路。正交机位下的听音点跟随焦点、朝向与缩放移动，混音不再读取轨道接缝或轴位。 |
| [starter_save.gd](../../simulator/scripts/core/starter_save.gd) | 校验本地单存档和首盒轨件顺序，兼容旧收藏。按存档恢复拼装后，利用里程重新求姿态和轮相。 |
| [scenes/main.tscn](../../simulator/scenes/main.tscn) | F1 从首盒进入 GD04 展示台。 |
| [scripts/core/main.gd](../../simulator/scripts/core/main.gd) | 组装场景，切换模型，处理光照、相机和输入。 |
| [scripts/railway/track.gd](../../simulator/scripts/railway/track.gd) | 生成展示台直轨与恒曲率弯轨、枕木和底座。 |
| [scripts/vehicles/motion.gd](../../simulator/scripts/vehicles/motion.gd) | 里程、轮相、转向架及受电弓。 |
| [scenes/scale_check.tscn](../../simulator/scenes/scale_check.tscn) → [scale_check.gd](../../simulator/scripts/core/scale_check.gd) | FL01 测量场景。固定相机和轨道，只移动 RS-1 的定位节点。 |
| [layout_scale.gd](../../simulator/scripts/core/layout_scale.gd) | 布局毫米、桌面世界米、原型米和速度的换算。 |
| [measurement_circle.gd](../../simulator/scripts/railway/measurement_circle.gd) · [reference_ring.gd](../../simulator/scripts/railway/reference_ring.gd) | 同一半径的解析采样与静态测量轨。 |
| [scale_readout.gd](../../simulator/scripts/ui/scale_readout.gd) | 模型速度、预计圈时、轨道中心线坐标、里程和控制按钮。 |
| [scripts/ui/hud.gd](../../simulator/scripts/ui/hud.gd) | 车型选择、视角、速度与机械操作。 |
| [shaders](../../simulator/shaders/) | 道砟、地面及 FL01 的 50 mm 网格。 |
| [tests](../../simulator/tests/) | 静态检查、运动回归和比例验算。导出时排除测试脚本。 |

移动脚本和着色器时同步移动 .uid 文件。场景、预加载路径、测试入口及 project.godot 需要一起更新。缓存 .godot/ 和 build/ 产物保留在本地。

## 首盒的计量约定

首盒 1 个世界单位对应原型 1 m。仅在读入配方和显示 N 规格时做换算。车辆原始 GLB 与轨件使用同一坐标系。速度以 km/h 显示，积分时除以 3.6 得 m/s。轨长、半径和行车里程不依赖微缩比例。场景显示时统一处理缩放，禁止对车、轨道和建筑分别套用不同倍率。下列测量圆实现保留作回归对照。

## FL01 测量圆现有实现

| 范围 | 单位与基准 |
|---|---|
| 车辆资产 | 原型米，+X 朝 A 端，+Y 向上。轮径、车架和车钩均保持原值。 |
| 布局及轨件 | 模型毫米，X/Z 为桌面，Y 为高度。原点在测量圆圆心的轨顶平面，+Z 朝观察者。 |
| Godot 沙盘世界 | 1 单位为桌面 1 m。布局位置除以 1000，姿态保持正交，在 GLB 上方的 Centreline 节点统一缩小车辆。 |
| 仿真 | 秒、原型 km/h 和有符号原型米。速度换算每步乘一次模拟时间，暂停时保留档位。 |

设比例为 1∶N。每步原型位移为方向 × 速度 ÷ 3.6 × 秒数。累计里程乘 1000 ÷ N 得出模型毫米。前进为正，倒车为负，轮相使用连续的原型里程。只有线路位置按周长取余。9 mm 指钢轨内侧面间距，独立于 1435 ÷ 160 得到的 8.96875 mm。

测量圆起点为 (0, 0, +R)，车头朝 +X。弧长除以半径得到弧度 θ，位置为 (R sin θ, 0, R cos θ)，车头绕 +Y 旋转 θ。倒车沿原姿态返回。界面的 X、Z 是这个中心线参考点的位置。车体中心因两层弦长产生向内偏移，转向架按原型等效半径对弦。车钩点距使用两点的三维距离。

GD04 仍使用原型米展示单车，通过枕木滚动展示轮相。FL01 与 GD04 共用有符号里程和轮对计算，两个场景在切换时重新初始化。FL01 测量圆用于标定，未包含模块接口、车体干涉检测、动态轮轨接触或列车编组。后续见 [First Layout](../planning/ROADMAP.md#first-layout)。
