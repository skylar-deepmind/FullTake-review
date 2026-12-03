# T-035 App Store 首发准备

## 首发安排

- 用户确认排除中国大陆并沿用现有签名团队，授权隐私和支持页公开免登录访问，并显示确认过的支持邮箱。
- 首发按免费、简体中文商店页、先走内部 TestFlight、审核通过后手动发布准备。名称能否使用、欧盟经营者身份、审核联系人和协议状态在 App Store Connect 核对。[商店文案与审核备注](../app-store/Listing.md)

## 应用与网页

- 「今天」右上角新增隐私政策入口，正文随 App 安装并可离线阅读。政策和支持页面向审核人员和用户，网页政策与 App 使用同一份正文。[隐私政策](../app-store/zh-Hans.lproj/PrivacyPolicy.md) · [技术支持](../app-store/Support.md)
- 主应用随包声明无跟踪、无数据收集，按 `C617.1` 声明临时分享文件时间戳访问。时间戳用于清理应用自己生成的临时文件。[Apple 的 Required Reason API](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)
- Sites 第 1 版已在默认地址公开发布。两个页面用未登录的 HTTP 请求验证 GET 和 HEAD 都返回 200，正文、邮箱链接、样式和猫咪图标与本地版本一致。站点源提交和发布包保留在 Sites，构建输出放在忽略的 `DerivedData/Verification/T-035/`。

## 验证与剩余工作

- iOS 18.6 回归通过 14 项单元测试与 8 项界面测试，跳过 3 项真机或新系统专项。新增的隐私入口、正文和回到首页路径通过。[回归结果](../../DerivedData/Verification/T-035/simulator-final.log)
- 在 iOS 26.3 的 iPhone 17 Pro 模拟器复测应用内隐私、相册记餐、灵动岛补记、历史与分享。导出 4 张 1206 × 2622、无透明通道的商店截图，使用示例餐照，并重录带有「今天」首页的 README 演示。[模拟器录制测试](../../DerivedData/Verification/T-035/demo.xcresult) · [商店截图](../../DerivedData/Verification/T-035/AppStoreScreenshots/)
- 通用 iPhone 的无签名 Release 归档成功，确认最低 iOS 17，归档的隐私正文与仓库一致，两个网页链接和 `C617.1` 在包中。现有本地开发描述文件包含设备列表。App Store 分发签名需在登录后独立验证。[归档日志](../../DerivedData/Verification/T-035/archive.log)
- App Store Connect 在当前浏览器会话要求登录。随后核对 `com.fulltake.app` 对应记录、构建号与分发签名，准备内部 TestFlight。用 TestFlight 验收 iPhone 实拍、拒绝相机后导入、补记、分享和隐私页，再定正式送审版本。

## 正式支持和隐私网址

- 用户指出站点的默认地址带有个人账号标识。已从 App 配置、README 和商店草稿移除该地址，App 内可离线读隐私政策并使用政策中的支持邮箱。
- Sites 当前未绑定自定义域名。可接入已有域名或新注册的品牌域名，也可把现有静态站点部署到按项目命名的 Cloudflare Pages。待确认采用哪种地址后，验证两个正式页面可免登录访问，再回填 App 和商店资料。[Sites 自定义域名](https://help.openai.com/en/articles/20001339-creating-and-using-chatgpt-sites) · [Cloudflare Pages 直接上传](https://developers.cloudflare.com/pages/get-started/direct-upload/)
- 核对当前 GitHub 分支均早于引入临时地址的本地提交。临时地址仍在本地早期提交中，公开推送本次首发前需核对待上传历史也已移除该地址。
- 删除默认地址后，iOS 18.6 模拟器通过简体中文、繁体中文和英文的离线隐私政策回归，README 链接与 GIF 体积检查通过。[模拟器结果](../../DerivedData/Verification/T-035/privacy-without-default-host.xcresult)
- 按 Cloudflare Pages 的直接上传方式准备，拟用项目名 `fulltake-support`。已从仓库文案生成发布 ZIP，包含支持和隐私的两个入口、六个语言专属页、样式和图标。压缩包校验通过，展开文件与已有站点一致，未包含旧域名、托管配置或仓库文件。[发布 ZIP](../../DerivedData/Verification/T-035/CloudflarePages/fulltake-support.zip)
- 已在 Cloudflare Pages 创建项目并直接上传 ZIP。未登录请求验证两个入口、六个语言专属页、样式和图标均返回 HTTP 200，内容逐字节与发布包一致。已将正式地址写入 App、README 和商店草稿。[技术支持](https://fulltake-support.pages.dev/) · [隐私政策](https://fulltake-support.pages.dev/privacy/)
- 线上浏览器核对了 App 传入的语言参数、同页语言切换及支持邮箱。重新编译后确认 App 内的两个网址均指向 Cloudflare Pages，三语隐私入口的界面测试通过。[模拟器结果](../../DerivedData/Verification/T-035/CloudflarePages/app-privacy.xcresult)
- 按用户要求关闭旧 Sites 站点的公开访问，访问名单仅保留站点所有者。未登录验证旧首页、隐私页及英文入口均返回 HTTP 401，新支持页及隐私页均返回 HTTP 200，正文与 Cloudflare Pages 发布包一致。

## 应用记录与分发签名

- 在已确认的团队中注册主应用 `com.fulltake.app` 和灵动岛扩展 `com.fulltake.app.mealactivity`。建立简体中文为主要语言的 iOS 应用记录，SKU 为 `com.fulltake.app`。Apple 的应用记录表单仅可选完全访问权限，未增加团队成员。已保存正式支持网址和隐私政策网址。App Store Connect 应用记录
- 核对应用和扩展仅依赖 Apple 框架及随包模型，未集成独立加密实现。在主应用中声明 `ITSAppUsesNonExemptEncryption` 为 `NO`。以 Xcode 26.3 归档 1.0（21），构建号接续此前真机测试的 20。核对包内版本、隐私清单和两个正式网址。[Apple 加密声明说明](https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption)
- 用现有 Apple Distribution 证书为两个明确的 App ID 创建 App Store 分发描述文件，导出 IPA。`codesign --verify --deep --strict` 校验通过，确认主应用和扩展均使用 App Store 分发签名及构建号 21。[签名归档](../../DerivedData/Verification/T-035/TestFlight/FullTake-1.0-21-final.xcarchive) · [导出日志](../../DerivedData/Verification/T-035/TestFlight/export-manual.log)
- 1.0（21）以 TestFlight Internal Only 上传，Apple 已确认收件。创建「FullTake 内部测试」群组，手动分发构建，且仅添加账户持有人。[上传日志](../../DerivedData/Verification/T-035/TestFlight/upload.log)
- Apple 处理完成后已将 1.0（21）添加到「FullTake 内部测试」，复核群组显示 1 名测试员、1 个构建版本，构建状态为「正在测试」。当前连接清单中的 iPhone 不可用，待账户持有人在 TestFlight 安装后真机验收。内部 TestFlight 群组
- 上传回执提示从 2027 年 4 月起需要 iOS 27 SDK。本次上传和处理均已通过。[Apple 提交要求](https://developer.apple.com/app-store/submitting/)
- 用户接受邀请并在 iPhone 安装了内部 TestFlight 版。App Store Connect 刷新后显示「已安装 1.0（21）」。
- 2026-12-03，用户在 iPhone 试用 1.0（21）后反馈「试用了没啥问题」。本轮验收以用户的真机试用反馈为准，内部 TestFlight 阶段收尾。正式送审另用 App Store 分发构建。
