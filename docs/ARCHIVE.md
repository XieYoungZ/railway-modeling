# 历史版本

[返回文档索引](README.md)

Studio RS02 目录保留 [v0.2.2](../studio/rs02/README.md)、构建源码和测试记录。以下两个早期单文件随 [RE01 基线](https://github.com/XieYoungZ/railway-modeling/tree/6a43ac45bdb171127badc518dfda027fcdc925b1/studio/rs02) 归档。清理工作目录可减少 34,548,561 字节，Git 历史仍保留原件。

| 归档文件 | SHA-256 |
|---|---|
| [v0.2](https://github.com/XieYoungZ/railway-modeling/blob/6a43ac45bdb171127badc518dfda027fcdc925b1/studio/rs02/RailwayStudio_v0.2.html) | d1893e9debc37b5c833cec6995d2d877f5fbc16043d9622857568366707f1821 |
| [v0.2.1](https://github.com/XieYoungZ/railway-modeling/blob/6a43ac45bdb171127badc518dfda027fcdc925b1/studio/rs02/RailwayStudio_v0.2.1.html) | c53ffdc5979f379fab0d856b16005b46a294e95028f5e7a9cbf959d26d6d9497 |

在包含上述提交的仓库根目录执行以下命令，可在独立目录恢复整个 RS02 及原始校验清单。浅克隆需先取回对应历史。

```sh
mkdir -p backups/rs02
git archive 6a43ac45bdb171127badc518dfda027fcdc925b1 studio/rs02 | tar -x -C backups/rs02
(cd backups/rs02/studio/rs02 && sha256sum -c MANIFEST.sha256)
```

Viewer v0.9.3 至 v0.9.6 仍被回归脚本、打包流程或校验清单引用。保留这些版本、冻结母版以及 rollback/ 内的独立恢复包。
