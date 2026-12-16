# Railway Studio v0.1 ｜ GG1 #4935

2026-12-14 · 基于 P252 冻结母版的独立摄影工程。Blender 4.3.2、Cycles、1920 × 1080。无外部贴图依赖。直接打开 Railway_Studio_v0_1.blend 即可，网页 Viewer 与母版不受影响。

## 手动调整

1. 打开工程，使用小键盘 0 进出相机视图。Z 菜单切换 Rendered 查看照明，F12 正式渲染。图像编辑器中使用 Alt + S 另存结果。
2. 在 Outliner 展开 Railway Studio 0.1。选 Product camera 调整焦距和光圈，移动 Focus 空物体改变焦平面。可在相机视图按 N，进入 View，启用 Camera to View 后拖动视角，构图完成后关闭。
3. 01 Key 为暖主光，02 Fill 提亮车侧，03 Rim 勾勒车顶，04 Strip 为长条柔光箱。05 Wall wash 塑造弧形背景，06 Nose 照亮车头。选中灯具在数据属性中调 Power、Color 和尺寸，G 移动，R 旋转。
4. 车壳材质 Brunswick green • study 的 Principled BSDF 可调 Coat Weight、Coat Roughness 和 Roughness。金线与底漆共享贴图，路名等独立金属材质可单独调整。原车窗仍为深色不透明玻璃。PRR4935 根对象保留运动属性。
5. 使用副本另存自己的构图。当前文件打开时为实体预览，最终光照以 Cycles 为准。128 为采样上限。默认无降噪，支持 OpenImageDenoise 的本地 Blender 可自行启用。

## 用 JSON 重建

外部 Studio.json 是可复用的输入预设。工程内的同名文本块是拍摄时快照。手动调整不会自动写回 JSON。编辑外部 JSON 后在解压目录运行以下命令，需将 blender 加入 PATH 或改用其完整路径。

```sh
blender -b Railway_Studio_v0_1.blend --python-exit-code 1 -P studio.py -- Studio.json proof
```

proof 生成 45% 尺寸的快速构图样片。删除末尾 proof 就会按 JSON 重建并覆盖同目录的摄影棚工程和 GG1_Studio.png，先备份手调版本。也可将输入 blend 换成原 P252 母版路径，输出位于 JSON 所在目录。此脚本依赖 P252 的节点、材质和测试轨道命名。

- position、target、focus 使用 Blender 世界坐标，单位米，+X 朝 A 端，+Z 朝上。target 是镜头朝向，focus 是对焦位置。
- lights 每行依次是位置、照射目标、功率 W、宽 m、高 m、线性 RGB。重建时灯面朝向照射目标。
- metals 每项为金属度和粗糙度。paint 的 coat 为清漆权重。backdrop 控制地面与弧形墙。exposure 使用 EV。
- pose 的 pantoA/B 取 0 到 1，lightA/B 取 0 或 1。摄影轨为直线，steer 保持 0。
- check.py 用于重开首版文件核对原始配置。在调整参数前运行 blender -b Railway_Studio_v0_1.blend --python-exit-code 1 -P check.py。
