# Railway Studio v0.4.0 · RS03 与 RS04

## 选车和取景

在 Viewer v0.9.6 中选择车辆，点顶栏的 **Studio**。独立 Studio 默认展示 GG1，取景栏的车型菜单也能切车。左上角「返回 Viewer」恢复原场景。手机显示「← Viewer」。F 切换沉浸，Esc 退出沉浸。每台内置车有五个专用机位，用缩略图或 1–5 切换。拖动旋转、滚轮推拉、右键平移。按 G 显示三分网格。

| 车辆 | 摄影资产 | 第五机位 | 可调金属材质 |
|---|---|---|---|
| C&NW RS-1 #1066 | CNW1066 R12 | 驾驶室 | 黄铜配件 |
| PRR GG1 #4935 | PRR4935 P253 | 受电弓 | 金色铭文 |
| RX-00 | TestLocomotive | 受电弓 | 阳极氧化件 |

内置车型与 Viewer 使用相同 GLB。摄影采用原始直轨姿态。行驶、做旧、弯道、灯号和动态受电弓状态留在 Viewer。切换内置车型时分别记住相机、灯光、材质和输出选项。若在摄影棚里换车，返回后 Viewer 的车辆不变。刷新前请导出 JSON。

通过 Viewer 导入的外部 GLB 仅在浏览器中按包围盒缩放展示，可调相机、灯光和背景，使用 WebGL 导出。没有专用漆面映射、骨架同步和 Cycles 服务。页面不会上传该文件。需要拍摄内置车型时，直接用车型按钮选择。

## 输出和复用预设

- 顶栏 **4K · PNG** 可选 720p、1080p、1440p、4K 和 8K。保留无损 PNG、JPEG 画质 50%–100% 与 16∶9 无白边 PDF。PDF 内嵌 95% 画质的 JPEG。8K 建议使用有足够显存的桌面浏览器。
- 取景栏 **JSON / Cycles → 导出 JSON** 保存当前相机与场景。**导入 JSON** 恢复内置车型、机位、当前取景、景深、六灯、背景、摄影轨、漆面、分辨率和格式。可使用 presets/ 中的四个示例。无效文件会被拒绝。
- Cloud Preview 中可点 **试拍**，按 960 × 540、24 samples 生成一张 PNG，点样片下载。**下载 .blend** 直接获得含图集和灯光的 Blender 工程，按 F12 用所选尺寸渲染，默认 128 samples。服务仅在点击后接收摄影参数。试拍与生成工程共用一个工作槽。
- 离线 HTML 可在启用 WebGL 2 的 Chrome 或 Edge 单独运行。浏览器导出和 JSON 不依赖服务器。Cycles 需要 Cloud 服务或本地 Blender。若使用完整 ZIP，先解压，打开 Blender 目录下的样例工程即可手调。

## Blender 手调后回到网页

1. 用 Blender 4.3.2 打开生成的工程。选择 Product camera 调焦距、光圈及对焦距离，调整灯光、背景和车漆。保持 36 mm 水平传感器、透视投影、16∶9 画幅、零镜头偏移和水平地平线。
2. 保存到可写目录。在 Scripting 工作区的 Text Editor 里选取工程内的 **Export Studio JSON.py**，手动点 Run Script。只在自己信任的工程中运行。脚本在工程旁新建 JSON，文件名冲突时追加编号。无需开启自动执行。
3. 回网页导入新 JSON。位姿采用位置和镜头朝向，焦平面沿光轴计量。灯具支持位置、朝向、功率、尺寸、颜色和渲染开关。导出以第一种车漆的参数代表整组，摄影轨开关以 Rail head 为准。

此协议只交换网页支持的设置。相机滚转、矩形灯绕自身法线的旋转、自定义节点和新增物体不随 JSON 返回。更改灯具或材料名称可能破坏映射。网页颜色控件以 8 位 sRGB 表示，任意线性颜色可能有舍入差异。请保留手调工程。

## 技术约定

railway.studio/1 使用 Blender 世界坐标和米制，+X 朝 A 端，+Z 向上。映射到 Three.js 时为 (x, z, −y)。相机使用 36 mm 水平画幅，焦距以 mm 计，对焦距离以 m 计，曝光以 EV 计。灯光采用瓦、米和线性 RGB。WebGL 用面积光、固定方向阴影和近似景深。Cycles 使用 AgX、物理景深和光线追踪，反光、阴影、噪点和明暗可能不同。旧 Studio v0.1 的 Studio.json 及 GG1 P252 工程沿用原有工具。

## 本地工具与复验

在本目录运行下列命令，使用新的输出文件名。脚本在独立 Blender 后台进程运行。输入模型固定来自 models/ 或仓库 viewer/out/，不接受 JSON 提供的路径。完整 ZIP 的工具在 Tools/ 目录，示例预设也在该目录中。

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P cycles.py -- scene presets/CNW1066.json RS1.blend
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P cycles.py -- export RS1.blend edited.json
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P cycles.py -- proof edited.json proof.png
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P cycles.py -- render edited.json render.png
```

在仓库中，node pack.cjs 读取 stage.glb、三份 GLB 和实拍缩略图构建独立版。stage.glb 只包含从 Studio v0.1 临时副本用 export_stage.py 导出的弧形背景和五组摄影轨物件。缩略图需在调整机位后重新采样。联动版构建和复验步骤见 viewer/linked04/README.md。回退使用已发布的 Viewer v0.9.5 与 Studio v0.2.2。
