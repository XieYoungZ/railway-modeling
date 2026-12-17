# 历史版本

[返回文档索引](README.md)

## Viewer 的重复导出

以 [v0.2.0-mvp](https://github.com/XieYoungZ/railway-modeling/tree/v0.2.0-mvp/viewer) 为恢复点，从当前目录移除以下 7 个重复文件，共 32,100,600 字节。已逐一比对工作副本、Git 标签和 [Viewer v0.9.3 源码包](../rollback/RailwayViewer_v0.9.3_Source.zip) 中的字节。清理只减少检出内容，完整 Git 历史仍保留。MIGRATION.sha256 只描述初始迁移快照。

| 源码包内相对路径 | 保留位置或重建方式 |
|---|---|
| `GG1_Actions_084.wav` | [动作声导出](../viewer/render_actions.py) |
| `GG1_Environments_082.wav` | [房间音效导出](../viewer/render_rooms.py) |
| `GG1_Running_083.wav` | [轮轨声导出](../viewer/render_rail.py) |
| `GG1_Joints_085.wav` | [接缝声导出](../viewer/render_joints.py) |
| `GG1_Joints_AB_083b.wav` | [对照脚本](../viewer/compare_joints.py) 和 083a、083b 两个输入 WAV 均保留 |
| `G14/PRR_GG1_4935_P253.blend` | [P253 正式母版](../models/GG1_P253/release/PRR_GG1_4935_P253.blend) |
| `G14/GG1_P253_Horn.png` | [风笛原图](../models/GG1_P253/G14/GG1_P253_Horn.png) |

解压上述 ZIP 到独立目录即可取回同名原件。也可在仓库根目录从标签恢复到临时副本。仅取回历史文件时无需重建。

```sh
mkdir -p backups/viewer-mvp
git archive v0.2.0-mvp viewer/G14 viewer/GG1_Actions_084.wav viewer/GG1_Environments_082.wav viewer/GG1_Running_083.wav viewer/GG1_Joints_085.wav viewer/GG1_Joints_AB_083b.wav | tar -x -C backups/viewer-mvp
```

## Studio RS02

Studio RS02 目录保留 [v0.2.2](../studio/rs02/README.md)、构建源码和测试记录。以下两个早期单文件随 [RE01 基线](https://github.com/XieYoungZ/railway-modeling/tree/6a43ac45bdb171127badc518dfda027fcdc925b1/studio/rs02) 归档。清理工作目录可减少 34,548,561 字节，Git 历史仍保留原件。

| 归档文件 | SHA-256 |
|---|---|
| [v0.2](https://github.com/XieYoungZ/railway-modeling/blob/6a43ac45bdb171127badc518dfda027fcdc925b1/studio/rs02/RailwayStudio_v0.2.html) | d1893e9debc37b5c833cec6995d2d877f5fbc16043d9622857568366707f1821 |
| [v0.2.1](https://github.com/XieYoungZ/railway-modeling/blob/6a43ac45bdb171127badc518dfda027fcdc925b1/studio/rs02/RailwayStudio_v0.2.1.html) | c53ffdc5979f379fab0d856b16005b46a294e95028f5e7a9cbf959d26d6d9497 |

在包含上述提交的仓库根目录执行以下命令，可在独立目录恢复整个 RS02 及原始校验清单。浅克隆需先取回对应历史。

```sh
mkdir -p backups/rs02
git archive 6a43ac45bdb171127badc518dfda027fcdc925b1 studio/rs02 | tar -x -C backups/rs02
(cd backups/rs02/studio/rs02 && sha256sum -c MANIFEST.sha256)
```

<a id="viewer-095"></a>
## Viewer 旧联动版与截图 · 2026-12-16

[首盒标签](https://github.com/XieYoungZ/railway-modeling/tree/v0.2.0-mvp/viewer)保留 v0.9.5 单文件、配套 linked 工程、旧 UI 脚本和 45 张截图，以及 qa085 的历史日志。69 个文件逐一与标签比对一致，合计 42,457,284 字节。当前 Viewer 为 v0.9.7。v0.9.3、v0.9.4 仍供校验，v0.9.6 为 Studio 联动基线。冻结母版、Studio 原件及 rollback/ 保留。

若要取回 v0.9.5 及对应工作目录，可在仓库根目录执行以下命令。

```sh
mkdir -p backups/viewer-095
git archive v0.2.0-mvp viewer studio/rs02 | tar -x -C backups/viewer-095
(cd backups/viewer-095/viewer && sha256sum -c linked/MANIFEST.sha256)
```

## Simulator 测试与旧说明

当前的操作与构建见[工坊](play/README.md)和[工程说明](../simulator/README.md)，验证结论见[路线图](planning/ROADMAP.md#verification)。早期采样、摄影场景、基准程序、测试日志和配套工具可在[清理前的开发分支提交](https://github.com/XieYoungZ/railway-modeling/tree/49b4f518037feb613f70581b08e9337ec6370df3)查阅。该提交对应 PP02b.1，实机四组通过的是修正窗口尺寸问题后的 PP02b.2。
