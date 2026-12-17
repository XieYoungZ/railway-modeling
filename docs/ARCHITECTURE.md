# Railway 工程结构

[文档索引](README.md) · [运行与验证](../simulator/README.md) · [资产规范](ASSET_STANDARDS.md)

<a id="proposed"></a>
## Railway Simulator · 七个系统的职责草案

首盒基线见下方 Godot 文件表。这里是 [PP01 研究](PP01.md) 后采用的逻辑分工，PP03 可依据原型结果调整。目录和运行时暂时沿用现状。每个系统可以从普通数据、函数和测试开始，不要求建立七套常驻服务。

| 系统 | 子系统 | 负责的事情 |
|---|---|---|
| Asset Library · 资产库 | Rolling Stock 车辆、Track 轨道、Infrastructure 基础设施、Building 建筑、Scenery 景物 | 记录可重复使用的规格、模型、端口、用途和版本。套装引用零件和初始数量。 |
| Layout System · 沙盘系统 | Baseboard 底板与地形、Object Placement 实例摆放、Track Network 轨道连接、Inventory 收藏与库存 | 维护这张桌上的实例、位置、连接和余量。所有权和在用数量分开。 |
| Construction System · 建造系统 | Preview 预览、Snapping 吸附、Validation 校验、Undo / Redo 撤销与重做 | 生成候选变更，查验当前占用和库存，一次提交。预览不改存档。 |
| Simulation · 模拟系统 | Train 编组、Coupling 连挂、Traction 动力、Routing 路径、Signalling 信号 | 维护运行中的有向路线、车辆次序和占用。即使看不到车辆也要继续计算。 |
| Presentation · 表现系统 | Rendering 渲染、Audio 声音、Camera 相机、Environment 环境 | 根据布局、车辆状态和事件更新模型、接缝声与局部布景。调整视距只改变显示和听感。 |
| Interface · 操作界面 | Controller 遥控器、Builder 建造工具、Collection 收藏册 | 管理选中对象和操作意图。旋钮绑定编组 ID，机位可独立切换。 |
| Persistence · 数据持久化 | Save / Load 存读、Blueprint 模板、Sharing 分享 | 保存带版本的布局及运行快照。分享模板可以剥离个人相机、音量和运行进度。 |

### 一次操作怎样跨系统

```mermaid
flowchart TD
    UI[操作界面] -->|选择零件和端口| Edit[建造系统]
    Asset[资产库] -->|规格与吸附条件| Edit
    Layout[沙盘系统] -->|已有实例与库存| Edit
    Sim[模拟系统] -->|车轮及编组占用| Edit
    Edit -->|试拼结果与失败原因| UI
    Edit -->|确认并复核后一次提交| Layout
    UI -->|编组调速与换向| Sim
    Layout -->|有向连通关系| Sim
    Layout -->|变动范围| View[表现系统]
    Sim -->|姿态与声音事件| View
    Layout -->|布局快照| Save[数据持久化]
    Sim -->|运行快照| Save
```

**恢复顺序**　读取版本与规格引用，建立实例，检查轨道端口和库存，再恢复有向路径、编组位置和相机。启动车辆前确认路径有效。旧版 v1 通过原配方和已铺数量重建实例，保留旧档供回退。

**必须分清的三组数据**

- **规格和实例**　S248PC 是可复用的规格。桌上四节同样的直轨各有编号。库存不足时仍可移动已摆好的那一节。
- **网络和路线**　网络记录所有可连接的端口，列车前后架按已选路线采样。车头进入道岔后，车尾通过前保留本次通行方向。累计里程用于轮转与统计，不能代替位置。
- **生成和手调**　围栏、道床边缘可派生。已经手动移动或隐藏的对象要保留覆盖记录。自动布景无权改变轨道长度或通行条件。

## 从仓库到运行画面

| 范围 | 入口 | 责任 |
|---|---|---|
| 车辆来源 | [models](../models/) · [work](../work/) | 冻结母版和建模工作副本。模型保持原型比例。 |
| 共用资产 | [assets](../assets/) · [校验工具](../tools/rail_assets.py) | 保存清单、版本、模型路径和校验值。 |
| 导入 | [prepare.py](../simulator/prepare.py) | 选择 GD04 支持的车辆，校验并生成 Godot 可用的资源。 |
| 游戏 | [simulator](../simulator/) | 独立 Godot 工程。运行阶段只读取工程内的资源。 |
| 配套工具 | [Viewer](../viewer/v097/) · [Studio](../studio/rs04/) | 保留原有源码、构建链和验收版本。 |
| 历史 | [归档](ARCHIVE.md) · [rollback](../rollback/) | 回退资料，游戏不依赖这些目录。 |

