# T-053 FullTake 1.1 正式发版准备

2026-12-07，用户选定当天修好的构建作为正式版基础，并要求准备更新日志、商店宣传图和官网更新。当时美国 App Store 公开版本为 1.0。正式候选沿用装机 1.1（44）的应用源码 `cd98e68`，加入三语更新日志，使用 1.1（45）。测试构建 1.1（41）对应较早的应用源码 `1f61388`。

## 正式构建

- Xcode 26.3 通用 iPhone Release 签名归档成功，从归档导出 App Store 分发 IPA。已核对主应用 `com.fulltake.app` 与实时活动扩展 `com.fulltake.app.mealactivity` 都是 1.1（45），最低 iOS 17.0，分发包通过深度签名验证并含隐私清单。导出为 App Store Connect 分发，未限定内部测试。[归档](../../DerivedData/Verification/T-053/FullTake-1.1-45.xcarchive) · [IPA](../../DerivedData/Verification/T-053/AppStoreExport/FullTake.ipa) · [包体核验](../../DerivedData/Verification/T-053/bundle-verification.txt)
- 本轮验收选定设置及更新日志，完整回归同时覆盖新版本涉及的餐照预览、餐照权限、历史导航和个性化。涉及交互的真机数据保留和历史实装定稿沿用构建 44 的记录。[真机与定稿](T-051-english-legend-spacing.md)
- 与正式候选对应的应用和测试源码在 iPhone 16 Pro 模拟器（iOS 18.6）完成共享 scheme 回归，38 项通过，0 项失败，按设备条件跳过 2 项真机相机用例和 1 项灵动岛用例。iPhone 17 Pro 模拟器（iOS 26.3.1）补跑灵动岛确认保存和切回日视图，2 项通过。本轮未在 iPhone 上安装构建 45 或补跑实拍。[完整回归](../../DerivedData/Verification/T-053/Regression-iOS18.xcresult) · [iOS 26 专项](../../DerivedData/Verification/T-053/Focused-iOS26.xcresult)

## 发布资料

