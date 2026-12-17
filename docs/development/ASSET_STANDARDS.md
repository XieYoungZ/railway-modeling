# 统一资产规范 · v1

[文档索引](../README.md) · [RS-1 R24](../../assets/rolling_stock/locomotives/cnw_1066/vehicle.json) · [GG1 P253](../../assets/rolling_stock/locomotives/prr_4935/vehicle.json)

## 资产如何进入游戏

共享目录 `assets/` 管理元数据和[模型校验清单](../../assets/models.sha256)。原始 GLB 各保留在现有来源目录。RS-1 来自 work 下的 R24 候选，GG1 来自 models 下的 P253 母版。每次准备工程先检查源文件哈希和机械节点。同名文件被替换时中止，防止开发中的修改悄悄进入游戏。

从仓库根目录执行。第一条只读，第二条写入本地 Godot 资源，第三条使用临时目录验证异常输入和重复执行。

```sh
python3 tools/rail_assets.py
python3 simulator/prepare.py
python3 -m unittest discover -s tools
```

Godot 工程会得到 `simulator/assets/stock.json` 和两个 GLB，三者均可重新生成，Git 忽略。GLB 导入设置、贴图、字体及许可随工程跟踪。准备好资源后，独立工程包需包含生成物。Viewer v0.9.7 保留原构建，测试对照其限速表，不改写已发布的 HTML。

## 车辆清单

路径采用 `assets/rolling_stock/<类别>/<id>/vehicle.json`，当前类别为 locomotives。每个车辆原型只存一份清单。[实例规则](ARCHITECTURE.md#contracts) 约定同型号车辆分别保存实例 ID 和朝向。编组保存车辆顺序、沿轨锚点和行驶状态。

| 字段 | 规则 |
|---|---|
| schema_version | 整数 1。字段含义或单位发生不兼容变更时升级。 |
| id | 以小写英文字母开头，仅含小写字母、数字、下划线。与目录同名，全库唯一，不随涂装修订改变。 |
| revision | 资产修订号，例如 R24、P253。替换模型时同步更新校验值与验收记录。 |
| name、label | 标题及选择按钮短名。新增字形时同时检查工程字体。 |
| model | 仓库根目录相对路径，正斜杠，GLB 2.0。须列入 models.sha256。导入同一工程的文件名不可冲突。 |
| gauge_mm | 原型钢轨内距，当前两车均为 1435。现有字段以原型毫米记载，载入游戏时换为 1.435 m。9 mm 为目录标称轨距，FL01 测量场景直接使用该值。 |
| coupler_span_m、coupler_height_m | 车钩点之间的纵向跨度及轨顶以上高度，单位为原型米。用导入后的世界坐标复测。 |
| wheelsets | 可独立旋转的轮轴节点名列表，每个名称在 GLB 中恰好一次。 |
| max_speed_kmh | 正的原型速度上限，双向适用。[数据依据](../../viewer/v097/README.md)中 RS-1 采用通用齿比，尚未确认 #1066 专属齿比。 |

模型采用原型米，+X 朝 A 端，+Y 向上，轨顶 Y 为零。保留 Coupling_Point_A、Coupling_Point_B、FrameA、FrameB 和原车各运动节点。不得为适配桌面半径缩放或移动冻结母版中的部件。缺少的重量、功率和牵引曲线留空待证，不能用零值代表未知。

## 新增和更新

1. 在工作副本中验证材质、节点、车钩及授权来源。保留可编辑工程，记录修订号、来源与许可。第三方内容随附原许可，发布前复核分发范围。
2. 新建清单，核对来源后在 assets/models.sha256 登记 SHA-256。运行只读检查。校验值确认版本一致性，不代替安全评估。
3. 在目标产品中明确选择型号。GD04 的两个槽位各有专用运动逻辑，顺序固定为 RS-1、GG1。新增第三种机械结构还需要接入运动、界面和测试。若准备脚本提示已有不同文件，先另存并核对本地修改。
4. 从干净目录导入，核对 GLB 面数、贴图、轮轴、车钩、机位与双向运行。对 Viewer 和 Simulator 分别验收。

## 其他资产的约定

[KATO 品番索引](../../assets/tracks/kato_catalog.csv)独立于[线路数据](../../assets/tracks/kato_unitrack.json)。后者记录 33 种固定几何。length_mm 和 radius_mm 是厂商标称尺寸，length_m 和 radius_m 是本项目 1:160 等效值。弧长按角度和半径计算。M1-PC 配方已接入 Godot，详见[规格说明](../reference/TRACK_REFERENCE.md)与[校验](../../tools/test_tracks.py)。轨件计划放在 `assets/tracks/<id>/`，接口包含端点坐标、轨顶高度、出端切线和轨距。长度均为原型米。直轨记录长度，弯轨记录中心线半径和圆心角。基础设施与建筑按 infrastructure、buildings 分组，记录落地原点、占地和连接点。

首盒在 [scripts/audio](../../simulator/scripts/audio/SOURCES.txt) 下保存 24 kHz 单声道 16 位 PCM WAV 和音源说明。通用柴油机、制动摩擦和鸣笛由脚本合成，连续轮轨声沿用 Viewer 的 CC0 素材。四路声音独立于轨件数量。循环范围写在 Godot 导入配置中。从完整仓库重建音频可使用 [make_samples.py](../../simulator/scripts/audio/make_samples.py)。
