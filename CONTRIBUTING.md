# Railway Modeling · GitHub 开发、备份与发布

公开仓库 [XieYoungZ/railway-modeling](https://github.com/XieYoungZ/railway-modeling) 的 `main` 是日常开发和继续工作的默认分支。已发布版本通过原有 Tag 回退。Cloud 工作区保留本轮修改，只有推送成功的 Git 记录才会出现在 GitHub。以下为项目约定，GitHub 端的分支保护、定时备份和自动发布需单独配置。

[维护入口](docs/development/README.md) · [项目规划](docs/planning/README.md) · [玩家指南](docs/play/README.md)

## 开始与交接

1. 读 [AGENTS.md](AGENTS.md)、[根状态文档](Railway_PROJECT_STATUS.md) 第 2、4、6、8、9 节及 [Railway Modeling Skill](.agents/skills/railway-modeling/SKILL.md)。核对当前任务、车型、版本和允许的操作。
2. 检查 `git status -sb`、`git remote -v`、`git rev-parse HEAD` 和 `git ls-remote origin refs/heads/main`。保留未提交修改。续作先核对本地与远端 `main` 的提交。远端有更新时先比较差异，避免覆盖本地工作。
3. 日常迭代直接在 `main` 上完成。需要隔离实验或协作评审时，临时分支使用 `simulator/<任务>`、`model/<车型>-<任务>`、`viewer/<任务>`、`studio/<任务>` 或 `chore/<主题>`。临时分支按可独立验收的改动组织 PR。二进制工程由一个分支负责，冲突时保留两份副本，在选定基线上重放脚本并复验。
4. 模型在 `work/` 中复制完整的相关源目录后开发。冻结母版、Studio 原件及 `rollback/` 保持原样。RS-1 保留 `cab_dx=0`。仅将验收所需的新版本源文件、脚本、依赖清单、授权说明及精简 QA 纳入提交。避免暂存整个工作目录、凭据、依赖缓存或备份包。
5. 交接时记录工作分支、基线 SHA、改动、测试、未验项和回退点。用户说“更新 GitHub”时，检查本轮相关改动并提交、推送到 `main`，核对远端 SHA。用户指定其他目标时按其指定范围执行。创建 Release 需单独授权。未推送的工作要注明位置，跨环境前另存补丁和新增二进制文件。合并后核对远端 `main` 的实际 SHA。

### 云端提交身份

Git 作者、提交者与 GitHub 登录身份分别核对。代表仓库所有者本人提交时，先确认 GitHub 登录为 `XieYoungZ`，再检查 `git var GIT_AUTHOR_IDENT`、`git var GIT_COMMITTER_IDENT` 和带说明标签的署名。使用该账号的 GitHub noreply 地址，身份配置限当前仓库。新检出需重新核对，避免直接继承云端全局配置。其他贡献者保留自己的真实身份。

## 验证与验收

| 范围 | 检查与证据 |
|---|---|
| 初始迁移 | 在独立的 `dadd907` Checkout 运行 `python tools/verify_migration.py`。保留原 `MIGRATION.sha256`，后续文档修改也会触发初始快照差异。 |
| Simulator | 按 [工程说明](simulator/README.md) 从干净目录准备模型，执行 Godot 导入、静态检查和运动检查。构建文件留在忽略目录，分发前另行验收。 |
| 模型 | 在副本用 Blender 4.3.2 重开、确认贴图及驱动、导出 GLB。用 Skill 的 `check_glb.py` 和 `audit_mesh.py` 核对节点、材质、三角面。涉及运动时附行程及复位结果，涉及外观时附同机位对照。 |
| Viewer | 记录 Node、npm、lockfile、HTML 与三车 GLB 的 SHA-256、跟轨采样和浏览器结果。更新外部 GLB 后重新打包，并验证内嵌数据。 |
| Studio | 独立记录所用车型版本、相机、灯光、Cycles 设置及样片。Studio v0.1 保留 GG1 P252。 |
| 同步前 | 检查 `git status --short`、`git diff --check`、暂存清单和二进制体积。使用临时分支时，用 [PR 模板](.github/pull_request_template.md) 列出实际证据及回退版本，经用户验收再合并。 |

### 在 Cloud 复验 Viewer v0.9.4

由 Codex 在仓库根目录执行。新 Checkout 使用 Node.js 24，按锁文件安装。已有环境可直接复验。`npm ci` 会重建该目录的 `node_modules`。

```sh
(cd viewer && npm ci --no-audit --no-fund)
python tools/verify_viewer.py --browser
```

脚本把 Viewer 和已安装依赖复制到临时目录，排除目标 HTML，重新运行 `src/pack.cjs`。逐字节比对发布版，核对三车内嵌数据与 Viewer 清单，再执行 `sweep094.mjs`。设置 `CHROME_BIN` 可选择 Chromium，默认路径为 `/usr/bin/chromium`。浏览器回归需要 Python Playwright，通过本机回环 HTTP 运行 `test094.py` 和 `route094.py`。临时截图随测试目录清理。省略 `--browser` 可仅验构建及采样。

此命令复现冻结的 v0.9.4。开发新版本时先在独立副本生成候选文件，评审预期差异，更新版本对应的打包目标、测试入口和清单后再从干净目录复建。保留旧发布版及其清单。禁止为了让检查通过而直接覆盖历史哈希。

## 发布与回退

1. Simulator、Viewer、模型、Studio、Skill 分开版本化。保留早期的 `v0.1.0-alpha.1` 和首盒里程碑 `v0.2.0-mvp`，后续 Tag 采用 `simulator/vX.Y.Z`、`viewer/vX.Y.Z`、`model/<车型>/<母版号>`、`studio/vX.Y.Z`、`skill/vX.Y`。在 Release 说明中写明实际组合，例如 RS-1 P1 对应 R12，R13、R14 是验收步骤。
2. 在已验收的精确 Commit 上创建 annotated tag。需要发布时先建 Draft Release，附变更、已知限制、兼容矩阵、回退 Tag 或 SHA。按组件提供离线 HTML、GLB、可编辑工程包、源码与授权说明、QA 摘要及 `SHA256SUMS`。清单只涵盖交付资产，不含清单自身。
3. 在空目录核验附件校验和及解压内容，再发布。发布后核对 Tag 指向和下载件。已发版本发现问题时保留原 Tag，发布修正版。需要回退时从已知良好的 Tag 或 SHA 在独立分支恢复匹配的模型与 Viewer，复测后通过 PR 合并，避免改写共享历史。

## 备份与恢复

每次正式发布、迁移或大批二进制替换前保存恢复点。日常工作用已授权的远端分支同步。里程碑另存一份独立于 Cloud 和 GitHub 的加密备份，例如用户控制的离线磁盘。GitHub Releases 与同一仓库共用访问权限。

**备份范围**　用全新、非浅的完整仓库镜像收齐远端分支和 Tag。在仓库之外的新目录执行以下命令，目录名带日期和版本。下面使用 Cloud 的 Git 与 GNU coreutils。

```sh
git clone --mirror https://github.com/XieYoungZ/railway-modeling.git source.git
git -C source.git fsck --full
git -C source.git bundle create ../railway.bundle --branches --tags
git -C source.git bundle verify ../railway.bundle
git -C source.git for-each-ref --format='%(objectname) %(refname)' refs/heads refs/tags > refs.txt
sha256sum railway.bundle refs.txt > SHA256SUMS
```

**补充资产**　Git bundle 保存所选 Git 引用及可达历史。单独保存 Release 附件和说明、未推送的分支或补丁、必要的未跟踪文件和需保留的 Issue/PR 记录。若以后启用 Git LFS，另行取回并备份全部 LFS 对象，恢复时核对实际文件。对补充资产单独计算哈希。临时缓存、Token、私钥不入包。

**恢复演练**　在新的空目录使用备份及清单。核对所有引用、目标 Commit 和工作树内容。

```sh
sha256sum -c SHA256SUMS
git clone --mirror railway.bundle check.git
git -C check.git fsck --full
git -C check.git for-each-ref --format='%(objectname) %(refname)' refs/heads refs/tags > restored-refs.txt
cmp refs.txt restored-refs.txt
git clone --branch main railway.bundle restored
git -C restored rev-parse HEAD
```

按恢复版本运行适用的模型清单和 Viewer 测试。记录备份日期、位置、SHA、校验结果及恢复演练结果。独立副本验证完成前保留上一次可恢复的备份。恢复目录先隔离检查，避免向原仓库镜像推送。
