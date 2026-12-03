# T-037 FullTake 1.0 正式送审

2026-12-03，用户授权正式送审，确认审核联系人和欧盟非交易商身份。上一轮用户已通过 TestFlight 1.0（21）完成 iPhone 试用。首发沿用现有签名团队，免费，通过审核后手动发布。

## 构建与截图

- 用 TestFlight 验收时的应用源码归档 1.0（22）。已核对主应用和实时活动扩展的构建号都是 22，主应用为 iPhone，最低系统为 iOS 17.0，并带正式隐私政策网址与隐私清单。[归档日志](../../DerivedData/Verification/T-037/archive.log)
- App Store Connect 已接收非内部测试限定的构建 22，并在 1.0 草稿中关联。Apple 的上传日志提示 2027 年 4 月起需使用 iOS 27 SDK。本次构建通过上传与处理。[上传日志](../../DerivedData/Verification/T-037/upload.log)
- 在 iPhone 17 Pro Max 的 iOS 26.3 模拟器中用样本餐照采集三种语言的今天、照片预览、历史回顾、分享预览。截图用例通过，已检查截图内容、尺寸和无透明通道。[截图测试结果](../../DerivedData/Verification/T-037/screenshots.xcresult) · [截图预览](../../DerivedData/Verification/T-037/store-contact-sheet.png)

## 商店配置

- 1.0 商店资料覆盖简体中文、繁体中文和英语（美国）。三种语言均上传四张中屏截图与四张大屏截图，主类别为美食佳饮。公开支持与隐私政策使用 FullTake 的 Cloudflare Pages 站点。[商店文案](../app-store/Listing.md)
- 发布「未收集数据」隐私标签。App 无账号，审核员可直接操作。已保存审核联系资料与英文操作备注，年龄分级为全球 4+（当地分级可能不同）。
- 免费 App 协议有效，定价为免费。确认 174 个首发国家或地区，排除中国大陆。关闭 Apple 芯片 Mac 与 Apple Vision Pro 的兼容分发，首发面向 iPhone。已按用户确认向 Apple 申报欧盟非交易商身份。

## 审核提交

- 2026-12-03 19:58（北京时间），已在 App Store Connect 正式提交 iOS 1.0（22）。Apple 确认收到一个项目，状态为「等待审核」。发布模式为审核通过后手动发布。App 审核记录
