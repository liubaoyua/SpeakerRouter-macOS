# 发布 SpeakerRouter

在 macOS 安装 Xcode（Swift 6.2+）、CMake 3.15+ 和 Python 3.11+。
构建通用包需要支持 macOS arm64 和 x86_64 的工具链。发布到 GitHub 另需
GitHub CLI 登录项目维护者账号，并配置 origin 的推送权限。

## 只在本地打包

从仓库根目录运行，首次安装 Python 依赖需要网络。若默认 python3 已满足版本要求，可省略 PYTHON。

```sh
git submodule update --init --recursive
PYTHON=python3.13 ./Scripts/package-dmg.sh
```

脚本在 DerivedData/dmg-tools 内安装固定版本的 dmgbuild 及依赖，调用
build-app.sh 构建通用 Release，生成两种分辨率的背景并配置 Finder 布局。
先验证映像，再以只读方式挂载，检查资源、签名、两个架构、Applications
链接及图标位置。不会执行打包好的应用或安装驱动。

产物位于 `DerivedData/Releases/SpeakerRouter-X.Y.Z.dmg` 和同名
`.dmg.sha256`。重复打包会替换该版本的本地产物。卷标识、时间等可能变化，
同一份源码重新生成的 DMG 不保证有相同校验值。要核对已发布版本，请从
Release 下载原始文件。可在对应版本的源码和打包环境中单独运行
`./Scripts/verify-dmg.sh 文件路径`。

## 发布新版本

1. 在 main 上审核 `git status -sb` 和 `git log origin/main..HEAD`。
   更新 Packaging/SpeakerRouter-Info.plist 的 CFBundleShortVersionString
   和 CFBundleVersion，在 CHANGELOG.md 记录变化。只有驱动变更时才单独升驱动版本。
2. 参照上个版本编写 `Packaging/ReleaseNotes/vX.Y.Z.md`。更新说明中的版本、
   下载文件名、兼容性及实测范围。发布脚本会追加本次 DMG 的 SHA256。
3. 提交要发布的修改，确保工作区干净。运行以下命令即可测试、重新构建、
   只读验包、推送 main 和带注释的标签，并创建公开 Release 和附件。

```sh
PYTHON=python3.13 ./Scripts/publish-release.sh
```

发布脚本检查 origin、分支、工作区和现有标签，使用原子推送，禁止覆盖旧标签。
如推送成功后上传失败，保留本地 DMG 和校验文件，先用 `gh release view vX.Y.Z`
和 `gh release list` 检查草稿与附件状态。只补传缺失文件并核对校验值，
不要覆盖已发布的文件，不要重打标签。

## 官网与验收

GitHub Pages 使用 main 分支的 /docs，无需前端构建。官网通过 GitHub 最新
正式 Release 查询 vX.Y.Z 标签，只有同版本 DMG 和校验文件均可用时才整体切换。
API 受限时使用页面内的静态版本。若改变最低系统要求、架构或命名规则，
请同步更新页面。发布后从官网点击下载，核对本地及远程附件的 SHA256，
并在新环境分别验证首次打开、驱动安装和实际播放。签名完整性检查不能替代
Gatekeeper、Apple 公证或硬件测试。
