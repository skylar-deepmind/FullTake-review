# T-014 空日记首页实装

- 无餐照且记录读取成功时，日记显示左上角的静态趴睡橘猫、带两处细线的柿釉方盘和底部黑色「记一餐」按钮。两张透明素材与定稿中的对应区域逐像素核对一致，按钮使用 SwiftUI 和系统相机图标。「记一餐」打开应用的拍照页，空状态可由 VoiceOver 读出。
- 浅色首页用纯白底，深色使用应用的暗色背景和提升亮度的按钮填色。方盘按可用空间缩放，状态栏和底部安全区由系统处理。

## 2026-11-28 验证结果

- iPhone 16 Pro（iOS 18.6）和 iPhone 17 Pro（iOS 26.3.1）各通过 6 项测试。覆盖空日记、相机入口和模拟器不可用提示，也覆盖已有记录的回顾、编辑、删除、重开和分享。
- 已核对两台 Pro 模拟器首页，以及 iPhone SE（第 3 代，iOS 18.6）的浅色和深色首页截图。无签名通用 iPhone Release 构建通过，工程最低部署版本为 iOS 17.0。
- 本地验证目录为 `DerivedData/Verification/T-014-Implementation/`。包含 `EmptyDiary-iPhone16Pro.png`、`EmptyDiary-iPhone17Pro.png`、`EmptyDiary-iPhoneSE-Light.png`、`EmptyDiary-iPhoneSE-Dark.png`、两份 `.xcresult` 和 `DeviceRelease.log`。
- 真机相机权限和实际拍摄待按[构建与运行](../run.md#用-iphone-验收)验证。
