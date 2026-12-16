# Railway Viewer v0.9.7 · 分车型限速

[离线打开](../out/RailwayViewer_v0.9.7.html) · [限速表](limits.json) · [QA](QA.txt)

行驶控制的最右侧橙色数字和车辆信息的「最高速度」显示当前车型上限。切车停稳后再按开始，可恢复该车上次设定的速度。速度精度 0.1 km/h，英制额定值向下取一位小数。

| 车型 | 上限 | 参考依据 |
|---|---:|---|
| RS-1 #1066 R24 | 96.5 km/h | [ALCO-GE TP-600 p.201](https://www.rr-fallenflags.org/manual/TP600-02.pdf#page=1) 最右 1000 HP Road Switcher 栏，75∶16 齿比，60 mph。见 [TP-107A](https://www.rr-fallenflags.org/manual/s1-gen.html)。#1066 专属齿比尚未证实。 |
| GG1 #4935 P253 | 160.9 km/h | 沿用项目 [GG1 客运传动配置](../src/audioProfiles.js) 24∶77，按 [客运型 100 mph](https://www.american-rails.com/gg1.html) 换算。 |
| RX-00 | 160 km/h | 虚构测试车，沿用项目测试上限。 |

规则适用于前进、倒退、滚动、暂停后继续、旧版速度记忆及可识别的本地 GLB。静态导入仍禁用行驶。车型上限不包括线路限速、牵引曲线、加速惯性或独立制动。Studio v0.4.0 延用 R24 的联动内容。

## 构建与检查

完整仓库，Node 24、npm、Python 3、Chromium、Python Playwright。仓库根目录执行以下命令。首次构建会用 viewer/package-lock.json 在 .build 下安装 npm 依赖。

```sh
python viewer/v097/build.py
python viewer/v097/test_speed.py
python viewer/v097/regression.py
sha256sum -c viewer/v097/MANIFEST.sha256
python viewer/v097/serve.py
```

build.py 在 .build 内复用 R24 与 linked04 打包脚本，给三份车型配置注入 maxSpeedKmh。speed.js 管理刻度和限速，build.py 接入设置恢复、模型载入和速度更新。冻结的 viewer/src、studio/rs04、R24 和 v0.9.6 均保留。原版可从 [v0.9.6](../out/RailwayViewer_v0.9.6.html) 打开。

serve.py 沿用 RS04 的受限页面与 Cycles 服务。仅在私有 Cloud Preview 或可信环境使用 3000 端口。/#rs1、/#gg1、/#rx 指向新 Viewer，/studio/ 为 R24 摄影棚。若本地留有上一轮对照 HTML，/compare/ 继续可用。
