# Railway Simulator · v0.1.0 GD01–03

这是独立的 Godot 4.7.2 标准版工程。当前用静态机车检查资产、光照、相机和轨道，行驶、机械联动、编组和牵引物理尚未接入。Viewer v0.9.7 与 Studio v0.4.0 仍可独立使用。

## 直接体验

下载单文件 RailwaySimulator_GD03.html，用支持 WebGL 2、WebAssembly 和 DecompressionStream 的近期 Chrome 或 Edge 打开。文件包含 Godot Web 运行时和两车模型。首次启动需解压并编译着色器。若浏览器禁用本地页面或 WebGL，请使用下方的原生工程。

完整工程 ZIP 已含两台原车 GLB。解压后在 Godot 项目管理器点「导入」，选 project.godot。等首次资源导入完成，按 F5 或点右上角运行项目。场景由脚本在运行时生成，编辑器初始只显示 Railway 根节点。无需 Blender、Python 或导出模板即可在编辑器运行。

| 操作 | 控制 |
|---|---|
| 选择 RS-1 / GG1 | 右上按钮或 1 / 2 |
| 全景、侧面、端面、俯视、A 端车钩 | 下方五个按钮 |
| 旋转、平移、缩放 | 左键拖动、右键或中键拖动、滚轮 |
| 触摸 | 单指旋转，双指平移与缩放 |
| 回到全景 | 双击场景、R 或全景按钮 |
| 柔光 / 暖阳 | 右上灯光按钮或 L |
| 隐藏 / 恢复界面 | H，Esc 也可恢复 |

## 模型与渲染

- 轴向沿用 GLB 的 +X 朝 A 端、+Y 向上。轨顶 0 m，两股轨头各宽 70 mm，内距 1,435 mm，直线展示轨长 54 m。轨枕、垫板和道钉使用 MultiMesh，模型采用原始面数，关闭自动 LOD 与几何压缩。
- CNW1066 R24 保留 167,124 三角面、404 个网格实例和 22 种材质。PRR4935 P253 保留 164,342 三角面、639 个网格实例和 31 种材质。原始彩色图集均为 4,096 × 2,048。两端车钩高 0.88 m。相机依照各车的实际车钩坐标对焦。
- 采用 Compatibility 渲染。GLB 中 RS-1 的 Glass • smoke blue 未写入底色，默认显示纯白。运行时仅对这块玻璃使用烟蓝色 #233a43 近似，未改写 GLB。光照、地面、道砟为展示近似，未做历史色彩标定或移植 Viewer 做旧层。
- 主脚本 main.gd 负责场景、相机和输入。hud.gd 提供中文界面。track.gd 与两份 gdshader 生成轨道和环境。按键提示适用于桌面，窄屏建议横向查看。

## 从仓库复现

仅从仓库全新检出时需要 Python 3。先在 simulator 目录运行下列命令，prepare.py 会按 models.sha256 从仓库复制原模型并核对字节。ZIP 中已含副本，省略复制即可。

```sh
python3 prepare.py
godot --headless --import
godot --headless --script tests/inspect.gd
```

有图形显示时可以把 RAIL_SHOTS 环境变量指向已存在的绝对目录，去掉 --headless 运行同一检查，会输出每车五张 PNG。train0 为 RS-1，train1 为 GG1，view0–4 对应界面从左至右。

导出 Web 时使用 Godot 4.7.2 标准版的匹配 Web 模板。offline.py 只适配此版本的单线程模板。生成的 HTML 内嵌引擎与 PCK，不依赖托管服务。

```sh
mkdir -p build
godot --headless --export-release Web build/index.html
python3 offline.py build build/RailwaySimulator_GD03.html
```

模型与涂装沿用原项目资产。Godot 遵循 [MIT 许可](assets/Godot-LICENSE.txt)，依赖许可见 [Godot notices](https://godotengine.org/license/)。中文界面使用 Noto Sans CJK SC 的字形子集，见 [SIL OFL](assets/OFL.txt)。扩展界面文案时需同步补充 assets/glyphs.txt 与 Label.otf。

## Windows x64 单文件版

下载 RailwaySimulator_GD03.exe 或解压 RailwaySimulator_GD03_Win64.zip 后双击其中的同名程序。仅需 EXE，已包含两台车、引擎和工程数据。此原型未签名，需要支持 OpenGL 3.3 的图形驱动。

复现时安装 Godot 4.7.2 官方 Windows x86_64 导出模板，先按上文导入工程，再使用 Windows x64 预设导出。以下最后一条只在 Godot 中检查 EXE 内嵌包，Windows 实机启动需单独验收。

```sh
mkdir -p build
godot --headless --export-release "Windows x64" build/RailwaySimulator_GD03.exe
godot --headless --main-pack "$PWD/build/RailwaySimulator_GD03.exe" --script "$PWD/tests/inspect.gd"
```
