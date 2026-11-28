# 构建与运行 FullTake

FullTake 面向 iOS 17.0 及以上的 iPhone，使用 SwiftUI、AVFoundation 和系统分享面板。工程使用 Apple SDK 自带框架，无需安装项目依赖。

## 在 Xcode 运行

1. 打开 [FullTake.xcodeproj](../FullTake.xcodeproj)，选择共享 scheme `FullTake`。
2. 调试真机时，连接并解锁 iPhone。在 `FullTake` target 的 **Signing & Capabilities** 中启用自动签名并选择自己的开发团队。如签名提示 Bundle Identifier 冲突，可改为该团队下可用的标识。
3. 选择 iPhone 并点击运行。空日记点「记一餐」打开相机，已有记录的日记点「拍一餐」。首次打开相机时允许权限，按下快门即可将餐照写入历史。
4. 用模拟器可运行历史、补记和分享测试。相机入口会显示「当前设备无法使用相机」。

## 从命令行验证

列出可用设备，选择一台已安装对应运行时的 iPhone 模拟器。以下名称对应本项目的本地验证设备，也可以将它替换成手头的模拟器名称。

```sh
xcrun simctl list devices available
xcodebuild -project FullTake.xcodeproj -scheme FullTake \
  -destination 'platform=iOS Simulator,name=FullTake-Verification,OS=18.6' \
  -parallel-testing-enabled NO test
```

以下命令可在没有签名配置时验证 iPhone Release 构建。

```sh
xcodebuild -project FullTake.xcodeproj -scheme FullTake -configuration Release \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

## 用 iPhone 验收

1. 首次运行后拍两餐，核对拍完即回到历史，并显示待补记。完全退出应用再打开，核对照片、拍摄日期及由旧到新的顺序。
2. 打开一条待补记记录，通过系统分享面板将原餐照存到「文件」。选小猫、修改预选餐别并保存，再次分享并打开导出的图片，核对餐照、小猫、拍摄日期和无文字餐别图标。
3. 用跨日补记的一餐复核分享日期。改一次已保存的小猫，删除另一餐。退出后重开，核对更改保留，被删的餐已移除。

餐别用拍摄地点当时的设备时区预选。05:00–10:59 为早餐，11:00–15:59 为午餐，16:00–次日 04:59 为晚餐。记录和分享使用保存的拍摄时区及日期。

验收结果见[任务进度](progress.md)。
