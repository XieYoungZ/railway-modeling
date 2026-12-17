# Railway ｜ 数字 N Gauge 铁路沙盘

从 [GitHub 开发、备份与发布规范](CONTRIBUTING.md) 开始，核对 [项目状态](Railway_PROJECT_STATUS.md) 和 [工作约定](AGENTS.md)。公开仓库 [XieYoungZ/railway-modeling](https://github.com/XieYoungZ/railway-modeling) 使用 `main` 作为验收基线。Cloud 本地修改需经授权提交和推送才会同步。

**[下载 Windows 显卡测试预览 · PP02b](https://raw.githubusercontent.com/XieYoungZ/railway-modeling/db71dde0ee2854c0aa4d8ab74b6d52e91a7bd6c2/Railway_PP02b_Win64.zip)**　[下载与运行说明](docs/PP02b.md) · [所有发布版本](https://github.com/XieYoungZ/railway-modeling/releases)。解压后打开 Railway_PP02b.exe。预览包未签名，Windows 实机验证进行中。遇到安全告警请停止运行。

## 从这里开始

| 想做什么 | 入口 | 当前状态 |
|---|---|---|
| 运行 Railway Simulator | [Godot 工程和操作](simulator/README.md) | 主游戏 `v0.2.0-mvp`。M1-PC 免费开箱、16 节拼轨、RS-1 遥控行车、跟车、音效和存档，另有[规格目录](docs/TRACK_REFERENCE.md)。 |
| 查阅设计和进度 | [游戏设计](docs/GDD.md) · [Roadmap](docs/ROADMAP.md) · [文档索引](docs/README.md) | 首盒已验收。当前进行[前期制作](docs/ROADMAP.md#preproduction)，继续使用 Godot。 |
| 了解建造与模拟设计 | [三款游戏的研究与实测](docs/PP01.md) · [七个系统草案](docs/ARCHITECTURE.md#proposed) | 先验证自由拼装、持久化和画面，再扩充车辆。 |
| 检查模型 | [Railway Viewer](viewer/v097/README.md) | v0.9.7，保留 Three.js 检视和机械检查。 |
| 拍摄模型 | [Railway Studio](studio/rs04/README.md) | v0.4.0，保留摄影及 Blender 工作流，暂停新功能。 |

## 建模与工具版本

**Viewer v0.9.7 + Studio v0.4.0**　[联动版单文件](viewer/out/RailwayViewer_v0.9.7.html) · [速度配置、复现和验证](viewer/v097/README.md)。内置 R24、P253 与 RX-00。速度滑杆、车辆信息、暂停恢复和历史速度按车型限速。

**保留版 v0.9.6 + Studio v0.4.0**　[联动版单文件](viewer/out/RailwayViewer_v0.9.6.html) · [独立摄影棚](studio/rs04/RailwayStudio_v0.4.0.html) · [摄影与 Blender 往返](studio/rs04/README.md) · [构建及验证](viewer/linked04/README.md)。从 Viewer 顶栏带当前车辆进入 Studio，再点「返回 Viewer」继续行驶。内置 RS-1 R12、GG1 P253 和 RX-00 支持预设 JSON 往返、Cycles 试拍及 .blend 工程下载。仅 Cloud Preview 或本地配套服务运行 Cycles。外部 GLB 仅在本机 WebGL 拍摄。

**RS-1 Phase 2 · R24 候选**　[工程、参考与复现](work/CNW1066_R24/README.md) · [Blender](work/CNW1066_R24/Model/CNW1066_R24.blend) · [GLB](work/CNW1066_R24/Model/CNW1066_R24.glb) · [R23/R24 对照和交接](work/CNW1066_R24/QA/Handoff.md)。01–07 累计精修，v0.9.7 使用 R24，v0.9.6 保留 R12。

**历史版本**　[Viewer v0.9.5](viewer/out/RailwayViewer_v0.9.5.html) 与 [Studio v0.2.2](studio/rs02/RailwayStudio_v0.2.2.html) 保留固定 GG1 P252 摄影棚。

**Viewer v0.9.4 复验**　Node.js 24 环境首次在 `viewer/` 执行 `npm ci`。回到仓库根目录执行 `python tools/verify_viewer.py`，加 `--browser` 可运行 Playwright 回归。脚本在临时副本中重建，保留发布文件和历史截图。

## Windows 首次解压

**2026-12-15 · 迁移快照**　请先完整解压，双击 [START_HERE.html](START_HERE.html)。选中含有 AGENTS.md 的这一层目录，在桌面端用 Codex 的本地模式打开。把 [CODEX_START.txt](CODEX_START.txt) 的内容作为第一条消息。整个过程无需手动执行命令。若解压工具套了两层同名目录，请打开内层。

## 本地目录与版本

| 内容 | 要打开的文件或目录 | 使用说明 |
|---|---|---|
| 项目进度 | [Railway_PROJECT_STATUS.md](Railway_PROJECT_STATUS.md) | 根目录这份是持续更新的主文档。优先读第 4 节最新记录。第 5 节中默认 GG1 的旧说明已由三车版本替代。 |
| 交互预览 | [Viewer v0.9.7](viewer/out/RailwayViewer_v0.9.7.html) · [旧版 R12 摄影棚](studio/rs04/RailwayStudio_v0.4.0.html) | Edge 或 Chrome，需 WebGL 2。首次启动默认 RS-1，之后记住车型。无需服务器、GitHub 或 Blender。 |
| Viewer 开发 | [viewer/README.md](viewer/README.md) | 对应 RailwayViewer_v0.9.4_Source.zip。src/ 为源码，out/ 存放构建所需三份 GLB 和单文件成品，qa094/ 含 R13 与 R14 记录。 |
| RS-1 #1066 | [models/CNW1066_P1/Model/](models/CNW1066_P1/Model/) | 正式母版 P1，编辑源 CNW1066_R12.blend，48,904 三角面。含 GLB、图集、材质和脚本。R13、R14 是验收步骤。Phase 2 候选见 [R24](work/CNW1066_R24/README.md)。 |
| GG1 #4935 | [models/GG1_P253/release/](models/GG1_P253/release/) | 正式母版 PRR_GG1_4935_P253.blend，164,342 三角面。G14/ 保存风笛增量脚本。该目录的 v0.8.5 是历史试听版本。 |
| RX-00 | [models/RX00/out/](models/RX00/out/) | TestLocomotive.blend 与 GLB。原型测试车，含初版源代码和 v0.1 预览。 |
| 独立摄影棚 | [studio/README.md](studio/README.md) | Railway_Studio_v0_1.blend、Studio.json、脚本、PNG 与 JPG。保留 GG1 P252 副本，和网页摄影棚分开。 |
| 研究 | [GG1 G01](references/GG1_4935_G01.md) · [RS-1 研究](models/CNW1066_P1/Model/CNW1066_Phase0.md) · [尺寸](models/CNW1066_P1/Model/CNW1066_dimensions.json) | references/ 另有 R03b、R09 和 Viewer 截图。声音资料和授权说明见 viewer/recordings/。外部史料链接未全部镜像。 |
| 工作规则 | [AGENTS.md](AGENTS.md) · [Railway Modeling v1.4](.agents/skills/railway-modeling/SKILL.md) | 附带本地副本、参考指南和检查脚本。若桌面端未发现技能，可直接读取上述路径。 |
| 回退 | [rollback/](rollback/) | 原始 GG1 P252、RS-1 R08 与 R11、Viewer v0.9.3 压缩包。仅在回退或重建时解压到新目录。 |

## 开发注意事项

- 母版保持不动。继续 RS-1 时从已核对的版本复制整个 Model 目录到 work/ 下的新版本。原脚本会写同名输出，请先核对版本名。保留 cab_dx=0、R09 比例与已有接口。GG1 P253 可直接编辑工程副本。若从前一版重建，P252 压缩包内含完整几何源脚本和 release/，G14/horn.py 以 P252 为输入。
- 编辑或重建模型的参考环境为 Blender 4.3.2。普通编辑不需要 Node.js。更换 RS-1 图集时才需 Inkscape 和字体，见 Model/README.md。部分脚本沿用 Linux 路径和 Bash，Windows 上由 Codex 先检查路径、编码及依赖，再在副本中适配。
- 修改 Viewer 时按 viewer/README.md 使用 Node.js 24、npm 和锁文件恢复依赖。未捆绑 node_modules。模型变更要明确同步到 viewer/out/ 后重新打包。现有 HTML 已内嵌三台车，直接替换外部 GLB 不会更新 HTML。浏览器自动测试需 Playwright 和可用的 CHROME_BIN，测试会写入截图。
- 初次解压可让 Codex 运行 tools/verify_migration.py（Python 3.8 以上标准库，只读）。MIGRATION.sha256 仅对首次快照有效，开始开发后出现已修改文件属于预期。原母版内部有各自的校验清单。保留原 ZIP 方便找回初始版本。
- 原始迁移包未包含完整对话、全部历史草稿、登录状态、Git 历史或本机配置。GitHub 初始迁移基线为 `dadd907`。本地副本不会自动同步 Library。

## 初始迁移包验证记录

Linux 工作区中，Blender 4.3.2 关闭自动执行后重开三台车、R04 车钩和 Studio，均读到物体且未发现未打包的文件型图片。两台正式母版和 Viewer 原有清单校验通过。Node.js 24 在副本重建 HTML 与发布版逐字节一致。三台车的 GLB 分别与 viewer/out 文件和 HTML 内嵌数据匹配。轨道采样 69,156 次。Chromium 131 软件渲染通过 test094.py 与 route094.py，覆盖车型切换、导入、运动及刷新。未在用户的 Windows、Edge、显卡或桌面 Codex 上验收，未测试实机听感。
