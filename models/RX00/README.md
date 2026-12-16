# Railway Viewer · RX-00　|　Phase 0

这是测试可动结构和导出流程的样车。外壳、尺寸、车灯、轨道和颜色均为示意，不可用作 GG1 的历史尺寸依据。

## 离线查看

解压后用 Edge 或 Chrome 打开 out/RailwayViewer_v0.1.html。网页所需的 Three.js、模型和配置已内嵌，可以只复制这一份 HTML。需要 WebGL 2。初次加载较慢时等到样车出现。相机和模型静止时停止重复绘制，因此左下角会显示待机。

1. 点击「轮对」和「开始滚动」，默认 12 km/h。比较金色标线，同样的距离下小轮转得更快。拖动速度滑块会直接开始转动，调回 0 可停下。切换前进和倒退可检验有符号的累计距离。高速时可能出现车轮倒转的视觉混叠，建议低速检查。
2. 点「隐藏车身」和「俯视」，拖动转向滑块。青色主车架共用中央铰接点，橙色导轮架还有相对转角。点「回正」清零。这里只展示联动，网页轨道随姿态示意变形。
3. 点「弓架」观察 B 端，用两根滑块分别测试。0% 表示机械收拢姿态，滑块按开合角比例控制。点「透视」查看两端。A 是带橙色端带的一端，B 是三斜纹的一端。
4. 点「正面」检查前灯，旋转至另一端检查后灯。灯光采用发光材质，无照射光束。灯与弓操作会自动显示车身。
5. 鼠标左键旋转、右键平移、滚轮缩放。触屏支持单指旋转、双指缩放和平移。视口右上角依次为自动环绕、视角复位和全屏。标题栏最右侧可收起控制面板。

## Blender

在 Blender 4.3.2 打开 out/TestLocomotive.blend，选中根空物体 RX00，在 Object Properties → Custom Properties 中调整 distance_m、steer、pantoA、pantoB、lightA、lightB。可在这些属性上插入关键帧。灯光需用材质预览或渲染查看。Blender 里放置了独立的直轨作为参照。GLB 是不带驾驶逻辑的初始姿态，含车体节点和轴心，不含轨道或动画片段。网页控制独立于 Blender 的 Drivers。

## 从源码重建

已测试工具链为 Blender 4.3.2、Node 24、Python 3。安装 Node 依赖需要联网，查看成品无需联网。让 blender 命令可用，或将环境变量 BLENDER 指向本机可执行文件。以下命令在解压后的根目录执行，会替换 out 下的生成文件，请先另存手工改过的工程。

```sh
npm ci
python build.py
```

单独重打网页可用 node src/pack.cjs。若手工编辑了 Blender 源工程并保留节点接口，运行 blender -b out/TestLocomotive.blend -P src/snapshot.py，再打包网页。src/vehicle.json 的变化需要同步重建。脚本只导出 RX00 和其下级物体。

## 测试命令

```sh
python src/inspect_glb.py
blender -b out/TestLocomotive.blend --python-exit-code 1 -P src/test_blend.py
python -m pip install playwright
python -m playwright install chromium
python src/verify.py
```

也可设置 CHROME 为本地 Chromium 可执行文件路径。浏览器测试在离线模式运行，会在当前目录生成预览截图。three 的 MIT 许可见 THREE-LICENSE.txt 和网页内嵌注释。
