# RS-1 · 2026-12-15 · R24 Handoff

## 1. Project Overview
C&NW #1066，目标为 1953–1960 早期运营外观。中文沟通，保留技术名。

## 2. Current Version
基线 92a4fc8，工作分支 model/cnw1066-phase2-r24。R12 P1、GG1 P253 Master、Viewer v0.9.6 和 Studio v0.4.0 正式工程保持冻结，Skill v1.4。实际合并记录以 GitHub PR 和 main 为准。

## 3. Completed Tasks
☑ 01 机罩和百叶，☑ 02 驾驶室，☑ 03 扶手、侧梯，☑ 04 车端，☑ 05 走行部，☑ 05a/b 缩窗、外凸及纵向窄窗，☑ 06 底架和箱组，☑ 07 涂装、标识、材质。
R24 与 R23 的 423 节点、父级、变换、167,124 个三角面坐标和原五组 UV 一致，22 材质。原生与 GLB 各 930,848 对偏航采样，62 件底架的连续 ±9° 转向保守间隙下界约 11.1 mm。Viewer 69,156 个跟轨采样，Studio 四个预设校准通过。

## 4. Current Work in Progress
用户授权 07 后合并累计候选。未冻结 P2，仍待目视反馈。优先比较驾驶室、长罩端、机罩、短罩端和底架。

## 5. Architecture & Technical Decisions
cab_dx=0。R23 完整副本只改外观。参照 1959 年 #1081，采用深绿驾驶室、CNW / 1066、长罩端 F 与两端宽 V。R23 保留 Ball and Bar 和旧配色。Studio profiles.json 同步 Paint • CNW early service atlas，避免 Blender 读取旧材质名失败。

## 6. User Preferences & Constraints
新版本从完整副本开始，保留机械接口、轴位、节点、细节。Cloud Preview 和单文件 HTML 同时提供。后续 Git 写操作须重新确认。

## 7. Important Files & Dependencies
[说明、依据及复现](../README.md) · [原生模型](../Model/CNW1066_R24.blend) · [GLB](../Model/CNW1066_R24.glb) · [回退 R23](../Model/CNW1066_R23.blend) · [检查清单](../SHA256SUMS) · [结果](results.txt) · [R23 渲染](R23_cab.png) · [R24 渲染](R24_cab.png)。Blender 4.3.2、Python、NumPy、Node 24、Chromium、Playwright。完整仓库提供网页打包依赖。

## 8. Known Issues & Failed Approaches
尚无 #1066 同期原车照片证实字标、短罩 V 纹或准确色值。附件外宽 3408 mm 为照片估算。保留电机与枢轴座六组未连通几何。未模拟动态悬挂、软管和内饰。离线 HTML 采用 Chromium 断网拦截入口验证，用户设备 file:// 直开和性能待反馈。

## 9. Prioritized TODO List
| Priority | Task | Effort | 推荐理由 |
|---|---|---|---|
| P0 | 目视复核 R24 的两行车号、端纹、凸窗和底架 | 🟢 Low | 对照页保留同机位 R23 |
| 按反馈 | 字标、颜色、粗糙度与局部五金微调 | 🔵 Medium | 可复用现有贴图与参数 |
| 待新证据 | #1066 窗盒尺寸、限界与历史配置核定 | 🟠 High | 需要可量测的原车照片或图纸 |

下一项建议 🟢 Low 目视复核。配色、字标及局部五金反馈可合并为 🔵 Medium。原车尺寸和限界核定建议独立 🟠 High。

## 10. Next Thread Starting Prompt
> /resume 继续 Railway Modeling · ALCO RS-1 C&NW #1066。核对 GitHub main 最新 SHA 及 R24 合并记录，保护未提交修改。使用 Railway Modeling Skill，读根状态第 4、9 节和 work/CNW1066_R24/QA/Handoff.md，核对 SHA256SUMS，恢复 R24 Viewer 和 R23 / R24 对照。保留 cab_dx=0、节点、机械接口、左右侧梯、凸窗、底架和冻结母版。先报告现状，等我指定修改。未经新确认不做 Commit、Push、PR、Merge。
