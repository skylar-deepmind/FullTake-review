# T-040 原生设置与个性化

按照[设置定稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=440-1823)接入现有日记。首页居中猫头和角标打开设置，猫头过渡到「个性化」行末的缩略图。进出分别为 270 ms 和 238 ms，开启系统减少动态效果时使用 95 ms 淡入淡出。进入设置不会重建日记。

## 个性化

- 三枚内置图标使用 iOS 备用图标 API。界面与设置缩略图读取系统实际选中的图标。
- 一次性解锁商品 ID 为 `com.fulltake.app.personalization`。应用使用 StoreKit 验证交易并恢复购买。本地测试商品配置随共享 Xcode scheme，测试价格仅用于 Xcode。正式发布需在 App Store Connect 配置同 ID 的非消耗型商品及正式价格。
- 单张横向透明 PNG 按顺序切成三档，校验尺寸、透明背景、空格和裁切安全区。三档共用缩放比例。预览支持明暗底，确认后原子保存整组。应用内日记、详情、补记和分享图使用已确认样式。默认预览采用 [T-033 的正式小猫素材](T-033-fullness-cats.md#三档最终选稿)，实时活动扩展使用其独立的默认插画。
- 从系统相册读取 PNG 表现形式。相册无法交付原始 PNG 时，提示可直接打开「文件」选择原图。复制提示词和恢复默认使用轻提示，按钮松手回弹约 100 ms。

## 偏好与支持

外观跟随系统、浅色、深色循环切换。简体、繁体、英文在应用内即时切换。持久化外观、语言和触感反馈。触感偏好控制日记手势的触感。支持包含可离线阅读的三语隐私政策、帮助正文、版本日志，以及恢复购买。

[应用版本日志条目](../../FullTake/SettingsView.swift)与[官网发布规则](../task-workflow.md#版本更新日志与官网演示)分别跟随正式发布。本轮交付原生设置，README 已加入[模拟器录制的设置演示](../readme/settings.gif)。

更新日志按正式版本号的数字顺序自动倒序。以乱序条目验证得到 `2.0 → 1.10 → 1.9.1 → 1.9 → 1.0`。目前发布条目为「1.0 · 首个版本」。

## 验证

- iOS 18.6 模拟器通过 17 项单元测试，覆盖三联图裁切顺序、统一缩放、尺寸与透明校验、跨线、整组保留和恢复默认。用 StoreKit 本地非消耗型商品实测购买、重开后读回交易和样式。设置 UI 覆盖偏好持久化、三语日志、离线帮助与隐私、解锁状态和 Toast。[设置测试结果](../../DerivedData/settings-native/FinalFocused.xcresult)
- 日记回归中原先点击首页隐私入口的测试更新为经过设置打开，等待猫头返回过渡后继续相机流程。该例复测通过，其余可运行用例在完整回归中通过，3 项运行时受限测试跳过。[回归结果](../../DerivedData/settings-native/Regression.xcresult)
- iOS 26.3 模拟器在系统「文件」选择器选中原始透明 PNG，成功预览三档、切换深底和整组应用。逐帧核对了首页猫头过渡。该模拟器的相册选择器对同一图片只提供 JPEG 表现形式，应用改为提供原始 PNG 的「从文件选择」入口。[文件导入结果](../../DerivedData/settings-native/NativeImportFinal.xcresult)
- 通用 iPhone Release 无签名构建通过。包内核对两枚备用图标，模拟器桌面观察到印章图标已生效，模拟器的系统确认组件报 I/O 错误。App 会回读系统实际图标。README 链接和 5 个 GIF 体积检查通过。

## 2026-12-04 iPhone 试用

- iPhone 15 Pro Max（iOS 27.2.1）安装独立的 FullTake Trial。试用包使用独立的数据容器，预先解锁个性化，并带有三条示例餐记录。透明三联图与不透明对照图以原始 PNG 放在「文件 → 我的 iPhone → FullTake Trial」。
- 真机依次选择印章、蜡笔和经典图标，核对系统更换提示、切到桌面后的图标以及回到应用后读取的选中状态。最后选回经典图标。[图标真机测试](../../DerivedData/Verification/T-040/PhoneSettings.xcresult)
- 在系统「文件」选择透明三联 PNG，确认三档、明暗底预览和一次应用整组。另选不透明图，收到透明背景提示。重启后确认原有自定义样式仍在。读取试用容器中的样式文件，确认三张独立的 384 × 384 RGBA PNG。[导入真机测试](../../DerivedData/Verification/T-040/PhoneSettings-Verified.xcresult)
- 将设置页的退出手势放在独立的辅助功能容器上，修复 iOS 27 将「完成」按钮报告为整屏的问题。真机读取的按钮范围为 44 × 44 pt。
- 构建 28 保留定稿的动画曲线。连续 3 次由首页猫头进入、点「完成」返回。试用包从按钮动作计时，进入约 66 ms 出现首个插值步骤、334 ms 完成，返回约 50 ms 出现首个插值步骤、284 ms 完成。已重新启动构建 28 到首页，核对导入后保存的样式文件在更新前后逐字节一致。[往返真机测试](../../DerivedData/Verification/T-040/PhoneSettings-MotionBaseline.xcresult) · [采样数据](../../DerivedData/Verification/T-040/Motion-installed-28.jsonl)
- iOS 18.6 模拟器复测设置的进出、偏好与三语支持，以及个性化锁定和解锁态。通用 iPhone Release 无签名构建通过，README 链接与 GIF 体积检查通过。[模拟器复测](../../DerivedData/Verification/T-040/Simulator-Verified.xcresult)
