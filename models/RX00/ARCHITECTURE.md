# RX-00 · 工程接口

## Level 2

src/vehicle.json 保存尺寸、轴距、控制范围与初值。距离以米计。Blender 的前方为 +X、左侧为 +Y、上方为 +Z，glTF 和 Three.js 的前方为 +X、左侧为 −Z、上方为 +Y。轨面为高度零点。A 为正向。所有标称尺寸只用于样车，未进行实车测绘。

src/model.py 创建带参数驱动的 Blender 工程。重新加载工程后 src/snapshot.py 评估初始姿态并导出 GLB。不要将 Blender Drivers 当作 glTF 动画。src/pack.cjs 用 esbuild 把 JavaScript、Three.js、GLB 以及配置内联到 src/template.html 中。src/bench.js 单独绘制实验台。src/viewer.js 负责输入、时间、相机和渲染。src/rig.js 查找一次节点，每帧用有符号累计距离驱动轮对。增加几何细节时保留父节点和局部坐标系。网页里车辆统计不包含轨道。

| 节点 | 约定 |
|---|---|
| RX00 / Body | 总根与可隐藏的车身，车顶件和灯跟随车身 |
| FrameA、FrameB | 原点在中央铰接点，两端反向偏航并共享横移 |
| PilotA、PilotB | 归属相应主车架，额外偏航量由轴距比例估算 |
| AxleAD0 等 | A/B 区分两端，D/P 区分驱动与导轮。节点 extras.radius_m 为滚动半径 |
| PantographA、PantographB | 局部中心在底座上方，L/R 两半各有 Lower、Upper，Shoe 单独保持水平 |
| LampA、LampB | 每端使用独立发光材质 |

Blender 的 distance_m 对应浏览器的 distance。浏览器控制台可调 window.rx.snapshot() 检查状态，先暂停再调用 window.rx.setPose({distance:3,steer:0.5,pantoA:1,pantoB:0})。正转按距离除以半径求弧度，GLB 本地绕 −Z 转动。steer 的范围为 −1 到 1，正值左转。pantoA 和 pantoB 取 0 到 1，插值到开合角 θ。上臂相对下臂的转角为负两倍下臂角，滑板相对底座的位移为 2L sin θ。测试物体置于原点，未做刚体求解。

## Level 3 路线

1. 独立新增轨道采样器，使用线路里程和轨道坐标系输出位置、切线、坡度与超高。先接入总根运动和按里程更新的轮对，再让相机跟车。替换随动的实验台轨道。
2. 以主车架中央连接点和各轮对约束求姿态，在 rig.js 用各组独立变换替换单一 steer 近似。核验内外轮轨接触、车体与轮对间隙，校核真实心盘高度和坐标。现有转向是姿态示意，非曲线通过能力验证。
3. 按两端弓架位置分别采样接触线，将目标滑板高度扣除车顶基准、底座和滑条偏移后反求 θ，限制在有效开合角内。为超限和无接触网区段设计状态。
4. 正式制作 #4935 前重新核实轮径、车架、轴距、车体轮廓及机构极限。保留无内饰和不透明窗材质方案。实际游戏导入还需另做格式适配和测试。
