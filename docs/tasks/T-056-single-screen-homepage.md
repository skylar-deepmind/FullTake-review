# T-056 官网单屏与滚动 GIF

2026-12-10，用户要求将官网收为一个首屏，把支持、隐私政策和更新日志移到页脚，在右下角放一段随下滑展示的功能 GIF。滚动交互参考 LexiCue，配色沿用 FullTake。

## 实现范围

- 首页保留产品介绍、App Store 下载、语言切换及一个用餐历史演示。手机画面随页面滚动移动，进入视口后从静态预览切换为 1.1 的历史 GIF。可以手动开始或停止，开启减少动态效果时由用户主动播放。
- 支持、隐私和更新日志仍沿用现有三语路径，从页脚进入。官网首页没有嵌入视频，已交付影片通过独立地址访问。README 已同步宣传片直链。
- 验收范围包含桌面和手机首屏、滚动及 GIF 播放、无动态偏好、三语切换、App Store 入口与页脚跳转。原生应用代码没有改动。

## 验收与发布

- 比较了左文右下角演示、居中标题右下角演示、右侧窄卡三种布局，采用第一种。[左文右下角](../../DerivedData/Verification/T-056/Hero-A.png) · [居中标题](../../DerivedData/Verification/T-056/Hero-B.png) · [右侧窄卡](../../DerivedData/Verification/T-056/Hero-C.png)
- 桌面及 320、390 px 浏览器视口验证页脚入口、简繁英切换、滚动动效、GIF 互动和减少动态效果偏好。1.1 历史 GIF 经核对为 64 帧、约 8 秒。README 的 5 张 GIF、链接及体积检查通过。
- 2026-12-10 已部署到现有 Cloudflare Pages 生产环境。公网 28 个地址与发布包逐字节一致。公网移动视口核对滚动动效和 GIF，首页视频元素为零，三个页脚入口可达，旧宣传片锚点转到独立影片。[生产核验](../../DerivedData/Verification/T-056/production-http.json) · [移动端](../../DerivedData/Verification/T-056/Production-mobile.png)

## 发布包

运行 `python3 tools/render-support-site.py <输出目录> --updates docs/app-store/Updates-1.1.json --media <视频目录>`。视频目录提供已有的 `promo.mp4` 和 `demo.mp4` 独立文件。
