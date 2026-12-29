# iOS 本机签名归档与 IPA 导出

目标为正常 iOS 工程的 **1.0.0 (2)**，主应用 `io.github.helloasv.FrameDate`，组件 `io.github.helloasv.FrameDate.Widget`，共用 `group.io.github.helloasv.FrameDate`。此流程仅在 Mac 本地归档与导出，完全不上传。运行成功也不代表已安装真机、已通过 App Store Connect 校验或已上架。当前尚无已核实的 Apple Team、登录身份、生产证书或描述文件，因此尚不能产生有效签名交付物。

## 准备 Mac

安装完整 Xcode、XcodeGen 和 Python 3.10+，由用户完成 Xcode 首次启动、许可与必要组件安装。用 `xcodebuild -version`、`xcrun --sdk iphoneos --show-sdk-version`、`xcodegen --version` 记录实际工具版本。使用送审当日符合 Apple 要求的 Xcode/SDK，最低运行系统仍按正常工程配置。

先按[发布手册](release.md)完成内容测试、模拟器 XCTest 和设备 Release 编译。签名流程不替代这些检查。应在已冻结且通过检查的同一源码版本运行，保留提交号和未提交差异的记录；本工具不自动提交或清理工作区。

在 Apple Developer 后台由账户持有人确认两个显式 App ID 和 App Group 归属同一 Team、两个 App ID 都启用该组。为每个 ID 分别准备 **App Store Connect / App Store 分发 provisioning profile**，二者须包含本机可用的 Apple Distribution 证书。在本机钥匙串安装带私钥的证书并解锁。不能用模拟器、免费 Personal Team、开发、Ad Hoc 或企业描述文件代替。可用 `security find-identity -v -p codesigning` 查看本机身份；不要把输出、证书、私钥、profile 或真实 Team ID 加入仓库。

工具使用手动签名，不登录、不创建 ID、不注册设备、不更新描述文件，也不启用 `-allowProvisioningUpdates`。没有签名材料就停止，没有自动的未签名替代路径。钥匙串访问提示应由用户正常处理。

## 运行

在仓库根目录运行，替换占位值，输出使用仓库以外的新目录。不要把真实参数保存进受版本控制的脚本。

```sh
python3 tools/ios-release.py archive \
  --team YOURTEAMID \
  --app-profile "$HOME/PrivateSigning/FrameDate.mobileprovision" \
  --widget-profile "$HOME/PrivateSigning/FrameDateWidget.mobileprovision" \
  --output "$HOME/FrameDateReleases/1.0.0-2-candidate-01"
```

正常 `ios/project.yml` 本身必须声明 1.0.0 和 2。脚本不改版本、不增加截图源码、不改原工作区；在临时副本中仅加入用户传入的手动签名配置，再由 XcodeGen 生成工程。原有编辑和艺术素材会保留。描述文件若尚未安装，会暂存到用户 Provisioning Profiles 目录，结束后仅移除本次新增的副本；不会替换已有同 UUID 文件。正常异常退出会清理，强制终止或断电可能留下临时目录或 profile，需手动核对清理。

临时副本包含正常工程引用的 iOS 源码、共享资源、两张外部图片以及 `tests/date-cases.json`；XcodeGen 生成正常工程时也会解析测试目标的资源路径，即使本次只归档应用。Linux CI 运行可移植 Python 测试，按实际 `ios/project.yml` 的每个 source 路径核对暂存文件与原文件一致；这不替代 Mac 上的 XcodeGen、归档或签名验证。

脚本暂存描述文件到 `~/Library/MobileDevice/Provisioning Profiles`。[Apple 的 Xcode 16 发布说明](https://developer.apple.com/documentation/xcode-release-notes/xcode-16-release-notes)说明新版下载位置为 `~/Library/Developer/Xcode/UserData/Provisioning Profiles`，但仍加载旧位置的描述文件，因此此处保留原路径。

归档先核验两份描述文件的 Team、显式 App ID、有效期、App Group 和 App Store 分发属性；随后用 `generic/platform=iOS`、Release 和正常 scheme 执行 `xcodebuild archive`。归档检查通过才执行 `-exportArchive`。导出固定使用 `destination=export`、`method=app-store-connect`、手动签名和关闭版本号自动管理；脚本会核对本机 `xcodebuild -help` 是否支持该 method，旧 Xcode 直接停止。

输出包含 `FrameDate.xcarchive`、`export/*.ipa`、本地 `ExportOptions.plist`、`SHA256.txt` 和工具版本及 Git 状态记录 `Environment.txt`；只有 IPA 再次校验成功后才生成 `VERIFIED.txt`。其中归档、IPA 和导出参数含签名及 Team 信息，作为私人发布资料保管。任何一步失败都返回非零，目录可能保留供诊断的未完成产物；没有 `VERIFIED.txt` 的目录不能视为通过。重试应选择另一个新目录。请勿将整个目录提交进仓库。

可对同一源码及资源版本的产物独立复核：

```sh
python3 tools/ios-release.py verify "$HOME/FrameDateReleases/1.0.0-2-candidate-01/FrameDate.xcarchive" --team YOURTEAMID
python3 tools/ios-release.py verify "$HOME/FrameDateReleases/1.0.0-2-candidate-01/export/FrameDate.ipa" --team YOURTEAMID
python3 -m unittest discover -s tests -p 'ios_release_test.py'
```

## 检查边界与下一步

本地校验涵盖主应用和唯一嵌入 Widget 的版本、构建号、Bundle ID、iPhoneOS 平台、签名 Team、签名和描述文件的 App ID/App Group、禁用调试、App Store 描述文件有效期和证书成员关系。使用 `codesign --verify --deep --strict`、系统证书信任校验和证书过期检查；按仓库已有检查器拒绝截图专用二进制标记。八份数据、图片及字体资源必须与当前工作区逐字节一致，两个 Bundle 都必须含可读取的隐私清单，不允许打包 XCTest。IPA 会解包后重复这些检查。

这些是本机静态检查；证书远端撤销状态、Apple 服务端校验、隐私清单内容和申报的完整性、实际 App Group 共享读写、组件刷新、通知、相册权限、备份恢复和真机安装仍需独立验证。App Store IPA 并非可随意侧载的安装包。保留哈希、Xcode/SDK 版本、源码状态和真机记录；仅在获得相应授权后另行安排 TestFlight 上传和商店提审。

Apple 将 archive 与 export/upload 区分，并建议使用本机 `xcodebuild -help` 查看导出选项：[Apple 官方签名与分发说明](https://developer.apple.com/videos/play/wwdc2021/10204/)、[命令行归档及导出说明 TN2339](https://developer.apple.com/library/archive/technotes/tn2339/_index.html)。具体可用选项以实际安装的 Xcode 为准。
