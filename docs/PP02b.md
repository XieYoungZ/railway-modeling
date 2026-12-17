# PP02b · Windows 显卡测试预览

[下载 Windows x64 ZIP](https://github.com/XieYoungZ/railway-modeling/releases/download/simulator/v0.2.1-pp02b.1/Railway_PP02b_Win64.zip) · [GitHub 发布页](https://github.com/XieYoungZ/railway-modeling/releases/tag/simulator/v0.2.1-pp02b.1) · [全套操作说明](PP02b.txt)

**测试内容为 C&NW 1066 RS-1 R24 在 M1-PC 上的四组动态画面对照。** 这是独立测试程序。现行游戏仍为 v0.2.0-mvp。测试会在本机写报告，无联网和自动上传功能。

## 第一次从 GitHub 下载

1. 打开 [Releases](https://github.com/XieYoungZ/railway-modeling/releases)，点标题带 PP02b 的预览版。手机浏览器也可以直接点上方的 ZIP 链接。
2. 在正文下方展开 **Assets**，点 **Railway_PP02b_Win64.zip**。GitHub 的 **Source code** 和绿色 **Code → Download ZIP** 提供项目源码。带 Godot 字样的附件给开发者使用。
3. 在 Windows 中右键压缩包，选「全部解压」。进入新文件夹，确认 EXE 和 PCK 在一起，双击 **Railway_PP02b.exe**。
4. 看一眼显卡名称和分辨率，点「开始测试」。测试程序中途会重开一次，电脑无需重启。让窗口保持前台。
5. 成绩单上点「复制摘要」。可将文字粘回对话，或用「打开报告目录」取出最新的 TXT 或 JSON。点「看车」后可用 D 切换景深，右方向键换机位。

本版未签名，尚待 Windows 实机和 Defender 验收。旧版 GD03 的拦截原因仍待查。保留安全防护，遇到告警请停止运行并记录检测名与文件路径。勿设置排除项。

## 怎样比较

| 轮次 | 渲染配置 | 用途 |
|---|---|---|
| A | Compatibility / OpenGL | 现行光照与材质 |
| B | Forward+ / Vulkan | 只切换后端，对照 A |
| C | Forward+ 摄影设置，景深开启 | 评估微缩观赏成本 |
| D | 与 C 同配置，关闭景深 | 对照 C，分离虚化成本 |

取相同的 16 节轨道和相机，沿环线以等效 135.328 m 为中心采样同一段 24 m 弯道。各轮依次测试正交跟车、透视弯道和透视贴轨。跟车统一关闭景深。每段预热 36 帧，再记录 240 帧，合计每轮 720 帧。每帧用固定位置更新车架、轮对和镜头，动画播放速度受机器渲染速度影响。对比沿用[静态摄影](PP02-04.md)的相机与材质。

- 平均 FPS 为有效帧数除以总耗时。P50、P95、P99 采用最近秩法，报告另列最长帧及超过 33 ms 的次数。计时覆盖 Godot 两次帧结束事件之间的工作，包含 CPU 和驱动调度。测量中不做图片回读或磁盘写入。
- 显存为三段结束时引擎估算值的最大值。驱动报告 0 时显示不可用。首帧时间从引擎计时起点到首幅场景绘制，受着色器缓存和系统状态影响。读档时间为同一进程写入专用测试存档后调用原读档流程的耗时。
- 建议接电运行，观察两轮是否使用同一块 GPU、相同分辨率和垂直同步设置。首次运行后可再测一次，保留两份记录。若中途失焦、改分辨率或后端回退，程序停止比较。A 完成即留下一份部分报告。当前未测试拖放响应或大规模线路。

## 构建与核验

使用 Godot 4.7.2 标准版及[官方导出模板整包](https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz)。这次下载的完整 TPZ 与[官方 SHA-512 清单](https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/SHA512-SUMS.txt)及 GitHub 发布资产 SHA-256 一致。Windows 模板保留官方原字节，游戏资源单放 PCK。签名和安全扫描需另行确认。

在仓库根目录运行以下命令，模板路径换成实际解压位置。输出包括 Win64 ZIP、自带模型的 Godot 工程和 SHA256SUMS.txt。

```sh
python3 tools/build_pp02b.py /path/to/templates/windows_release_x86_64.exe build/pp02b
```

- [打包脚本](../tools/build_pp02b.py)只在临时工程设置测试入口，标准游戏导出仍排除 tests。模板 SHA-256 为 `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`。
- [测试入口](../simulator/tests/pp02b.gd)支持工程及发布包使用 `--headless -- --verify` 验证资源，使用 `-- --smoke` 执行每段 3 帧的自动化流程自检。自检成绩不能用于硬件选型。
- 首版在 Linux 核验资源包、测试存档和四组流程。云端无 Windows GPU。用户未提交实机报告前，保留 PP02b 的实测状态。
