# ALCO RS-1 · C&NW #1066 · R24

Phase 2 的 01–07 累计候选。以 92a4fc8 的 R12 P1 完整工程副本为起点，沿用 R18 左右侧入楼梯、R19 车端、R20 走行部、R21 缩窗、R22 凸窗、R23 底架。保留 cab_dx=0、轴位、父子关系和机械接口。正式 Viewer v0.9.6、Studio v0.4.0、R12 P1 及 GG1 P253 保持原样。

[可编辑 Blender](Model/CNW1066_R24.blend) · [内嵌贴图 GLB](Model/CNW1066_R24.glb) · [R23 回退](Model/CNW1066_R23.blend) · [交接](QA/Handoff.md) · [原始尺寸](Model/CNW1066_dimensions.json) · [凸窗和油水箱资料](R23-notes.md)

![R24 全车](QA/R24_whole.png)

| R23 | R24 |
|---|---|
| ![原驾驶室](QA/R23_cab.png) | ![早期运营方案](QA/R24_cab.png) |

## 07 · 配色与年代依据

[Phase 0](Model/CNW1066_Phase0.md) 目标为 1953–1960。没有找到可认证的 #1066 同期照片。此处是早期运营外观推定，保留 R23 的 Ball and Bar 作为另一方案。

- 主要参照 [Robert Anderson 拍摄的 #1081，1959](https://www.rr-fallenflags.org/cnw/cnw1081dsa.jpg)。深绿驾驶室下方为两行浅黄衬线字 CNW / 1066。长罩保留黄色检修门，去掉大号数字。长罩端增加 F 方向标，端面采用宽绿 V 纹与深底亮字号牌。短罩端 V 纹按对称推定。
- [#1080，1969](https://www.rr-fallenflags.org/cnw/cnw1080dsa.jpg) 辅证字标位置。[同组 #1068，1974](https://www.rr-fallenflags.org/cnw/cnw1068awb.jpg) 可见窗下车号，年代较晚，未照搬其徽标。[历史徽标变体](https://cnwvets.org/ball%26amp%3Bbar.htm) 不能确定某一台车的施涂日期。
- [C&NW 涂装资料](https://utahrails.net/cnw/cnw-roster-notes.html) 提供传统 Stagecoach Yellow 和 Candy Apple Green 的背景。选用 sRGB #F0B52B、#123F32 和字色 #F9CD62。颜色、字体、描边与位置均为视觉估计。照片仅作引用。
- Model/atlas24.py 用 Liberation Serif Bold 转轮廓，输出 4096 × 2048 SVG 和 PNG。Model/R24.py 调整漆面、玻璃、橡胶、铸铁、青铜及轮面 PBR。原五组贴图 UV 不变，SillPad 增加 F 字样。Studio 副本的 profiles.json 同步新材质名。Viewer 副本延用 R23 的四件底架做旧分区。两者缩略图沿用发行版。

## 复现和验证

从仓库完整副本的 work/CNW1066_R24 运行。先执行 `sha256sum -c SHA256SUMS`。重建会覆盖同名资产，在另一份副本内进行。依赖 Blender 4.3.2、Python 3、NumPy、Node 24、npm、Playwright 和 /usr/bin/chromium。已含所需图集，重新制图另需 FontTools、fontconfig、Liberation Serif Bold、Inkscape。原始 Janney 基件与依赖记录随 Model 目录提供，历史主线见仓库根目录。

```bash
# 可选，调整纹理或几何后运行
python Model/atlas24.py
bash batch.sh 24
python compare.py
for check in stairs_test mating clearance attachments; do
  blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P "$check.py"
done
# 在仓库的干净副本生成两份联动 HTML 和五组对照图
python integrate.py
for rev in 23 24; do
  blender -b --disable-autoexec Model/CNW1066_R$rev.blend --python-exit-code 1 -P shots.py
done
python review.py
python -B serve.py
```

服务使用 3000 端口。入口为 /#rs1、/studio/、/compare/。另开终端在同目录运行以下验证。

```bash
python smoke.py
python offline.py
python viewer_test.py
(cd preview/viewer && node sweep094.mjs)
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P preview/studio/rs04/verify_bridge.py
```

QA/compare.log 对比几何、节点、父级、UV 和文字方向。QA/R24_verify.json 记录原生与 GLB 回读。QA/results.txt 汇总侧梯、中立连挂、底架刚体转向及 Studio 校准。保守间隙只适用于 62 个底架件和 ±9° 偏航，未模拟悬挂、软管或车钩动态。接触图仍有六组旧电机和枢轴座未连通。窗盒外宽估计 3408 mm，车顶宽 3048 mm，未验证原车限界。玻璃不透明，无内饰。

三个单文件另行交付。云端 Chromium 限制 file://，offline.py 在断网上下文中拦截入口，注入交付的实际 HTML。用户设备双击和性能待验。离线版支持 WebGL，Cycles 需配套服务。Git 保留精选同机位样片，其余可用 shots.py 生成。恢复时按当前 PR 或 main 的实际 SHA 定位，回退涂装可直接打开 R23。
