# SpeakerRouter

<p align="center">
  <img src="Assets/IconSources/AppIcon-Transparent.png" width="128" alt="SpeakerRouter icon">
</p>

SpeakerRouter 是一个 macOS 菜单栏应用。它把系统声音发送到优先级最高的
可用输出设备，支持按应用独立调节音量，也能用系统音量键控制 HDMI、
DisplayPort 等设备的输出音量。

[项目官网](https://liubaoyua.github.io/SpeakerRouter-macOS/) · [下载 DMG 和 SHA256](https://github.com/liubaoyua/SpeakerRouter-macOS/releases/latest) · [图文安装指南](https://liubaoyua.github.io/SpeakerRouter-macOS/#install)

> [!IMPORTANT]
> 适用于 macOS 14 及以上，通用安装包包含 arm64 和 x86_64。应用使用 ad-hoc 临时签名，
> 无 Developer ID 签名，未经过 Apple 公证。请核对来源和校验值。若仅提示「已损坏」，请查看[安装排查](#damaged)。
> 若提示会损坏电脑或检测到恶意软件，请停止安装。参见 [Apple 安全提醒说明](https://support.apple.com/zh-cn/102445)。
> 虚拟音频驱动需要管理员授权安装。

## 界面截图

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Assets/Screenshots/audio-routing-dark.png">
    <img src="Assets/Screenshots/audio-routing.png" width="380" align="top" alt="SpeakerRouter 音频路由面板，显示当前输出、可用设备和各应用的独立音量">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Assets/Screenshots/device-settings-dark.png">
    <img src="Assets/Screenshots/device-settings.png" width="380" align="top" alt="SpeakerRouter 设置面板，显示设备顺序、分设备音量和驱动管理">
  </picture>
</p>

面板跟随 macOS 切换浅色和深色外观。截图使用示例设备与应用。

## 功能

- **菜单栏音频面板**集中显示当前输出、总音量、在线与离线设备，以及正在播放的
  应用。点设置图标可调整设备顺序与音量、设置登录时启动或管理音频驱动。
- **右上角声波**随实际输出的强弱起伏，静音或暂停后逐渐静止。面板隐藏、切到设置页
  或没有空间显示声波时，停止电平检测和动画刷新。
- **优先使用原生直通**可在设置中开启，默认关闭。设备支持系统总音量调节时，
  直接使用物理输出，保留设备自身音量，暂停应用音量和声波显示。其他设备继续中转，
  恢复中转总音量和已保存的应用设置。主面板显示当前路径和物理设备的标称采样率。
- **按应用调音量**支持 0–200% 独立增益、静音和恢复默认音量。可识别的应用
  会记住设置。滑杆中点为 100%，静音时滑杆变灰并保留音量值。
  系统音量键与静音键继续控制当前输出的总音量。
- **自动路由与手动锁定**支持内建扬声器、有线耳机、蓝牙、USB、HDMI、
  DisplayPort 和 AirPlay。自动模式使用优先级最高的在线设备，手动选中的设备
  会保持锁定直到断开或点「恢复自动选择」。每台设备各自记忆总音量。
- **AirPods 摘戴控制与恢复**会在摘下时暂停媒体，重新戴上时只恢复
  SpeakerRouter 暂停的播放，也支持用户手动恢复单耳播放。如果 AirPods 仍保持
  蓝牙连接，但重新戴上后音频输出仍未出现，且路由顺序允许回到该设备，
  SpeakerRouter 会在收到新的佩戴事件后尝试一次重连。自动续播会等到音频输出恢复。
- **音频保护和恢复**在混音后限制峰值，校正虚拟与物理设备的时钟漂移，并向
  macOS 上报输出延迟。改进了大批次音频写入时的缓冲处理，以减少断音。
  当前耳机断开时会先发出暂停命令，再切到后备输出。App 异常退出或心跳停止时，
  守护进程会恢复最近可用的物理输出。

## 系统要求

- macOS 14 或更高版本。
- 仅从源码构建时需要 Xcode 26 或兼容 Swift 6.2 的工具链和下列 CMake 工具。
- CMake 3.15 或更高版本，用于构建 MediaRemote Adapter。
- Apple Silicon 或 Intel Mac。
- 安装驱动时需要管理员权限。
- AirPods 佩戴检测需要蓝牙权限，不需要麦克风权限。

## 音频路径

```text
macOS 应用与系统声音
          │
          ▼
SpeakerRouter 虚拟输出：按应用调音量 → 混音
          │  共享内存环形缓冲
          ▼
总音量与静音 → 峰值保护 → AUHAL → 选中的物理输出
```

SpeakerRouter 在 macOS「声音」设置中提供虚拟输出，播放路由通过共享内存传输音频。
正常路由无需麦克风权限。更多实现细节见 [Technical Design](Documentation/TechnicalDesign.md)。

## 构建与测试

首次克隆时需要同时获取子模块：

```sh
git clone --recurse-submodules https://github.com/liubaoyua/SpeakerRouter-macOS.git
```

已有工作区可以运行 `git submodule update --init --recursive`。

```sh
swift test
./Scripts/build-driver.sh
./Scripts/test-driver.sh
./Scripts/build-app.sh
```

输出位置：

- App：`DerivedData/Products/SpeakerRouter.app`
- 驱动：`DerivedData/ManualBuild/SpeakerRouterHAL.driver`

`build-app.sh` 会构建通用架构驱动、MediaRemote Adapter、App、崩溃守护进程和
AirPods 重连助手，并对最终 App bundle 执行 ad-hoc 签名。构建过程不会安装 App
或修改系统驱动目录。

发布通用 DMG 时，另需 Python 3.11+。运行 `./Scripts/package-dmg.sh`，详见[发布流程](Documentation/Releasing.md)。

## 安装和使用

**v0.8.0 已实测**在全新 macOS 系统上首次打开应用，以及在 AirPods 原生直通和 HDMI 中转之间切换。

1. 校验下载的 DMG，双击打开，将 SpeakerRouter 拖入 Applications 文件夹，复制完成后推出磁盘映像。自行构建时可将 `DerivedData/Products/SpeakerRouter.app` 复制到 `/Applications`。
2. 打开 SpeakerRouter，点击菜单栏图标打开面板。
3. 点右下角的设置图标，在「音频驱动」里点「安装驱动」。已有旧版驱动时点「更新驱动」。
4. 通过管理员授权后，等待 Core Audio 服务恢复。
5. 在设置的「设备顺序与音量」中，用上下箭头调整自动路由的优先级。返回主面板后，
   点一台在线设备可手动锁定，锁定后点「输出设备」右侧的「恢复自动选择」即可解除锁定。

登录时启动仅会在 App 位于 `/Applications` 后注册。开发目录中的构建不会创建
持久登录项。

想让耳机直接播放，可在设置里打开「优先使用原生直通」。切换前请检查耳机自身音量。
如果需要单独放大某个应用，关闭该选项即可回到中转。面板中的 kHz 表示物理设备的
标称采样率，音源和中转采样率可能与它不同。

中转时，正在通过 SpeakerRouter 播放的应用会出现在主面板的
「应用音量」列表中。
使用滑块调节音量，点扬声器图标静音，点恢复图标回到 100% 并取消静音。
100% 保留原音量，150% 约为 +3.5 dB，200% 约为 +6 dB。多个应用同时放大且
混音超过输出余量时，峰值保护会暂时降低混音增益。能识别宿主的应用会按
Bundle ID 恢复设置。无法确认宿主的辅助进程各自显示，设置只在该进程的
音频连接内有效。

使用 AirPods 录音或触发快捷指令时若遇到短暂断音，请查看
[AirPods 播放中断排查](Documentation/Troubleshooting.md#airpods-playback-briefly-drops-when-recording-or-triggering-a-shortcut)。

<a id="damaged"></a>

### 提示「App 已损坏，无法打开」怎么办？

**如果提示「会损坏你的电脑」、检测到恶意软件，或系统自动将应用移入废纸篓，请停止安装，不要执行以下命令。** 参见 [Apple 对安全提醒的说明](https://support.apple.com/zh-cn/102445)。

如果仅提示「已损坏」，先从本项目的 GitHub Release 重新下载 DMG，核对同一版本的 SHA256。校验通过后，将新副本拖入「应用程序」并重试。

如果仍然报错，且你信任该副本、愿意承担跳过下载隔离检查的风险，可将下面两行一起复制到「终端」运行。第一行验证签名完整性，成功后第二行才会移除 SpeakerRouter 及其包内文件的隔离属性。临时签名不能证明开发者身份。

```sh
codesign --verify --deep --strict /Applications/SpeakerRouter.app &&
xattr -dr com.apple.quarantine /Applications/SpeakerRouter.app
```

命令成功后，从「应用程序」重新打开 SpeakerRouter。移除隔离属性无法修复实际损坏的文件。若校验失败、命令报错或仍打不开，请停止安装并反馈 macOS 版本和错误原文。

## 卸载

先打开菜单栏面板的设置，在「音频驱动」里选择「卸载驱动」，输入管理员密码并
等待音频服务恢复。如果启用了登录时启动，请关闭该选项。最后退出并删除
`/Applications/SpeakerRouter.app`。

命令行开发环境也可以运行：

```sh
sudo ./Scripts/uninstall-driver.sh
```

驱动管理脚本只会操作 bundle identifier 为
`com.liubaoyuan.SpeakerRouterHAL` 的目标，避免误删其他 HAL 驱动。

## 数据与隐私

SpeakerRouter 不包含网络请求、遥测或崩溃上报。设备顺序、手动锁定状态和分设备
音量保存在：

```text
~/Library/Application Support/SpeakerRouter/routing-state.json
```

守护进程的心跳文件位于同一目录。可识别应用的音量和静音设置保存在本机 App
偏好中。共享音频内存使用一次性随机名称，驱动成功映射后名称立即解除链接。

AirPods 是当前物理输出时，App 会检测佩戴状态。如果音频输出消失但蓝牙仍连接，
等待恢复期间会继续监听同一副 AirPods。App 按该设备的地址过滤本机
`bluetoothd` 佩戴日志，并保留蓝牙 proximity 广播作为回退。这些内容不会保存
或上传。拒绝蓝牙权限会停用广播回退，音频路由仍可使用。

播放状态由 App 内置的 MediaRemote Adapter helper 在本机读取。它使用 macOS
自带的 `/usr/bin/perl` 加载辅助 framework，只向 SpeakerRouter 输出不含封面的
本地 JSON 状态，不发起网络请求。Adapter 失效时自动回退到虚拟音频帧活动判断。

## 项目结构

- `Sources/SpeakerRouterApp`：菜单栏 UI、驱动管理和路由生命周期。
- `Sources/SpeakerRouterCore`：设备发现、路由状态、音量和 AUHAL 转发。
- `Sources/SpeakerRouterAudioSupport`：实时安全的共享内存环形缓冲。
- `Sources/SpeakerRouterGuard`：异常退出后的物理输出恢复。
- `Sources/SpeakerRouterBluetoothRecovery`：独立运行的 AirPods 蓝牙重连助手。
- `Driver/SpeakerRouterHAL`：基于 Apple NullAudio 示例的 AudioServerPlugIn。
- `ThirdParty/mediaremote-adapter`：固定版本的 BSD MediaRemote Adapter 子模块。
- `Tests`：路由策略、持久化和共享传输测试。
- `Documentation`：需求、技术设计、状态和故障排查。

## 已知限制

- 中转匹配物理设备的 44.1 或 48 kHz，其他或未知采样率请求 48 kHz，格式转换依赖 AUHAL。
- AirPlay、蓝牙和部分 USB 设备的热插拔行为依赖对应 Core Audio 驱动。
- 不同 AirPods 型号和蓝牙编码模式仍需要持续进行真机延迟验证。
- 播放状态和媒体控制依赖 macOS 的内部 MediaRemote framework。Adapter 失效时，
  App 会回退到用音频帧判断播放状态。
- AirPods 佩戴检测依赖蓝牙广播和 `bluetoothd` 的内部日志格式。佩戴检测已在
  AirPods 4 上验证，自动重连在不同机型和 macOS 版本上的行为仍需实测。
- 暂无自动更新。请退出旧版，用新版替换应用并按需更新驱动。

遇到无声、驱动状态不一致或菜单栏未出现时，请先查看
[Troubleshooting](Documentation/Troubleshooting.md)。

## 参与贡献

提交修改前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md) 和
[SECURITY.md](SECURITY.md)。路线行为和安全边界记录在
[Requirements](Documentation/Requirements.md) 中。

## 许可证

除特别说明外，项目使用 [MIT License](LICENSE)。
`Driver/SpeakerRouterHAL` 派生自 Apple 的 NullAudio 示例，并保留该目录内的
[LICENSE.txt](Driver/SpeakerRouterHAL/LICENSE.txt)。

第三方组件及其许可证见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
