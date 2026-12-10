# T-056 官网全屏开场与滚动功能展示

2026-12-10，用户调整首页方向。开场占满浏览器窗口，用自己的品牌标志、餐照和应用画面，随后随下滑展示各项核心功能。支持、隐私政策和更新日志继续从页脚进入。参考[洛克菲勒基金会的全幅开场](https://www.rockefellerfoundation.org/)与 [TickTick 的功能画面展开节奏](https://ticktick.com/home)。

## 当前首页

- 首屏铺满视口，叠放两个 1.1 应用画面，并用原有橘猫插画、App Store 按钮及下滑提示。松饼背景复用[日记首页样例](T-024-diary-home.md)。比较了左文右双屏、居中海报和左右分幅，采用左文右双屏。[三版首屏对照](../../DerivedData/Verification/T-056/FullScreen/Hero-Comparison.jpg)
- 后续四段依次展示餐照装盘、饭后补记、历史回顾和分享。主界面随视口位置进入，装盘细节、三只猫和第二张历史画面延后展开。开启系统「减少动态效果」时直接显示成形画面。宣传片和操作演示保留独立地址，更新日志继续提供对应版本的演示。
- 浏览器验证 1440 × 900、390 × 844 和 320 × 568 视口。核对首屏尺寸、四段滚动进度、简繁英切换时的锚点、减少动态效果及三条页脚路径。README 检查通过。发布范围为官网。
- 2026-12-10 部署到现有 Cloudflare Pages 生产环境，匿名核对 41 个文件与发布包逐字节一致。公网 390 px 视口核对首屏、下滑链接、历史画面展开和页脚。[生产核验](../../DerivedData/Verification/T-056/FullScreen/production-http.json) · [公网移动首屏](../../DerivedData/Verification/T-056/FullScreen/Production-Mobile.png)

## 语言、下载和操作动图

- 固定顶部栏。根路径和通用页面默认读浏览器语言，`zh-CN` 匹配简中，`zh-HK` 和 `zh-TW` 匹配繁中，英语界面同时用于回退。地球图标支持鼠标悬停、触屏点按和键盘。手动选择可记忆并可恢复跟随浏览器。显式带语言的链接保留对应语言。页脚仍提供支持、隐私政策和更新日志。
- 在当前测试网络复现美、港、台、日和新加坡区网页链接均转到中国大陆区 Today。Apple 公开目录按应用 ID 和品牌词复核，美、港、台、日、新加坡和英国均返回 1.1，中国大陆区无该应用结果。官网和 README 的下载按钮统一指向下载页，提供 iPhone 原生 App Store 跳转和港、台、新加坡、日、美五个商品页。网页入口和地区目录已核对，未使用登录账号实测下载安装。[Apple 地区规则](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-for-your-app-on-the-app-store/) · [下载页](https://fulltake-support.pages.dev/download/) · [目录核对](../../DerivedData/Verification/T-056/Download/apple-catalog.json)
- 录制 1.1（45）对应 iPhone 17 Pro 模拟器的日记长按选猫，相关 XCTest 通过。装盘用 1.1 实录，历史和分享复用 README 动图。四段在视口内单独播放并可暂停，减少动态效果时由用户主动播放。动图使用简体中文实录，静态截屏跟随网页语言。[补记专项](../../DerivedData/Verification/T-056/Download/Fullness.xcresult) · [语言菜单](../../DerivedData/Verification/T-056/Download/Language-Menu.png) · [操作动图](../../DerivedData/Verification/T-056/Download/Feature-GIF.png)
- 2026-12-10 发布至现有生产环境。匿名核对 49 个生产文件与发布包逐字节一致。浏览器核对三语、固定顶栏、四段 GIF 的触发、暂停和 390 px 下载页。[生产核验](../../DerivedData/Verification/T-056/Download/production-http.json) · [下载页预览](../../DerivedData/Verification/T-056/Download/Download-Page.png)

## 当日早期单屏方案

- 早期版本在右下角随滚动播放用餐历史 GIF，使用 LexiCue 的滚动交互作为参照。该版于同日上线，验证了 28 个生产资源，后由全屏开场与多段滚动展示取代。页脚入口与独立影片地址沿用。[早期版公网核验](../../DerivedData/Verification/T-056/production-http.json) · [早期版移动画面](../../DerivedData/Verification/T-056/Production-mobile.png)

## 发布包

运行 `python3 tools/render-support-site.py <输出目录> --updates docs/app-store/Updates-1.1.json --media <视频目录>`。视频目录提供已有的 `promo.mp4` 和 `demo.mp4` 独立文件。