- 应用内三语更新日志有 1.1 和 1.0 两个条目，倒序展示。商店「此版本的新内容」、更新版审核步骤与截图顺序准备在[商店更新资料](../app-store/Release-1.1.md)。官网三语详版保存在[更新页内容](../app-store/Updates-1.1.json)。
- 使用 1.1（45）的界面源码和首发演示餐照，在隔离的 Debug 采集包中获取三语原生截图。采集用例在 iPhone 17 Pro Max 模拟器通过。已检查 15 个画面，输出 1320 × 2868 和 1206 × 2622 两组无透明通道 PNG，另留 3 张内购审核图。[商店截图总览](../../DerivedData/Verification/T-053/AppStoreScreenshots/ContactSheet.jpg) · [商店截图包](../../DerivedData/Verification/T-053/FullTake-1.1-StoreScreenshots.zip) · [内购审核图](../../DerivedData/Verification/T-053/InAppPurchaseReview/) · [采集结果](../../DerivedData/Verification/T-053/StorePhotos.xcresult)
- 用 iPhone 17 Pro 模拟器录制历史、设置和分享演示，重录对应三个 README GIF。简体中文商店预览长 24.1 秒，为 886 × 1920、30 fps、H.264 和双声道 AAC，逐段核对历史切换、更新日志及分享预览。[录制结果](../../DerivedData/Verification/T-053/ReleaseDemoPhotos.xcresult) · [商店预览](../../DerivedData/Verification/T-053/Demos/FullTake-1.1-AppPreview-zh-Hans.mp4) · [Apple 预览规格](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/)
- 官网本地发布包新增「更新日志」导航及三语 1.1 详版，配两段简体中文原生 GIF 和三语说明。核对支持、隐私、更新页共 12 条 HTTP 路径，确认站内链接和演示可访问。[官网包](../../DerivedData/Verification/T-053/fulltake-support-1.1.zip) · [本地验证报告](../../DerivedData/Verification/T-053/website-verification.json) · [官网生产部署](#官网生产部署)

## 商店宣传图改版

- 2026-12-07 按用户指定参考 ChatGPT 当前 App Store 截图。用 1.1（45）的五个应用场景制作居中渐变、暖白左对齐、标题下置三版。三版各有简中、繁中、英语及两种尺寸，完整保留主要界面内容。[版式对照](../../DerivedData/Verification/T-053/StorePromotions/Compare-zh-Hans.jpg) · [官方风格参考](https://apps.apple.com/us/app/chatgpt/id6448311069) · [Apple 截图指引](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots/)
- 已检查三版文字、画面和视觉顺序，90 张 PNG 均为不含透明通道的 RGB，尺寸为 1320 × 2868 或 1206 × 2622。浏览器核对桌面和 390 px 视口、三语切换及原图链接。准备以 A 版录入 App Store Connect。[本地对照](http://127.0.0.1:8177/) · [生成源](../../DerivedData/Verification/T-053/StorePromotions/render.swift) · [规格报告](../../DerivedData/Verification/T-053/StorePromotions/image-validation.json)
- 用户选定 A 版并移除原第 2 张餐照预览和第 5 张设置。定稿顺序为用餐日记、历史月视图、分享装盘松饼。用对应 1.1（45）的处理代码及正式包内模型生成松饼装盘结果，验证输出为圆盘且蒙版有效。隔离模拟器读取这份装盘结果，通过保存状态和圆盘渲染检查后，打开真实分享预览采集三语画面。用餐日记和历史图沿用 A 版，分享图调整为与薄荷绿桌布、暖色松饼相配的渐变。已逐张查看，并核对三语切换及最终压缩包中 18 张 RGB PNG 的尺寸和顺序。[定稿对照](../../DerivedData/Verification/T-053/StorePromotions/A-Final/Overview.jpg) · [定稿压缩包](../../DerivedData/Verification/T-053/StorePromotions/FullTake-1.1-A-Final.zip) · [装盘及规格报告](../../DerivedData/Verification/T-053/StorePromotions/A-Final/validation.json) · [模拟器采集](../../DerivedData/Verification/T-053/StorePromotions/Plating/PlateShare.xcresult)
- 按反馈重新采集月视图，隔离的 iPhone 17 Pro Max 模拟器在三个语言环境中都显示 7 月到 11 月及每月三张缩略图。三张宣传图改用单行标题，首页与装盘分享沿用原生画面。已逐张查看三语成品，核对对照页和送审压缩包的 18 张 RGB PNG。[月视图采集](../../DerivedData/Verification/T-053/StorePromotions/History/HistoryPromotion.xcresult) · [规格与内容报告](../../DerivedData/Verification/T-053/StorePromotions/A-Final/validation.json)
- 按用户要求补充小猫饱腹感和餐照自动装盘，A 版一度增至五张。使用 1.1（45）对应源码和此前生成的实际装盘结果，三语验证松饼默认打开装盘页、能切换原图并保存，以及饭碗记录通过真实补记入口选中「刚刚好」并写回。两张新增宣传图沿用 A 版边框和单行标题。[历史备选图](../../DerivedData/Verification/T-053/StorePromotions/Features/Assembled/New-Features.jpg) · [松饼装盘采集](../../DerivedData/Verification/T-053/StorePromotions/Features/FeatureScreenshots.xcresult) · [小猫补记采集](../../DerivedData/Verification/T-053/StorePromotions/Features/CatScreenshots.xcresult)
- 用户最终选定三张，回到用餐日记、五个月的历史回顾、装盘后的分享。已恢复本地预览和送审压缩包，核对三语、大中屏共 18 张与上一轮确认的三张版逐字节一致。[送审压缩包](../../DerivedData/Verification/T-053/StorePromotions/FullTake-1.1-A-Final.zip)

## App Store Connect 与送审

- 2026-12-07 19:12（北京时间），通过 Xcode 26.3 Organizer 将已核对的正式归档 1.1（45）上传至 App Store Connect。上传保留构建号，未启用仅供 TestFlight 内部测试。Organizer 报告上传成功，提示自 2027 年 4 月起需使用 iOS 27 SDK。Apple 已完成构建处理，已将 45 关联到 iOS 1.1 草稿并保存。[上传结果](../../DerivedData/Verification/T-053/asc-upload-45-receipt.txt)
- iOS 1.1 草稿已录入简体中文、繁体中文和美国英语的新版本文案及英文审核备注。两个 iPhone 尺寸均已上传三语三张定稿，简中另有一段商店预览，保留审核通过后手动发布。1.1 草稿
- 已建立一次性非消耗型内购 `com.fulltake.app.personalization`。用户确认美国为基础地区，已保存并在价格表核对美国售价 US$0.99。已录入三语名称和描述、英文审核截图及操作说明，供应范围排除中国大陆。内购草稿
- 2026-12-07 20:19（北京时间）将 iOS 1.1（45）与 FullTake Personalization 加入同一个 iOS 审核草稿。已在 App 审核重新查看，草稿状态「可供审核」，共两项。发布方式为审核通过后手动发布。联合送审草稿
- 核对构建对应源码。用户点「解锁个性化」后，应用从 StoreKit 查询同一商品 ID 并发起购买，由 iOS 显示带价格的确认面板。应用验证交易后解锁备用图标和自定义小猫，设置的支持区提供「恢复购买」。已核对既有回归中的个性化锁定和解锁界面、StoreKit 本地测试交易与样式持久化两项均通过。本轮未在 Apple 沙盒中走实际商品购买。[完整回归](../../DerivedData/Verification/T-053/Regression-iOS18.xcresult) · [Apple StoreKit 购买说明](https://developer.apple.com/documentation/storekit/product/purchase%28options%3A%29)
- 2026-12-07 21:25（北京时间）提交 iOS 1.1（45）和 FullTake Personalization。App Store Connect 确认已提交 2 个项目，审核详情中两个项目均为「等待审核」。联合送审详情

## 正式分发与商店搜索

- 2026-12-08，用户完成手动发布。审核详情中 1.1（45）与个性化内购均为「已批准」，版本为「可分发」。Apple 美国区公开查询显示 1.1 于北京时间 06:51 分发。联合送审详情 · [美国区商品页](https://apps.apple.com/us/app/fulltake/id6842411948)
- 后台显示 174 个国家或地区可供应，唯一未供应为中国大陆，符合首发决定。Apple 公开目录按 App ID 查询和按品牌搜索在中国大陆均返回 0 条，在美国、香港、台湾、新加坡和日本均返回 1.1。已核对 Mac App Store 分发选项未开启。商店所属地区取决于用户用于购买的 Apple 账户国家或地区。销售范围 · [首发决定](../decisions.md) · [Apple 销售范围说明](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-for-your-app-on-the-app-store/)
- 已核对 1.1 的三语关键词。Apple 公开搜索接口中，美国区按 `meal journal`、`food diary` 和 `meal photo journal`，台湾按「餐點日記」「飲食日記」，香港按「飲食日記」，最多请求前 50 项，均未见 FullTake。品牌词各已供应样本区均能返回。此结果来自 Apple 的公开搜索 API，iPhone 客户端排名需以所在商店实测为准。[Apple 搜索接口示例](https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/SearchExamples.html) · [Apple 搜索发现说明](https://developer.apple.com/app-store/search/)
- 按用户截图复现美区 iPhone 网页商店。搜索 `FullTake`、`fulltake`、`Full Take` 及英文副标题的已加载结果均未出现 FullTake。同期美区公开搜索 API 按品牌返回 1.1，美区网页商品链接可打开且显示版本 1.1。网页搜索的收录或排序原因仍需 Apple 确认。图示的标题素材和搜索结果素材属于可选视觉内容，推广文本不影响搜索排名。[美区网页搜索](https://apps.apple.com/us/iphone/search?term=FullTake) · [美区商品页](https://apps.apple.com/us/app/fulltake/id6842411948) · [Apple 素材说明](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-your-app-store-assets) · [Apple 搜索说明](https://developer.apple.com/app-store/search/)
- 核对 App Store Connect 分发方式为「公开」。2026-12-08 通过 Apple 开发者支持的「分发 → App Store 搜索和曝光率 → 电子邮件」准备反馈，填入 App ID、美区、复现时间、搜索及产品页链接，补充 1.0 于 2026-12-03 首发及同词在美区 iTunes Search API 可检索的证据。用户随后提交。另采集只包含公开网页内容的复现截图，供后续回邮使用。反馈表单 · [复现截图](../../DerivedData/Verification/T-053/StoreSearchFeedback/us-web-fulltake-search.png)
- 2026-12-11 用户收到 Apple 回信。支持团队认为搜索结果处于正常状态，并说明 App 可能未出现在最匹配结果中。回信未注明完整品牌词在美区 iPhone 网页商店的具体测试结果。用户报告在美区商店仍未搜到。美区公开搜索 API 同日按完整品牌词返回唯一结果 FullTake 1.1。本次浏览器的美区请求及对照的其他美区商品均重定向至中国大陆首页，未取得新的美区网页结果。核对 Apple 对 App Updates 与 Your Apps 的定义后，建议通过 iPhone 直链按钮及当前安装构建核对更新状态。英文副标题和关键词列为下版可评估项，推广文本和搜索结果创意素材用于展示。[Apple 搜索说明](https://developer.apple.com/app-store/search/) · [App 更新说明](https://support.apple.com/en-us/102629) · [重新下载说明](https://support.apple.com/en-us/102417)

## 商店推广文本

2026-12-11 在可分发的 iOS 1.1 版本直接保存三语推广文本。重新加载版本页并切换本地化后，逐项核对保存内容和字数，分别为 44、46、146 字符，均在 170 字符限制内。1.1 商店版本

| 本地化 | 推广文本 |
| --- | --- |
| 简体中文 | 拍下每一餐，吃完选只小猫，记下有多饱。按日、月、年翻看餐照，也能把喜欢的一餐分享给朋友。 |
| 繁体中文 | 拍下每一餐，吃完選隻貓咪，記下吃得多飽。按日、月、年翻看餐點照片，也能和朋友分享喜歡的一餐。 |
| 英语（美国） | Snap a photo of your meal and pick a cat to show how full you feel. Browse your photo diary by day, month, or year, and share your favorite meals. |

核对当前三语名称均为 FullTake。简体中文、繁体中文和美式英语的副标题分别为「拍下每一餐，饭后选只猫」「拍下每一餐，飯後選隻貓」和 `A photo journal for meals`。2026-12-11 用户确认保留 FullTake 并采用新版三语副标题。1.1 的副标题字段为只读，定稿已存入[下次送审的副标题](../app-store/Listing.md#下次送审的副标题)。App 信息 · [Apple 产品页指南](https://developer.apple.com/app-store/product-page/)

## 官网生产部署

- 2026-12-08 经用户授权，将已准备的 `fulltake-support-1.1.zip` 直接上传到现有 Cloudflare Pages 项目 `fulltake-support` 的 Production 环境。控制台确认官网版本已成为当前生产部署。部署记录 · [官网](https://fulltake-support.pages.dev/)
- 北京时间 21:26，从公网匿名核对 12 个页面和 4 个静态资源。全部返回 HTTP 200，媒体类型正确，响应内容与发布包逐字节一致。历史和设置演示均返回 `image/gif`。[简体中文](https://fulltake-support.pages.dev/zh-hans/updates/) · [繁體中文](https://fulltake-support.pages.dev/zh-hant/updates/) · [English](https://fulltake-support.pages.dev/en/updates/) · [生产验收报告](../../DerivedData/Verification/T-053/website-production-verification.json)
