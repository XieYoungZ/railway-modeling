# 开发与维护

[文档目录](../README.md) · [项目交接](../../Railway_PROJECT_STATUS.md) · [规划与任务](../planning/README.md) · [提交、备份与发布](../../CONTRIBUTING.md)

## 运行与排查

| 要做的事 | 从这里开始 |
|---|---|
| 运行主游戏 | [下载与启动](../../README.md) · [Godot 工程与测试](../../simulator/README.md#source) · [默认场景](../../simulator/scenes/workshop.tscn) |
| 修改建造和行车 | [七个系统](ARCHITECTURE.md#proposed) · [玩家资料和沙盘存档](ARCHITECTURE.md#profile) · [回归结果](../planning/ROADMAP.md#verification) |
| 新增车辆或轨件 | [资产规范](ASSET_STANDARDS.md) · [轨道与车辆参考](../reference/README.md) · [共享目录](../../assets/) |
| 检查模型 | [Viewer v0.9.7](../../viewer/v097/README.md) · [联动版 HTML](../../viewer/out/RailwayViewer_v0.9.7.html) |
| 摄影与渲染 | [Studio v0.4.0](../../studio/rs04/README.md) · [独立摄影棚](../../studio/rs04/RailwayStudio_v0.4.0.html) · [Blender 工程](../../studio/README.md) |
| 恢复旧版本 | [归档索引](../ARCHIVE.md) · [首盒基线](https://github.com/XieYoungZ/railway-modeling/tree/v0.2.0-mvp) · [本地回退包](../../rollback/) |

## 模型与来源

| 车辆 | 工程与验证 | 用途 |
|---|---|---|
| C&NW 1066 RS-1 | [R24 候选](../../work/CNW1066_R24/README.md) · [Blender](../../work/CNW1066_R24/Model/CNW1066_R24.blend) · [GLB](../../work/CNW1066_R24/Model/CNW1066_R24.glb) · [交接](../../work/CNW1066_R24/QA/Handoff.md) | Simulator 和 Viewer v0.9.7 采用 R24。[P1 母版](../../models/CNW1066_P1/Model/)为 R12，R13、R14 是验收步骤。 |
| PRR 4935 GG1 | [P253 母版](../../models/GG1_P253/release/) · [研究](../../references/GG1_4935_G01.md) | 机械展示与 Viewer。G14 的风笛增量脚本以 P252 为输入，旧独立摄影棚保留 P252。 |
| RX-00 | [Blender 和 GLB](../../models/RX00/out/) | Viewer 原型测试车。 |

修改模型前复制完整源目录到 [work](../../work/)，保留冻结母版。RS-1 维持 `cab_dx=0`、既有机械接口和 [R09 尺寸依据](../../models/CNW1066_P1/Model/CNW1066_dimensions.json)。建模参考环境为 Blender 4.3.2。替换图集时查阅[模型说明](../../models/CNW1066_P1/Model/README.md)。

### Viewer 与 Studio

完整解压仓库后，用支持 WebGL 2 的浏览器打开 Viewer 的本地 HTML。v0.9.7 内置 R24、P253 和 RX-00，速度上限按车型设置。Studio 的 Cycles 渲染需配套服务，外部 GLB 仅在本机 WebGL 中拍摄。

[Viewer v0.9.6](../../viewer/out/RailwayViewer_v0.9.6.html) 保留 R12 和 [Studio 联动测试](../../viewer/linked04/README.md)。更早版本见[归档索引](../ARCHIVE.md#viewer-095)。[基础构建说明](../../viewer/README.md)与[复验流程](../../CONTRIBUTING.md)面向 v0.9.4。使用 Node.js 24 和锁文件，修改外部 GLB 后需要重新打包才能更新内嵌数据。请先在副本验证，避免覆盖发布文件。

## 本地交接

完整解压后双击本目录的 [START_HERE.html](START_HERE.html) 可查看本地车型和启动提示。用 Codex 打开含 [AGENTS.md](../../AGENTS.md) 的仓库根目录，把 [CODEX_START.txt](CODEX_START.txt) 用作首次只读检查提示。相关指南见 [Railway Modeling](../../.agents/skills/railway-modeling/SKILL.md)。

恢复时优先读取根目录[项目状态](../../Railway_PROJECT_STATUS.md)第 2、4、6、8、9 节。子目录中的同名文件保留打包时的状态。旧记录中的外部资料库、本机配置和临时路径不会随源码 ZIP 同步。

### 初始迁移记录

[MIGRATION.sha256](../../MIGRATION.sha256) 只对应初始提交 `dadd907`。在该版本的独立副本中运行 [verify_migration.py](../../tools/verify_migration.py) 可核对原始清单。

Linux 上用 Blender 4.3.2 关闭自动执行后重开三台车、R04 车钩和 Studio，均读到物体且未发现未打包的文件型图片。正式母版和 Viewer 清单校验通过。Node.js 24 在副本重建的 HTML 与发布版逐字节一致，三车 GLB 与内嵌数据匹配。轨道采样 69,156 次。Chromium 131 软件渲染通过 test094.py 与 route094.py，覆盖车型切换、导入、运动及刷新。以上结果仅适用于初始迁移版本。
