# PRR GG1 #4935 · 车型档案

这是 2026-12-14 的已核对快照。开工时读最新独立 Railway_PROJECT_STATUS.md，再核对输入文件。只在处理 GG1 时沿用以下参数。

## 当前 Master 与交付

2026-12-14 起 #4935 正式母版为 GG1_4935_Master_P253.zip。后续改车复制 release/ 内 P253 的 .blend 和 .glb，优先核对最新独立项目状态与包内 MANIFEST.sha256。P252 仅供回退、历史对照和 Studio v0.1 复现。旧脚本从 P252 生成风笛，不要对 P253 再执行 horn.py。

- 基准为 164,342 三角面、681 节点、31 材质。GLB SHA-256 c1db6e8bc276e57cfe338dc341b16b2b96792dca39cd2a448f0d044d5952602b。
- 核对 AirHorn_A/B、各端 Mount、Head、Bell 和 HornEmitter_A/B。直线声源在车体坐标 X ±6.23 m、高 4.315 m。按节点定位，检查前后端切换、双弓全行程及安装间隙。双端 A-200 布置是参考还原。GLB 存放几何和定位，鸣笛播放由 Viewer 提供。
- 发布母版时保留上一版，重开工程、对照 GLB 和 Viewer 内嵌数据。区分当前检验和历史报告。Studio 与 Viewer 各自版本化，升级母版不自动迁移旧工程。

## 工程和资料

- P24 为旧阶段回归样例。GG1_Phase2_4.zip 内读 README.md、QA.txt、GG1_4935_G01.md、GG1_4935_G05a.md、GG1_4935_G06.md。E-400204 总图覆盖 #4935，端视残缺。区分 #4800 铆接原型、#4935 焊接量产车、1977 整修和保存期。未核实的钩型、管数、弹簧及两端差异不能当作实车尺寸。
- G01、G03＋G04、G05a–h、G06、G07＋G08、G09 已有成果。G02 暂缓，完整 G13 记录覆盖 P21，后续各批有专项测试。当前任务顺序查独立状态表，勿从旧版重跑 G01。
- PRR_GG1_4935_P24.glb 的 SHA-256 为 e1b0068313bc1950b617eb1ee95378036df4fb5058aecc951a6e0cdb5217bf5e。活动场景 515 节点、114294 三角面、28 材质、4096 × 2048 金线。宽度配置 3.175 m 与焊接壳网格约 3.105 m 定义不同。壳长 23.374 m。
- 在工程副本用 Blender 4.3.2、Python、NumPy。build.py 会覆盖 release。手改 .blend 时先保留编辑源，使用 snapshot.py 独立导出。检查 src/model.py、gg1.json、shell.py、gear.py、pilot.py、coupler.py、end_lines.py、pantograph.py 和相应测试中的版本与接口。P24 的 preview.py 专用于旧 v0.6.4，主 Viewer v0.7.0 已内置 P24，使用主包的构建方式。
- 预算对照按活动场景计，P11 为 33008、P23 为 101750、P231 为 101494、P24 为 114294。P231 → P24 新增 12800，需同时考虑旧件移除和供电线修改。约 75000 仅为本项目参考目标。

## 两个可复现的回归案例

从本技能目录执行，输入换成目标文件的绝对路径。

```bash
python3 scripts/check_glb.py "$GLB" --gg1
python3 scripts/audit_mesh.py "$GLB" --node Striker_A --node Striker_B --closed --plane X+ 0.254 --expect 16
blender -b "$BLEND" -t 4 --python-exit-code 1 -P scripts/sweep.py -- references/gg1-sweep.json
```

- **G05h**。安装框内衬局部正面 X=0.254 m，A、B 都按各自局部 +X 朝外。P23 每端 16 面中各有一个反向面，闭合检查却正常。P231 将八角轮廓逐段对应连接、显式处理倒角。P231、P24 每端反向面均为零。外框另用 0.2285。开口变化后从图形重定平面与预期数量。
- **G06**。P24 的两个底轴及顶轴相对弓座 X=±0.108 m，臂长 1.46 m。θ=0.066+0.854u，顶面距轨面 4.25+2.92sinθ+0.133 m。分开底轴后仍须检查收折，初版斜撑在落弓时相交。样例计划同时扫一升一降 101 档，测 8 个端点闭合误差、两端行程及 4 对上下臂表面。另跑模型包 roof_test.py 检查周围设备。弹簧静态。离散检查不覆盖所有交叉组合。
- 渲染复用 B 端弓架机位，eye 为 [-4.1,-8.5,7.54]，target 为 [-8.29,0,5.35]，span 为 4.85。对 P231 与 P24 使用相同 pantoB 输入和尺寸。

## 机械与材质检查

- GLB 根 PRR4935。Body 隐藏应露出走行部。FrameA/B 下的 PilotA/B 做相对偏航。每端 Axle{A或B}D0–2 挂在 Frame 下，P0–1 挂在 Pilot 下。轮心与轮辐随轴旋转，轴箱、制动件按实际安装关系归属，禁止随轮无故自转。
- 直线零姿态，动力轴中心纵距为 ±1.524、±3.6068、±5.6896 m，半径 0.7239 m。导向架中心 ±9.2964 m，局部偏置 ±1.2192 m，半径 0.4572 m。总轴距 21.0312 m。用父级变换计算世界位置。分别检查 steer 为 −1、0、+1 和中间姿态，P24 Blender 上限 2.5° 属于展示参数。v0.7.0 的 Studio 使用连续曲率，户外另有直线与预设弯道。
- 保留 Coupling_Point_A/B 局部 +X 向外，轨面上 0.88 m、间距 24.2316 m。读世界变换，局部 translation 不是端部位置。保留 knuckle_A/B 与 yaw_deg_A/B。原钩舌 52° 有干涉，当前 30°。旧 4×67 姿态测试仅说明特定三角网格的对接干涉情况，不能推断自动锁闭、受力或曲线通过性。
- 双弓根 PantographA/B，每端有 Lower、Upper 加 A/B 和 L/R 后缀以及 ShoeA/B。保留 LampA/B、两端 Marker glass 的可识别名称和端别。检查前进、倒车、停车、手动，前端白灯、后端双红灯按方向互换。
- 车身深色不透明窗，当前无内饰。五道金线使用 PRR_Quarter UV，保持金线、侧面 PENNSYLVANIA、Keystone 标志与底漆共用车体空间污迹。外观页验证全新、各层、合成、遮罩和恢复。修改节点名后核对 weathering.js 分类和 viewer.js 灰模过滤，防止标识悬浮或因排除规则保持全新。
