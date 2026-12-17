# Railway Viewer v0.9.6 与 Studio v0.4.0

联动版复用冻结的 Viewer v0.9.4 源码，在临时副本加入 v0.9.5 的暂停、声音与恢复逻辑，以及当前车型传递。进入 Studio 才创建 iframe。内置车型传递 ID，用户 GLB 在内存中传递，摄影棚不改变 Viewer 模型。

在仓库根目录构建。使用 Node.js 24、viewer/ 下已按 lockfile 恢复的依赖、Blender 4.3.2、Python Playwright 和 Chromium。详见 [Studio 说明](../../studio/rs04/README.md)。

```sh
(cd studio/rs04 && node pack.cjs)
python viewer/linked04/build.py
python viewer/linked04/test_linked.py
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P studio/rs04/verify_bridge.py
python studio/rs04/preview.py
```

默认只监听本机 3000 端口。在另一终端执行 python studio/rs04/test_studio.py /tmp/new-studio-test，测试目录应为新目录。Cloud Preview 通过已认证的 HTTP 端口启动 preview.py --host 0.0.0.0。根路径为联动版，/studio/ 为独立版。勿将未带鉴权的原始服务直接暴露在公网。对照旧版可打开 [v0.9.5 归档](../../docs/ARCHIVE.md#viewer-095)。
