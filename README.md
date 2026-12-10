# FullTake

拍下这一餐，吃完再选一只小猫，记下自己是还饿、刚刚好，还是很撑。

[在 App Store 下载](https://apps.apple.com/us/app/fulltake/id6842411948) · [FullTake 官网](https://fulltake-support.pages.dev/)

[观看 1.1 操作演示](https://fulltake-support.pages.dev/media/demo.mp4) · [观看 1.1 宣传片](https://fulltake-support.pages.dev/zh-hans/#demo-zh-hans)

FullTake 面向 iOS 17 或更新版本的 iPhone。餐照和记录保存在手机上，打开就能开始记。

界面默认跟随 iPhone 的语言，支持简体中文、繁体中文和英文。

App Store 暂未在中国大陆区提供 FullTake。

## 课程项目与评审

FullTake 从一次课堂练习开始，从用餐记录的交互概念做到 App Store 1.1。评审可以从[产品意图](docs/intent.md)开始，沿着[设计决定](docs/decisions.md)和[开发记录](docs/progress.md)查看方案、实现与验证。欢迎在 [FullTake-review 的 Issues](https://github.com/skylar-deepmind/FullTake-review/issues) 点评。若针对某个设计或实现，附上任务编号、文档段落或公开提交会更容易讨论。

## 记一餐

点「记一餐」拍照，也可以从相册选一张。能装盘时先显示装盘，左右滑动或点分页圆点可以切到原图。不能装盘时直接显示原图。点对勾保存当前样式。日记里的原图沿用预览的方向和比例，完整显示为带细边框的矩形。应用会根据照片的拍摄时间分成早餐、午餐和晚餐。

![装盘成功时切换原图，装盘不可用时直接保存原图](docs/readme/record-meal.gif)

## 饭后补记

在日记里长按餐照旁的爪贴或猫咪，按住左右滑动，松手保存。支持灵动岛的 iPhone 也可以长按展开实时活动，点两侧换猫，点中间保存。

![展开灵动岛、切换猫咪并保存](docs/readme/fullness.gif)

## 翻翻过去吃了什么

日记先显示今天。从顶部往下拉可以进入历史回顾。在天体图案上横滑，或双指缩放，就能在日、月、年视图之间切换。连续同向滑动会循环，反向滑动会退一档。天体顺着滑动方向交接，轨道随手指在原处改变形状。切回地球时，日记时间线会恢复到最近的历史日期。昨天和更早的餐仍可查看和记录饱腹感。

![从今天进入历史，切换日、月和年视图](docs/readme/history.gif)

## 分享一餐

向右滑动今天已补记的餐，可以预览并分享包含桌布、餐照、日期和小猫的图片。仅今天的餐可左滑删除，并在「撤销」消失前恢复。

![右滑一餐，预览分享图并打开系统分享面板](docs/readme/share.gif)

## 设置

轻点首页顶部的小猫打开设置。偏好里可以切换外观、语言和触感反馈。支持里可以离线阅读隐私政策、帮助与更新日志，也可以恢复购买。[隐私政策](https://fulltake-support.pages.dev/privacy/) · [使用支持](https://fulltake-support.pages.dev/support/)

解锁个性化后，可以选择一款内置应用图标，或导入一张透明三联 PNG，预览后三档一起替换。复制提示词后可将它粘贴到常用的 AI 工具里。

![从首页打开设置，查看 1.1 更新日志](docs/readme/settings.gif)

## 在 iPhone 上运行

用 Xcode 打开 [FullTake.xcodeproj](FullTake.xcodeproj)，选中 `FullTake` 和连接的 iPhone，设置签名团队后点运行。[详细构建与运行说明](docs/run.md)

## 授权

FullTake 自有代码采用 [MIT 许可证](LICENSE)。FullTake 品牌标志、小猫插画、应用图标和项目演示画面保留原有权利。第三方模型和素材见[素材与授权说明](THIRD-PARTY-NOTICES.md)。
