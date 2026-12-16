# Railway 工程结构

[文档索引](README.md) · [运行与验证](../simulator/README.md) · [资产规范](ASSET_STANDARDS.md)

## 从仓库到运行画面

| 范围 | 入口 | 责任 |
|---|---|---|
| 车辆来源 | [models](../models/) · [work](../work/) | 冻结母版和建模工作副本。模型保持原型比例。 |
| 共用资产 | [assets](../assets/) · [校验工具](../tools/rail_assets.py) | 保存清单、版本、模型路径和校验值。 |
| 导入 | [prepare.py](../simulator/prepare.py) | 选择 GD04 支持的车辆，校验并生成 Godot 可用的资源。 |
| 游戏 | [simulator](../simulator/) | 独立 Godot 工程。运行阶段只读取工程内的资源。 |
| 配套工具 | [Viewer](../viewer/v097/) · [Studio](../studio/rs04/) | 保留原有源码、构建链和验收版本。 |
| 历史 | [归档](ARCHIVE.md) · [rollback](../rollback/) | 回退资料，游戏不依赖这些目录。 |

根目录 assets 保存跨产品定义。simulator/assets 是 Godot 的资源目录，包含受版本控制的导入设置、贴图、图标、字体和许可，以及本地准备出的 GLB 与 stock.json。当前两份导出预设包含全部工程资源，允许按清单中的路径加载 GLB。以后如果改为只导出场景依赖，需显式包含动态引用的模型。

## Godot 4.7.2 · GD04

| 文件 | 职责 |
|---|---|
| [project.godot](../simulator/project.godot) → [scenes/main.tscn](../simulator/scenes/main.tscn) | 以 Railway 根节点启动，运行时生成子节点。 |
| [scripts/core/main.gd](../simulator/scripts/core/main.gd) | 组装场景，切换模型，处理光照、相机和输入。 |
| [scripts/railway/track.gd](../simulator/scripts/railway/track.gd) | 生成展示台直轨与恒曲率弯轨、枕木和底座。 |
| [scripts/vehicles/motion.gd](../simulator/scripts/vehicles/motion.gd) | 里程、轮相、转向架及受电弓。 |
| [scripts/ui/hud.gd](../simulator/scripts/ui/hud.gd) | 车型选择、视角、速度与机械操作。 |
| [shaders](../simulator/shaders/) | 道砟与地面材质。 |
| [tests](../simulator/tests/) | 静态检查与运动回归。导出时排除测试脚本。 |

移动脚本和着色器时同步移动 .uid 文件。场景、预加载路径、测试入口及 project.godot 需要一起更新。缓存 .godot/ 和 build/ 产物保留在本地。

## 运行边界

GD04 使用原型米、秒、弧度和 km/h。两种运动机构按 RS-1、GG1 的顺序绑定，控制台速度来自车辆清单。现有演示通过移动枕木表现速度。v0.2 的桌面坐标、固定轨道和沿线采样见 [First Layout](ROADMAP.md#first-layout)。相机、音频和建造功能在出现独立模块时再建目录。
