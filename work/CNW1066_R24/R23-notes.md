# R22–R23 · 沿用的几何依据

## 证据与设计选择

- [C&NW #210，Jim Sands，1969](https://www.rr-fallenflags.org/cnw/cnw210ajs.jpg) 和 [#1080，Robert Anderson，1969](https://www.rr-fallenflags.org/cnw/cnw1080dsa.jpg) 的长罩端斜视能辨认突出驾驶室墙面的窗盒、上下沿和朝长罩的竖向圆角玻璃。[#229，Tom Strauss，1966](https://www.rr-fallenflags.org/cnw/cnw229dsa.jpg) 从短罩端可见另一方向的窄窗。#229 为原 M&StL 车辆。两侧对称、两端都有窄窗是一种推定。
- [#1068，Warren I. Beckwith Jr.，1974](https://www.rr-fallenflags.org/cnw/cnw1068awb.jpg) 可见相似的窗侧轮廓。同组车晚期照片不用于还原出厂涂装。[#1081，Robert Anderson，1959](https://www.rr-fallenflags.org/cnw/cnw1081dsa.jpg) 侧窗外观有差异，支持保留 R21 回退。没有能确定 #1066 出厂时窗盒规格的专属详图。
- [ALCO-GE TP-600 第 214–215 页，Fig. 3-2](https://www.rr-fallenflags.org/manual/TP600-02.pdf#page=14) 将 20 标为供暖水箱或燃油箱，24 为蓄电池，25 为下部燃油箱。对照 #1080、#1081 可辨别圆端箱和靠长罩的方箱。R07 至 R22 把油水两箱叠在两架中间的近似布局已在 R23 更正。
- [第 220–221 页，Fig. 6-2](https://www.rr-fallenflags.org/manual/TP600-02.pdf#page=20) 的 5–8 为下箱附件，9–12 为上箱附件。供暖时上箱盛水。下箱溢流、上箱排放和上箱溢流均标 L.S.，本版面向长罩把 +Y 作为左侧。上箱两根管在左侧成对布置。管径使用 1½ 和 2 英寸的名义尺寸表现。走向、卡箍位置及数量为建模估计。
- [手册第 202 页](https://www.rr-fallenflags.org/manual/TP600-02.pdf#page=2) 的 800 + 800 US gal 是有锅炉时的通用配置。本版保持 Phase 0 的供暖假设，未用近似包络验证液体容量，也未模拟内部流路。图纸和照片只引用链接。

## R22 · All-weather cab windows

Model/R22.py 把 R21 原双扇沿各自外法线平移 173 mm。保留 1210 × 775 mm、轨面到窗顶 3611 mm、窗台及窗墙关系。每侧两片 116 × 634 mm 圆角玻璃朝 ±X。增加 SashHood、SashLip、压框、橡胶密封、紧固件和底部三角托。延用不透明玻璃，未做内饰或开窗动画。

驾驶室壁半宽 1480 mm，原车顶半宽 1524 mm，窗盒最外缘半宽 1704 mm。实测整车附件外宽 3408 mm，比通用 3048 mm 宽度每侧超出 180 mm。母体未缩放。Model/verify.py 在原长宽高检查之外单独限定了突出的附件区域。这是照片造型候选，未作原厂限界合格判定。R22 共 154,740 三角面、399 节点、22 材质。

## R23 · 下部设备

Model/R23.py 保持 Chassis 与旧附件原点，通过局部逆变换只替换 38 个近似箱体和吊件网格，保留原名、父级和变换。旧节点的原点可能与更新后的几何中心不同。新增 24 个固定网格，保留 R22 全部窗件及 R21 转向架、R19 车端、R18 侧梯。X 正向指长罩，Z=0 为轨面。

| 组件 | 模型布置 |
|---|---|
| Fuel_tank | X 为 −2.084 到 +0.082 m，圆端横置壳体、包边、填口、液位表、侧塞、底阀和溢流管 |
| Water_tank | 以 X=−3.735 m 为中心，在实心驾驶室下部保留定位体，外露加注口、液位窗和底部管组 |
| BatteryCase | X 为 +0.361 到 +2.009 m，独立开盖缝、锁扣、通风细节、线束和固定件 |
| Tank_saddle、Tank_hanger、Strap_foot、FrameRail | 横梁、吊架、下托、加强板、铆接及管卡。底架部件均不随轮对转动 |
