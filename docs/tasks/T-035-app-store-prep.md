# T-035 App Store 首发准备

## 首发安排

- 用户确认排除中国大陆并沿用现有签名团队，授权隐私和支持页公开免登录访问，并显示确认过的支持邮箱。
- 首发按免费、简体中文商店页、先走内部 TestFlight、审核通过后手动发布准备。名称能否使用、欧盟经营者身份、审核联系人和协议状态在 App Store Connect 核对。[商店文案与审核备注](../app-store/Listing.md)

## 应用与网页

- 「今天」右上角新增隐私政策入口，正文随 App 安装并可离线阅读。政策和支持页面向审核人员和用户，网页政策与 App 使用同一份正文。[隐私政策](../app-store/zh-Hans.lproj/PrivacyPolicy.md) · [技术支持](../app-store/Support.md)
- 主应用随包声明无跟踪、无数据收集，按 `C617.1` 声明临时分享文件时间戳访问。时间戳用于清理应用自己生成的临时文件。[Apple 的 Required Reason API](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)
- Sites 第 1 版已公开发布。两个页面用未登录的 HTTP 请求验证 GET 和 HEAD 都返回 200，正文、邮箱链接、样式和猫咪图标与本地版本一致。站点源提交和发布包保留在 Sites，构建输出放在忽略的 `DerivedData/Verification/T-035/`。[网页隐私政策](https://fulltake-support.invalid/privacy/) · [网页技术支持](https://fulltake-support.invalid/)

## 验证与剩余工作

- iOS 18.6 回归通过 14 项单元测试与 8 项界面测试，跳过 3 项真机或新系统专项。新增的隐私入口、正文和回到首页路径通过。[回归结果](../../DerivedData/Verification/T-035/simulator-final.log)
- 在 iOS 26.3 的 iPhone 17 Pro 模拟器复测应用内隐私、相册记餐、灵动岛补记、历史与分享。导出 4 张 1206 × 2622、无透明通道的商店截图，使用示例餐照，并重录带有「今天」首页的 README 演示。[模拟器录制测试](../../DerivedData/Verification/T-035/demo.xcresult) · [商店截图](../../DerivedData/Verification/T-035/AppStoreScreenshots/)
- 通用 iPhone 的无签名 Release 归档成功，确认最低 iOS 17，归档的隐私正文与仓库一致，两个网页链接和 `C617.1` 在包中。现有本地开发描述文件包含设备列表。App Store 分发签名需在登录后独立验证。[归档日志](../../DerivedData/Verification/T-035/archive.log)
- App Store Connect 在当前浏览器会话要求登录。随后核对 `com.fulltake.app` 对应记录、构建号与分发签名，准备内部 TestFlight。用 TestFlight 验收 iPhone 实拍、拒绝相机后导入、补记、分享和隐私页，再定正式送审版本。
