# T-056 官网全屏开场与滚动功能展示

2026-12-10，用户调整首页方向。开场占满浏览器窗口，用自己的品牌标志、餐照和应用画面，随后随下滑展示各项核心功能。支持、隐私政策和更新日志继续从页脚进入。参考[洛克菲勒基金会的全幅开场](https://www.rockefellerfoundation.org/)与 [TickTick 的功能画面展开节奏](https://ticktick.com/home)。

## 当前首页

- 首屏铺满视口，叠放两个 1.1 应用画面，并用原有橘猫插画、App Store 按钮及下滑提示。松饼背景复用[日记首页样例](T-024-diary-home.md)。比较了左文右双屏、居中海报和左右分幅，采用左文右双屏。[三版首屏对照](../../DerivedData/Verification/T-056/FullScreen/Hero-Comparison.jpg)
- 后续四段依次展示餐照装盘、饭后补记、历史回顾和分享。主界面随视口位置进入，装盘细节、三只猫和第二张历史画面延后展开。开启系统「减少动态效果」时直接显示成形画面。宣传片和操作演示保留独立地址，更新日志继续提供对应版本的演示。
- 浏览器验证 1440 × 900、390 × 844 和 320 × 568 视口。核对首屏尺寸、四段滚动进度、简繁英切换时的锚点、减少动态效果及三条页脚路径。README 检查通过。发布范围为官网。
- 2026-12-10 部署到现有 Cloudflare Pages 生产环境，匿名核对 41 个文件与发布包逐字节一致。公网 390 px 视口核对首屏、下滑链接、历史画面展开和页脚。[生产核验](../../DerivedData/Verification/T-056/FullScreen/production-http.json) · [公网移动首屏](../../DerivedData/Verification/T-056/FullScreen/Production-Mobile.png)

## 当日早期单屏方案

- 早期版本在右下角随滚动播放用餐历史 GIF，使用 LexiCue 的滚动交互作为参照。该版于同日上线，验证了 28 个生产资源，后由全屏开场与多段滚动展示取代。页脚入口与独立影片地址沿用。[早期版公网核验](../../DerivedData/Verification/T-056/production-http.json) · [早期版移动画面](../../DerivedData/Verification/T-056/Production-mobile.png)

## 发布包

运行 `python3 tools/render-support-site.py <输出目录> --updates docs/app-store/Updates-1.1.json --media <视频目录>`。视频目录提供已有的 `promo.mp4` 和 `demo.mp4` 独立文件。
