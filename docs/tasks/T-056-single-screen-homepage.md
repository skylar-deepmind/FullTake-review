# T-056 官网全屏开场与滚动功能展示

2026-12-10，用户调整首页方向。开场占满浏览器窗口，用自己的品牌标志、餐照和应用画面，随后随下滑展示各项核心功能。支持、隐私政策和更新日志继续从页脚进入。参考[洛克菲勒基金会的全幅开场](https://www.rockefellerfoundation.org/)与 [TickTick 的功能画面展开节奏](https://ticktick.com/home)。

## 当前首页

- 简体中文首屏改为「拍张餐照，记下感受。」，繁体中文改为「拍張餐照，記下感受。」。移除首屏的下滑提示和箭头，更新简繁字体子集补齐「受」字。[简中首屏](../../DerivedData/Verification/T-056/CameraClose/Previews/Home-zh-hans.png) · [繁中首屏](../../DerivedData/Verification/T-056/CameraClose/Previews/Home-zh-hant.png)
- 三种语言的拍照演示将取景画面上缘移到关闭按钮下方。逐帧核对三段取景开头各 28 帧，关闭按钮的圆形轮廓完整。[三语取景画面](../../DerivedData/Verification/T-056/CameraClose/Previews/Camera-controls.jpg) · [浏览器验收](../../DerivedData/Verification/T-056/CameraClose/browser-test.log)
- 生产环境已核对三种语言的首屏和拍照演示，60 个生产文件与发布包逐字节一致。[生产浏览器验收](../../DerivedData/Verification/T-056/CameraClose/production-browser.log) · [生产文件核验](../../DerivedData/Verification/T-056/CameraClose/production-http.json)

## 演示三语适配

- 四段首页演示和静态封面随网页语言切换。英文和繁体中文使用 1.1（45）在 iPhone 17 Pro 模拟器上以相应语言重录，覆盖装盘与原图、第三餐选猫、日月年历史和分享卡。[英文界面](../../DerivedData/Verification/T-056/LocalizedDemos/Previews/en-montage.jpg) · [繁中界面](../../DerivedData/Verification/T-056/LocalizedDemos/Previews/zh-hant-montage.jpg) · [原生专项](../../DerivedData/Verification/T-056/LocalizedDemos/Locales.xcresult)
- 浏览器核对三种语言共 12 段视频及 12 张封面，在分享段切换语言后当前位置保持稳定。开启减少动态效果时核对繁中静态画面。[浏览器验收](../../DerivedData/Verification/T-056/LocalizedDemos/browser-test.log)
- 生产环境复验地球菜单切换和各语言视频、封面的资源地址，核对 60 个生产文件与发布包一致。[生产浏览器验收](../../DerivedData/Verification/T-056/LocalizedDemos/production-browser.log) · [生产文件核验](../../DerivedData/Verification/T-056/LocalizedDemos/production-http.json)

## 宫保鸡丁俯拍与页脚

- 用户于 2026-12-10 确认用宫保鸡丁俯拍。使用同一份原图模拟取景，并在 1.1（45）的 iPhone 17 Pro 模拟器里录制圆盘装盘、保存和分享。晚餐补记保持一次长按、滑到「刚刚好」并保存。三段更新后的静态画面都使用这次的餐照。[确认的餐照](../../DerivedData/Verification/T-056/OverheadPreview/kung-pao-overhead-review.png) · [装盘处理结果](../../DerivedData/Verification/T-056/OverheadPreview/MacPlating/results.json) · [原生专项](../../DerivedData/Verification/T-056/KungPao/KungPao.xcresult)
- 移除了分享段和页脚之间的 App Store 按钮及留白。浏览器以 390 × 844 视口核对三个演示、首屏下载徽章、三个页脚入口及分享段与页脚的衔接。[装盘关键帧](../../DerivedData/Verification/T-056/KungPao/Previews/Plating.jpg) · [分享关键帧](../../DerivedData/Verification/T-056/KungPao/Previews/Share.jpg) · [页脚预览](../../DerivedData/Verification/T-056/KungPao/Previews/Browser-footer.png)
- 生产环境已部署。根路径核对底部下载按钮已移除、首屏徽章可见及三个新版视频的 SHA-256。抽检 44 个生产文件与发布包逐字节一致。[公网浏览器核验](../../DerivedData/Verification/T-056/KungPao/live-browser.log) · [生产文件核验](../../DerivedData/Verification/T-056/KungPao/production-http.json)

## 炒饭装盘和三餐补记版本

- 装盘和分享改用同一份中式炒饭。用已通过 FullTake 图像处理的深碗结果，在 1.1（45）的 iPhone 17 Pro 模拟器里录制原图、装盘和保存。复测生成的蒙版及存储照片与录制样本逐字节一致。取景用同一份原图模拟。[装盘处理结果](../../DerivedData/Verification/T-056/ChineseMeal/MacPlating/results.json) · [装盘关键帧](../../DerivedData/Verification/T-056/ChineseMeal/Previews/Plating.jpg)
- 补记演示展示一天三餐，早餐已选「还饿」，午餐已选「很撑」，只有晚餐待补记。对第三餐长按并滑到「刚刚好」后保存，保留悬浮窗清晰出现的剪辑。分享继续右滑同一餐，停留在带日期、小猫和深碗炒饭的原生分享卡，再关闭后循环。[补记关键帧](../../DerivedData/Verification/T-056/ChineseMeal/Previews/Fullness.jpg) · [分享关键帧](../../DerivedData/Verification/T-056/ChineseMeal/Previews/Share.jpg) · [原生专项验收](../../DerivedData/Verification/T-056/ChineseMeal/ChineseMeal.xcresult)
- 三段静态图随演示更换。核对 390 × 844 的移动视口及生产版的循环播放，44 个生产文件与发布包逐字节一致。[浏览器验收](../../DerivedData/Verification/T-056/ChineseMeal/browser-test.log) · [生产核验](../../DerivedData/Verification/T-056/ChineseMeal/production-http.json)

## 松饼装盘和单餐补记版本

- 拍照演示使用一份通过装盘验证的松饼餐照。模拟取景后接 1.1（45）的实录，展示成功装盘、短暂切到原图、切回装盘并保存，最后在日记里核对成品。iOS 模拟器直接处理该照片时回退到原图，录制使用 macOS 上由同一 FullTake 处理流程生成的样本。重新运行处理流程，核对蒙版及存储照片与录制样本逐字节一致。[装盘结果](../../DerivedData/Verification/T-056/TwoDemos/MacPlating/results.json) · [剪辑关键帧](../../DerivedData/Verification/T-056/TwoDemos/Previews/Plating.jpg)
- 饱腹演示使用同一条餐记录。剪去悬浮窗打开的半透明帧，只演示一次长按、滑到「刚刚好」、松手保存。专项 XCTest 核对装盘与原图状态、保存后只有一餐和一次选猫结果。[原生专项](../../DerivedData/Verification/T-056/TwoDemos/VerifiedDemos.xcresult) · [剪辑关键帧](../../DerivedData/Verification/T-056/TwoDemos/Previews/Fullness.jpg)
- 在 390 × 844 的浏览器视口核对两段内嵌、静音、循环播放和 320 × 696 画幅。上线后核对两段确实加载新版，生产版 42 个文件与发布包逐字节一致。[浏览器验收](../../DerivedData/Verification/T-056/TwoDemos/browser-test.log) · [生产核验](../../DerivedData/Verification/T-056/TwoDemos/production-http.json)

## 移动端适配与手势提示

- 手机演示采用统一的 320 × 696 静音内嵌循环，外壳宽度随屏幕宽度变化。滚出视口暂停，回来接着播放。去掉手机本身的进场位移，保留文字进场和桌面交替布局。系统开启减少动态效果时显示静态画面。旧动图地址跳转到对应的新版媒体。
- 地球按钮支持触屏点按、鼠标悬停和键盘操作。移动首屏只显示一句介绍和对应语言的 Apple 官方下载徽章，下滑提示收成箭头。网站从同一域名提供 Noto Sans SC、TC 字体子集，覆盖本次发布包现有汉字。[Apple 下载徽章](https://developer.apple.com/app-store/marketing/guidelines/#downloadOnAppstore) · [Noto CJK](https://github.com/notofonts/noto-cjk) · [字体授权](../app-store/site/noto-sans-OFL.txt)
- 四段演示加入[手指图稿](../app-store/gesture-hand.svg)，标出快门、选猫、下拉和轨道切换、右滑分享。历史演示用隔离数据重录，2024 至 2026 年各月的已补记样本数量一致，三种饱腹比例随月变化，年视图的统计条等宽。[历史专项](../../DerivedData/Verification/T-056/MobilePolish/History.xcresult) · [演示关键帧](../../DerivedData/Verification/T-056/MobilePolish/SiteChecks/Demos.jpg)
- 在 iPhone 17 Pro（iOS 26.3）模拟器的 Safari 上验证生产版点按英、简、繁切换，检查汉字、实际播放和工具栏收放。Chromium 补验 320、390、430 px 三语排版。在 390 px 宽度、630 至 844 px 高度下，四段外壳始终为 187.2 × 407.1 CSS px。核对生产版 42 个文件与发布包一致，四个旧动图路径均成功重定向。[Safari 专项](../../DerivedData/Verification/T-056/MobilePolish/SafariProduction.xcresult) · [滚动对比](../../DerivedData/Verification/T-056/MobilePolish/SiteChecks/live-Safari-scroll.jpg) · [语言与首屏](../../DerivedData/Verification/T-056/MobilePolish/SiteChecks/live-Safari-language-preview.jpg) · [生产核验](../../DerivedData/Verification/T-056/MobilePolish/production-http.json)

## 左右交替与循环播放初版

- 四个特点分成独立的全宽段落，每段至少占满固定顶栏下的视口。桌面文案与手机逐段换边，小屏把两者上下排列。深色和浅色主题都用交替的段落底色区分，段内保留单台手机、标题和短说明。
- 进入视口时加载对应 GIF 并持续循环。分享卡片展开后先停留，再收起回到日记，循环接缝延续同一个画面。开启系统「减少动态效果」时只显示静态截图。[桌面图右](../../DerivedData/Verification/T-056/Chapters/record-desktop.png) · [桌面图左](../../DerivedData/Verification/T-056/Chapters/fullness-desktop.png) · [移动历史](../../DerivedData/Verification/T-056/Chapters/history-mobile.png)
- 核对了 1440 × 900 下图文左右交替、单屏只出现一个特点、分享第二轮仍播放，以及 390 × 844 和 320 × 568 下手机完整可见。生产环境核对 38 个文件与发布包一致，原下载路径仍 302 至 Apple。检查了 README 的链接和素材体积。[浏览器验收](../../DerivedData/Verification/T-056/Chapters/browser-test.log) · [生产核验](../../DerivedData/Verification/T-056/Chapters/production-http.json)

## 单机演示初版

- 功能区每段只保留一台手机和标题、短说明。桌面图左文右，小屏先显示说明。移除了手机外的彩色底框、悬浮素材、历史副屏和暂停按钮。开场、固定地球语言菜单和页脚入口沿用。
- 拍照段用模拟取景开场，再接 1.1（45）的装盘、原图和保存实录。饱腹段在原生选猫界面展示长按、左右滑动和保存。历史段用 iPhone 17 Pro 模拟器录制日、月、年切换，隔离数据覆盖 2024 至 2026 年，共 146 条示例餐食。[历史专项测试](../../DerivedData/Verification/T-056/SinglePhone/History.xcresult) · [拍照画面](../../DerivedData/Verification/T-056/SinglePhone/record.png) · [历史画面](../../DerivedData/Verification/T-056/SinglePhone/history.png)
- 分享段用右滑到分享卡的实录。封面与动图首帧一致，分享卡展开后保持结果画面。四段各在进入视口时播放一次，滚回时保留当前画面。每段短于 5 秒，开启「减少动态效果」时只显示静态画面。动图中的应用界面是简体中文。[分享画面](../../DerivedData/Verification/T-056/SinglePhone/share.png)
- iPhone 和 iPad 的官网按钮直达原生 App Store，桌面官网和 README 指向 Apple 商品页。旧下载路径以 302 指向商品页。用 iPhone 浏览器模拟核对跳转地址，未登录实体设备核对下载。桌面 1440 × 900、移动 390 × 844 和 320 × 568 验证排版、语言、动图和减少动态效果。匿名核对 38 个生产文件与发布包逐字节一致。[生产核验](../../DerivedData/Verification/T-056/SinglePhone/production-http.json) · [旧路径核验](../../DerivedData/Verification/T-056/SinglePhone/legacy-redirects.txt)

## 全屏开场与多段展示初版

- 首屏铺满视口，叠放两个 1.1 应用画面，并用原有橘猫插画、App Store 按钮及下滑提示。松饼背景复用[日记首页样例](T-024-diary-home.md)。比较了左文右双屏、居中海报和左右分幅，采用左文右双屏。[三版首屏对照](../../DerivedData/Verification/T-056/FullScreen/Hero-Comparison.jpg)
- 后续四段依次展示餐照装盘、饭后补记、历史回顾和分享。主界面随视口位置进入，装盘细节、三只猫和第二张历史画面延后展开。开启系统「减少动态效果」时直接显示成形画面。宣传片和操作演示保留独立地址，更新日志继续提供对应版本的演示。
- 浏览器验证 1440 × 900、390 × 844 和 320 × 568 视口。核对首屏尺寸、四段滚动进度、简繁英切换时的锚点、减少动态效果及三条页脚路径。README 检查通过。发布范围为官网。
- 2026-12-10 部署到现有 Cloudflare Pages 生产环境，匿名核对 41 个文件与发布包逐字节一致。公网 390 px 视口核对首屏、下滑链接、历史画面展开和页脚。[生产核验](../../DerivedData/Verification/T-056/FullScreen/production-http.json) · [公网移动首屏](../../DerivedData/Verification/T-056/FullScreen/Production-Mobile.png)

## 语言、下载和操作动图初版

- 固定顶部栏。根路径和通用页面默认读浏览器语言，`zh-CN` 匹配简中，`zh-HK` 和 `zh-TW` 匹配繁中，英语界面同时用于回退。地球图标支持鼠标悬停、触屏点按和键盘。手动选择可记忆并可恢复跟随浏览器。显式带语言的链接保留对应语言。页脚仍提供支持、隐私政策和更新日志。
- 在当前测试网络复现美、港、台、日和新加坡区网页链接均转到中国大陆区 Today。Apple 公开目录按应用 ID 和品牌词复核，美、港、台、日、新加坡和英国均返回 1.1，中国大陆区无该应用结果。官网和 README 的下载按钮统一指向下载页，提供 iPhone 原生 App Store 跳转和港、台、新加坡、日、美五个商品页。网页入口和地区目录已核对，未使用登录账号实测下载安装。[Apple 地区规则](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-for-your-app-on-the-app-store/) · [下载页](https://fulltake-support.pages.dev/download/) · [目录核对](../../DerivedData/Verification/T-056/Download/apple-catalog.json)
- 录制 1.1（45）对应 iPhone 17 Pro 模拟器的日记长按选猫，相关 XCTest 通过。装盘用 1.1 实录，历史和分享复用 README 动图。四段在视口内单独播放并可暂停，减少动态效果时由用户主动播放。动图使用简体中文实录，静态截屏跟随网页语言。[补记专项](../../DerivedData/Verification/T-056/Download/Fullness.xcresult) · [语言菜单](../../DerivedData/Verification/T-056/Download/Language-Menu.png) · [操作动图](../../DerivedData/Verification/T-056/Download/Feature-GIF.png)
- 2026-12-10 发布至现有生产环境。匿名核对 49 个生产文件与发布包逐字节一致。浏览器核对三语、固定顶栏、四段 GIF 的触发、暂停和 390 px 下载页。[生产核验](../../DerivedData/Verification/T-056/Download/production-http.json) · [下载页预览](../../DerivedData/Verification/T-056/Download/Download-Page.png)

## 当日早期单屏方案

- 早期版本在右下角随滚动播放用餐历史 GIF，使用 LexiCue 的滚动交互作为参照。该版于同日上线，验证了 28 个生产资源，后由全屏开场与多段滚动展示取代。页脚入口与独立影片地址沿用。[早期版公网核验](../../DerivedData/Verification/T-056/production-http.json) · [早期版移动画面](../../DerivedData/Verification/T-056/Production-mobile.png)

## 发布包

运行 `python3 tools/render-support-site.py <输出目录> --updates docs/app-store/Updates-1.1.json --media <视频目录>`。视频目录提供已有的 `promo.mp4` 和 `demo.mp4` 独立文件。
