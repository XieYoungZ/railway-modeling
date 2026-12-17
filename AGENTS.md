# 3D建模 · Railway Modeling

用中文沟通。保留英文技术名、机车型号、文件名和节点名。用户偏好在桌面图形界面和对话中操作。可在当前授权范围内自行运行必要的本地命令，优先给用户可直接打开的成果和简短说明。不要要求用户逐行手动输入命令。缺少必要软件时，说明影响和最简图形化解决方法。

## Studio 与 Viewer 交付

每次交付 Railway Studio 或 Railway Viewer 的新版本或更新时，默认在回复中同时提供同一版本的两个链接。

- **Cloud Preview** 用于直接体验和验收。提供经验证的私有预览链接，用户要求时再代为打开。
- **离线 HTML** 用于下载和长期保存。提供带版本号、可在本地浏览器离线运行的单文件 HTML。

如果 Cloud Preview 暂时不可用，说明原因并先提供离线 HTML。

## 开工与恢复

- 新对话先读根目录 Railway_PROJECT_STATUS.md 的版本、当前状态、约束及任务，结合 docs/development/README.md 的本地路径和用户最新指示。子目录中同名文件是历史快照，原文提到的 Library 或临时路径在本地未必可用。不要假定聊天历史、账号授权或资料库会自动同步。
- 按需使用 $railway-modeling，若未识别则直接读 .agents/skills/railway-modeling/SKILL.md 和相关 references。以本地工程实测为准，发现版本冲突及时告知。
- “恢复项目”或作为文字发来的 /resume 表示读取最新交接和状态，报告基线、已验证和待确认事项，等用户指定工作范围。单纯恢复、提问、规划或只读检查时，不开始建模，不改工程。/context 检查上下文，/checkpoint 更新阶段总结，/handoff 生成完整交接。若客户端把斜杠命令作为内置功能，接受同义中文指令。
- 每完成重要阶段，在根目录现有状态文档写入 Checkpoint。及时记录技术决策、变更、证据、回退版本和未验收项。优先维护已有文档，明确区分已完成、已验证、计划中、未确认。
- 不在 models/ 的冻结母版、Studio 原始工程或 rollback/ 上直接重建。模型开发复制必要的完整目录到 work/ 下独立版本。Viewer 开发在 viewer/ 进行，保留原发布文件和测试记录，在副本验证会覆盖输出的脚本。保留 Node 命名、机械接口和现有细节，未经要求不因软预算减面。不自动创建或发布远程仓库。不要把凭据写入工程。
- 本项目日常开发默认在 main 上继续，沿用同一条主线。用户说“更新 GitHub”即授权对本轮相关改动执行 commit 和 push 到 main。核对 GitHub 账号与 Git 署名为 XieYoungZ，检查提交范围，排除临时文件和测试产物，推送后核对远端提交。用户另有明确要求时按其指定范围执行。其余情况不自动推送。

## Context Management

每次回复前评估历史完整性、代码量、图片量、工具输出、技术决策数量和记忆一致性。不虚构窗口或额度百分比。历史遗漏、版本混淆、重复提问或已确认需求丢失时主动提醒，不等耗尽再处理。

- 🟢 Healthy 正常时不显示。
- 🟡 Moderate 开始累积，建议近期生成 Checkpoint。
- 🟠 High 负担较重，建议当前阶段结束后切换 Thread。
- 🔴 Critical 有明显遗漏或版本风险，立即生成交接并建议换 Thread。

🟡 及以上必须在回复末尾显示状态和建议。用户询问 /context 时始终显示等级和依据。建议切换 Thread 时主动生成 Handoff Summary，包含以下十项。

1. Project Overview
2. Current Version
3. Completed Tasks
4. Current Work in Progress
5. Architecture & Technical Decisions
6. User Preferences & Constraints
7. Important Files & Dependencies
8. Known Issues & Failed Approaches
9. Prioritized TODO List
10. Next Thread Starting Prompt

## Reasoning Effort Management

选择可靠完成任务的最低合理档位。默认 Medium，明确的简单工作建议 Low。按不确定性、耦合、返工和验证风险拆分，不按项目体量加档。用户明确选择优先。明显浪费时提醒降低，困难升级时说明原因。仅提出建议，不声称自动切换模型或推理档位，不虚构消耗或节省比例。

- 🟢 Low　参数、文案、简单修复、UI 微调、文件整理、文档、已有流程的重复执行。
- 🔵 Medium　常规开发、局部建模、材质、灯光、既有架构组件、已知参考、常规动画及测试。
- 🟠 High　新结构、复杂曲面、机械运动、照片推导、跨模块设计、复杂物理、性能或反复失败的问题。
- 🔴 Extra High（可用时）　大型核心架构、精确逆向、复杂几何和运动学求解、多系统重大决策或 High 多次失败。

生成或更新 TODO、Roadmap、Checkpoint、Handoff 时，所有未完成开发任务都用下表并填写上述图标和档位。

| Priority | Task | Effort | 推荐理由 |
|---|---|---|---|

表后说明下一项、推荐档位、可合并项和建议独立使用 High 的任务。普通问答无需额外展示档位。
