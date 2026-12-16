# PRR GG1 #4935 · P253 Master

正式模型在 release/。新项目请复制后编辑。out/ 中的 HTML 可直接离线预览。选 GG1，点扬声器后按 H 鸣笛。GLB 只含双端风笛几何及声源定位，播放逻辑由 Viewer 提供。A-200 双端布置属于参考还原。

2026-12-14 · v0.8.5 / P253 Master
Blender 4.3.2 重开母版并重导 GLB，与交付 GLB 逐字节相同。双弓各 101 档，风笛及声源检查通过。681 节点，31 材质，164342 实例三角面。两份 GLB 与 HTML 内嵌内容一致。
D 的八段 PCM 与用户选定的 GG1_Rail_Joint_Lab_v1.html 第四组完全相同。另三类 PCM 与 v0.8.4 一致。12 m、36 m、无缝三段渲染，峰值 0.09851，无削波。完整记录见 qa085/。
Chromium 131 离线软件渲染通过 test_crossings.mjs、render_joints.py、verify_rail.py、verify_audio.py、verify_drive.py、render_actions.py、verify_variant.py。整合版听感和真机性能未复核。历史测试不代表本次覆盖范围。

在本包根目录执行 blender -b release/PRR_GG1_4935_P253.blend -t 4 --python-exit-code 1 -P G14/sweep.py 可复验间隙。G14/export.py 导出到 out/。G14/horn.py 仅供从旧 P252 复现，不对当前母版运行。G14/compare.txt 是历史 P252 对照，原节点与贴图未改。旧走行架例外见项目状态 §8。P252 和独立 Studio v0.1 保持原样。
