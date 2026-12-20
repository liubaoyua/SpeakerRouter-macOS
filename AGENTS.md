# SpeakerRouter 协作指南

## 开发与验证

- 涉及音频或驱动时先读 [CONTRIBUTING.md](CONTRIBUTING.md)。保持虚拟设备仅输出，实时回调中禁止分配、加锁、日志、文件 I/O 和 UI 操作。共享内存头变更要同步升级协议、应用和驱动。
- 从仓库根目录运行 `swift test` 和 `./Scripts/test-driver.sh`。后者在临时目录测试 HAL，无需安装。MediaRemote Adapter 是固定提交的子模块，缺失时用 `git submodule update --init --recursive` 恢复。
- 默认用独立构建目录和只读挂载验包。未经明确授权，不覆盖正在使用的应用或系统 HAL 驱动，不重启 Core Audio。启动测试副本也可能改变默认输出。制作截图优先使用示例数据并标明，避免启动真实音频路由。
- 分开报告自动化测试、构建、验包和真机结果。双架构检查不能证明 Intel 真机运行、首次打开、HDMI 实际调音或 AirPods 摘戴恢复。

## 打包与发布

- 先读 [发布流程](Documentation/Releasing.md)。当前采用免费开源、ad-hoc 签名、无 Developer ID、未公证的方案。除非用户明确改变方案，不购买会员。不要关闭系统安全保护或移除隔离属性。修改安全教程时复核 [Apple 官方说明](https://support.apple.com/zh-cn/102445)，区分无法验证开发者、文件损坏和恶意软件警告。
- 本地打包用 `PYTHON=python3.13 ./Scripts/package-dmg.sh`（Python 3.11+）。普通 `build-app.sh` 默认针对本机，DMG 脚本才会设置 `UNIVERSAL=1` 并验证主程序、两个助手、HAL 和 MediaRemote Adapter 的两个架构。
- 仅在用户明确授权公开发布时运行 `./Scripts/publish-release.sh`。它会重新打包、推送整个 main 和标签并创建公开 Release。先检查未提交文件及所有待推送提交。应用与驱动独立编号，勿机械同步。Release Notes 用中文。
- 发布中断时先查本地标签、远端标签、Release 草稿和附件。保留原始 DMG 和校验文件，重新打包会覆盖同名本地产物且 SHA256 可能改变。不要强推或覆盖已发布版本。

## 官网

- GitHub Pages 发布 main 的 `docs/`，开发文档在 `Documentation/`。保留 HDMI 显示器无法用 Mac 音量键调音的项目起源。网页演示只改模拟状态。
- `docs/site.js` 仅在 HTTPS 下查询最新正式 Release，需要 `vX.Y.Z` 标签、`SpeakerRouter-X.Y.Z.dmg` 和同名 `.dmg.sha256`。本地预览或 API 不可用时走 `docs/index.html` 静态链接。修改命名时同步检查下载、版本号、校验链接和命令。
- 发布后从[公网官网](https://liubaoyua.github.io/SpeakerRouter-macOS/)实际点击下载，核对下载件、Release 和本地发布件的 SHA256。页面可访问不等于附件可下载。
