# Railway Viewer v0.9.5 · Railway Studio v0.2.2

下载 [联动版单文件 HTML](../out/RailwayViewer_v0.9.5.html)，用启用 WebGL 2 的 Chrome 或 Edge 打开。使用 Cloud Preview 时，浏览器也在本机渲染。页面不会上传导入的 GLB。

- 在 Viewer 顶栏点相机图标旁的 **Studio**，进入 GG1 #4935 摄影棚。Viewer 原有的「环境 → 摄影棚」继续用于车辆和运动展示。
- 在 Studio 左上角点 **← 返回 Viewer**。手机上显示 **← Viewer**。如果在沉浸取景中，按 Esc 或点右上角退出沉浸，再返回。
- 切换时暂停 Viewer 的里程推进、自动环绕和声音。返回后保留原车、导入的 GLB、相机、场景和做旧设置，继续此前的行驶状态。鸣笛和响铃会停止。
- 同一个页面内再进 Studio 时保留机位、调光和导出设置。刷新或关闭页面会丢失临时状态。Studio 固定使用 GG1 P252，Viewer 的 GG1 为 P253。两边独立取景，车辆与材质不会互相替换。

## 构建与验证

在仓库根目录运行以下命令。需要 Viewer 已按 lockfile 恢复的 Node.js 24 依赖。浏览器回归使用 Python Playwright 与 Chromium，可通过 CHROME_BIN 指定浏览器路径。

```sh
python viewer/linked/build.py
python viewer/linked/test_linked.py
```

构建脚本复制 v0.9.4 源码和三车 GLB 到临时目录，在源码上增加入口、帧循环暂停与 Web Audio 控制，然后调用原 pack.cjs。内嵌 [Studio 离线版](../../studio/rs02/RailwayStudio_v0.2.2.html) 作为 JSON 数据，首次进入才在全屏对话框中初始化 iframe。双方各用一套 WebGL 上下文，同页反复切换复用同一实例。低显存设备上，特别是 8K 导出时，建议使用独立版以减少内存占用。

原 [Viewer v0.9.4](../out/RailwayViewer_v0.9.4.html) 和 [Studio v0.2.2](../../studio/rs02/README.md) 可分别使用。旧版的构建与校验入口保持不变。联动测试结果见 [QA](QA.txt)。