根目录 assets 保存跨产品定义。simulator/assets 是 Godot 的资源目录，包含受版本控制的导入设置、贴图、图标、字体和许可，以及本地准备出的 GLB、stock.json 和 tracks.json。当前两份导出预设包含全部工程资源，允许按清单中的路径加载 GLB。以后如果改为只导出场景依赖，需显式包含动态引用的模型。

## Godot 4.7.2 · M1-PC、GD04 和 FL01

| 文件 | 职责 |
|---|---|
| [project.godot](../simulator/project.godot) → [scenes/starter.tscn](../simulator/scenes/starter.tscn) | [主入口](../simulator/scripts/core/starter.gd)，控制开盒、预设铺轨、启停、观察和本地收藏。 |
| [starter_route.gd](../simulator/scripts/railway/starter_route.gd) 与 [pc_track.gd](../simulator/scripts/railway/pc_track.gd) | 读取配方，建立端口、里程及三维轨件，检查各端口闭合。 |
| [rs1_path.gd](../simulator/scripts/vehicles/rs1_path.gd) | 先求每个转向架轮轴间弦，再匹配车架枢轴间距。 |
| [starter_hud.gd](../simulator/scripts/ui/starter_hud.gd) | 绘制封面、配方引导和收藏册，处理双标注。 |
| [power_pack.gd](../simulator/scripts/ui/power_pack.gd) | 270° 旋钮、微调、速度、启停与换向。状态由首盒主场景提供，重绘不下发指令。 |
| [train_audio.gd](../simulator/scripts/audio/train_audio.gd) | 从有符号里程、四个轴位和各轨段起点计算接缝声。正交机位用独立听音点随焦点、朝向与缩放移动。 |
| [starter_save.gd](../simulator/scripts/core/starter_save.gd) | 校验本地单存档和首盒轨件顺序，兼容旧收藏。按存档恢复拼装后，利用里程重新求姿态和轮相。 |
| [scenes/main.tscn](../simulator/scenes/main.tscn) | F1 从首盒进入 GD04 展示台。 |
| [scripts/core/main.gd](../simulator/scripts/core/main.gd) | 组装场景，切换模型，处理光照、相机和输入。 |
| [scripts/railway/track.gd](../simulator/scripts/railway/track.gd) | 生成展示台直轨与恒曲率弯轨、枕木和底座。 |
| [scripts/vehicles/motion.gd](../simulator/scripts/vehicles/motion.gd) | 里程、轮相、转向架及受电弓。 |
| [scenes/scale_check.tscn](../simulator/scenes/scale_check.tscn) → [scale_check.gd](../simulator/scripts/core/scale_check.gd) | FL01 测量场景。固定相机和轨道，只移动 RS-1 的定位节点。 |
| [layout_scale.gd](../simulator/scripts/core/layout_scale.gd) | 布局毫米、桌面世界米、原型米和速度的换算。 |
| [measurement_circle.gd](../simulator/scripts/railway/measurement_circle.gd) · [reference_ring.gd](../simulator/scripts/railway/reference_ring.gd) | 同一半径的解析采样与静态测量轨。 |
| [scale_readout.gd](../simulator/scripts/ui/scale_readout.gd) | 模型速度、预计圈时、轨道中心线坐标、里程和控制按钮。 |
| [scripts/ui/hud.gd](../simulator/scripts/ui/hud.gd) | 车型选择、视角、速度与机械操作。 |
| [shaders](../simulator/shaders/) | 道砟、地面及 FL01 的 50 mm 网格。 |
| [tests](../simulator/tests/) | 静态检查、运动回归和比例验算。导出时排除测试脚本。 |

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

GD04 仍使用原型米展示单车，通过枕木滚动展示轮相。FL01 与 GD04 共用有符号里程和轮对计算，两个场景在切换时重新初始化。FL01 测量圆用于标定，未包含模块接口、车体干涉检测、动态轮轨接触或列车编组。后续见 [First Layout](ROADMAP.md#first-layout)。
