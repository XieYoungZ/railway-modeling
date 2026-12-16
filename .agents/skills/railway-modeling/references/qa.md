# 几何、全行程抽样和视觉交付

在本技能目录运行，使用实际文件的绝对路径。先固定源版本、运行环境和待验部件。只运行本批相关的检查。失败时保留最小复现姿态，修复后用同一输入和邻近值回归。单次测试不能替代历史资料、实际安装关系或实机验收。

## 面数与局部几何

```bash
python3 scripts/check_glb.py "$GLB"
python3 scripts/audit_mesh.py "$GLB" --depth 3
python3 scripts/audit_mesh.py "$GLB" --node "$NODE" --closed
python3 scripts/audit_mesh.py "$GLB" --node "$NODE" --plane X+ "$X" --expect "$COUNT"
```

- 第一项仅需 Python 标准库。其余需要 NumPy。audit_mesh 默认按活动场景路径汇总，depth 从根算起，groups 为实例面数，unique_mesh_triangles 按 mesh 索引去重。组名相同会合并。记录两版总数、分组变化、重复实例及占比。仅在用户要求、明确硬上限或实测性能问题触发优化时，保留原版并先优化看不见的面、过密倒角和重复圆件，再看轮廓与贴花。共享网格能减存储，不会自动降低屏幕实例面数。分组深度不同或节点改名要先对齐。
- 加 --geometry 检查全部网格的局部三角面积与顶点法线方向。--node 可重复，精确选择唯一命名节点及其子网格。zero_area 为面积恰为零，degenerate 还包括低于阈值的面。排除退化面后，normal_conflicts 指至少一个角点法线点积非正，可能来自平滑或硬边。all_opposed 指三个点积均为负，需复核。默认退化或三角全反会使检查失败。--strict-normals 还会把单角异常与缺少法线视为失败。不要把法线提示直接算成可见破面。--min-area 单位是局部单位平方，默认 1e-12。--closed 按同一网格完全相同位置配对有向边。仅对预期封闭的实体启用，排除贴花和单面薄片。重合但独立的实体可能报多重边。
- 指定 --plane 时只选预期具有该平面的网格。用 X+、X-、Y+、Y-、Z+、Z- 表示**网格自身局部空间**的预期朝向，坐标带符号。三个顶点均距平面不超过 --tol（默认 1e-6）才计入。每个被选网格必须命中，--expect 指每个网格应命中的三角面数。检查 reversed_examples 的 primitive 和三角序号（从零开始）。曲面、负缩放、镜像、整体朝内、非平面自交另查 Blender 世界变换、Face Orientation 和近景。
- audit_mesh 只读常规未压缩 GLB 2 TRIANGLES，支持内嵌 BIN、索引或非索引、float32 位置及法线、字节步长。仅测基础网格，未应用骨骼、形变或节点变换。遇到压缩、GPU 实例或稀疏等不支持的输入，另导出未压缩副本并说明覆盖范围。退出 0 为所选检查通过，1 为发现问题，2 为输入或范围错误。不要用缺失检查代替通过。

## Blender 运动

只对可信工程，在独立后台进程操作。脚本不保存 .blend。把每条运动链的约束写到工程内 JSON，例如一根滑杆与滑块，以下名字和公差须按项目替换。

```json
{
  "root":"Vehicle",
  "controls":{"stroke":[0,0.25,0.5,0.75,1]},
  "mode":"product",
  "joints":[{"left":["Rod",[0.4,0,0]],"right":["Slide",[0,0,0]],"limit":0.0001}],
  "pairs":[["RodMesh","GuardMesh"]],
  "travel":{"slide":{"point":["Slide",[0,0,0]],"minimum":0.15}}
}
```

```bash
blender -b "$BLEND" -t 4 --python-exit-code 1 -P scripts/sweep.py -- "$PLAN"
```

- root 使用场景中的对象名，controls 对应根对象已有的数值自定义属性，各自至少两个不同的合法值。使用米制工程。product 遍历组合，先算组合数。zip 仅逐行配对等长数组。按风险加密间隙最小处、方向反转处、死点和极限附近。独立输入需检查单独、同时、相反及复位。只检查一个主控时另一个保持明确基线。
- joints 是两端各自的对象名及局部点，limit 是世界距离上限。travel 从首姿态量最大位移，用于防止冻结的闭链误过。旋转件用偏离轴心的点。给每条独立运动链设置有依据的最低行程，另确认所有控制均有响应。对有关键帧、模拟或按时间驱动的机构另写时间采样。
- pairs 只放预期完全分离的网格对象，按评估后世界三角面用 BVH 测表面重叠。无子树递归、完全包含检测、间距阈值或连续碰撞保证。合法销轴接触与待检外廓合在同一网格时，拆测试代理或按接触区域过滤，记录排除位置。不要忽略整个组件。输出 SWEEP 里包含前五项异常。分别记录最坏误差、可见位置、未覆盖的组合与环境。

## 视觉与运动交付

优先采用项目已有的标准镜头。没有时用下列固定世界空间正交相机，单位按工程，span 控制画幅。对比版和新版共用同一 JSON、软件版本、姿态、光照、分辨率与采样。脚本替换灯光、世界和相机，保留模型和场景中的其他可见物。检查地面与旧背景是否遮挡。

```json
{"root":"Vehicle","eye":[4,-6,4],"target":[0,0,2],"span":3,"size":[960,640],"samples":8,"poses":[{"stroke":0},{"stroke":0.5},{"stroke":1}]}
```

```bash
blender -b "$OLD" -t 4 --python-exit-code 1 -P scripts/review.py -- "$VIEW" "$OUT/before"
blender -b "$NEW" -t 4 --python-exit-code 1 -P scripts/review.py -- "$VIEW" "$OUT/after"
montage "$OUT"/before/*.png "$OUT"/after/*.png -tile 3x2 -geometry +2+2 "$OUT/compare.png"
```

使用新目录，输出含实际输入 poses.json。上例拼版上旧下新，各三帧，其他数量调整列数。先看原反馈机位，再看反面、安装面与整车比例。提供标明版本和顺序的近景。需视频时为新版另建按时间排列的密集 poses，每帧保持同一组属性，给出帧率与演示时长。用实际几何驱动渲染，不用两张图插值。可用以下方式编码已渲染的偶数尺寸图片。

```bash
ffmpeg -n -framerate 24 -i "$OUT/motion/%04d.png" -c:v libx264 -pix_fmt yuv420p -movflags faststart "$OUT/motion.mp4"
```

检查首尾帧、最大行程与过渡、画幅裁切和播放速度。演示时长不等于实车速度。专项检查之外还需核对目标 Viewer 的导入、控制、材质和交付件哈希。
