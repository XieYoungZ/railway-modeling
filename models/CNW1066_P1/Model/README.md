# C&NW 1066 · Phase 1.1 · R12 · 2026-12-15

主工程 CNW1066_R12.blend 和 GLB 已内嵌一张 4096 × 2048 sRGB 图集。R11 原有外观细节和机械骨架均保留。只支持 CAB_DX=0。R11 的侧视图另存为 baseline.png。

## 设计依据

- [UtahRails](https://utahrails.net/cnw/cnw-roster-notes.html) 的 Locomotive Paint 和 [CNW Vets](https://cnwvets.org/ball%26amp%3Bbar.htm) 的徽标沿革用于选择早期黄绿和 1944–1957 System。车号年代、1068 和 1081 照片的观察记录见 CNW1066_Phase0.md 第 1、2 节。本版未获得厂号 79589 的交付照。
- 以 1953 为目标。Stagecoach Yellow #F4B622 与 Candy Apple Green #104735 是显示近似值。两侧驾驶室徽标自行绘制，字体、星号、位置、长罩分门车号及两端双 V 纹均为造型推定。未经史料确认的布置可在 atlas.py 调整。双端号码板各两块，车头灯材质独立。
- atlas.py 负责色值、矢量绘制和栅格化。paint.py 将两个侧面分别投射到图集上下半区，右侧放端纹和号码。UV0 的同色区和重复号码允许复用，属于涂装投影，不适合作为独占光照烘焙图。运行时做旧应在车漆与文字之后叠加，排除玻璃与灯镜。未实测 Viewer。

## 复现

在解压副本运行。Blender 4.3.2、Python 3、Inkscape、Nimbus Sans Narrow Bold、Liberation Sans Bold、DejaVu Sans、Noto Sans CJK SC。若沿用随包图集，可跳过第一行。脚本覆盖同名输出。

```bash
python3 atlas.py
blender -b --factory-startup --python-exit-code 1 -P build.py
blender -b --factory-startup --python-exit-code 1 -P verify.py
blender -b --factory-startup --python-exit-code 1 -P readback.py
blender -b CNW1066_R12.blend --python-exit-code 1 -P views.py
python3 board.py
```

compare.py 使用 NumPy，参数为另存的 R11 GLB 路径。compare.log 记录局部三角形坐标、节点变换、图集与 UV 对比。audit.log 记录 GLB 几何检查。verify.json 和 test.log 覆盖原生及 GLB 两次回读、213 项外形值、四轮组独立滚转、每架 −9° 至 +9° 半度采样与复位、车钩和底架。离散测试不覆盖连续跟轨。glb_side.png 为直接导入 GLB 的侧视，side.png 为原生工程同机位。
