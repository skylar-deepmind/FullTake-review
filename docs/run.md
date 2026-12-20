# 构建与运行 FullTake

FullTake 面向 iOS 17.0 及以上的 iPhone，使用 SwiftUI、AVFoundation、ActivityKit、Vision、Core ML 和系统分享面板。使用的抠图模型随工程打包，构建无需额外安装依赖。

## 在 Xcode 运行

1. 打开 [FullTake.xcodeproj](../FullTake.xcodeproj)，选择共享 scheme `FullTake`。
2. 调试真机时，连接并解锁 iPhone。在 `FullTake` 和 `FullTakeActivity` 两个 target 的 **Signing & Capabilities** 中启用自动签名，并选择同一开发团队。如需更改 Bundle Identifier，实时活动扩展须保留应用 Bundle Identifier 前缀。
3. Run on the selected iPhone. Tap “Log a Meal” and allow camera access on first use. Tap the viewfinder to set focus and metering. Drag the sun up or down to adjust exposure. Alternatively, choose a photo using the library button to the left of the shutter. Review the suggestion, swipe or tap a page dot to see the original, then use the green checkmark to save the visible style or the red arrow to retake or reselect.
4. 用模拟器可运行历史、补记和分享测试。拍摄页会显示「当前设备无法使用相机」，仍可点相册图标导入。

## 从命令行验证

列出可用设备，选择一台已安装对应运行时的 iPhone 模拟器。以下名称对应本项目的本地验证设备，也可以将它替换成手头的模拟器名称。

```sh
xcrun simctl list devices available
mkdir -p DerivedData/Verification/T-xxx
xcodebuild -project FullTake.xcodeproj -scheme FullTake \
  -destination 'platform=iOS Simulator,name=FullTake-Verification,OS=18.6' \
  -parallel-testing-enabled NO \
  -resultBundlePath DerivedData/Verification/T-xxx/Simulator.xcresult test
```

将 `T-xxx` 换成任务编号，并为每次执行使用新的 `.xcresult` 路径。专项执行时在 `test` 前增加 `-only-testing:FullTakeUITests/FullTakeUITests/testReturningToEarthRestoresPulledHistoryTimeline`，或用[功能验收表](acceptance.md)中的目标和用例名替换。交付前完整回归运行共享 scheme，省略 `-only-testing`。用 `xcrun xcresulttool get test-results summary --path 路径` 读取通过、失败和跳过结果。

以下命令可在没有签名配置时验证 iPhone Release 构建。

```sh
xcodebuild -project FullTake.xcodeproj -scheme FullTake -configuration Release \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

## 用 iPhone 验收

1. 首次运行后拍一餐，核对快门上方有构图提示。预览时点重拍，再关闭相机，核对首页仍为空。准备一条昨天的记录，再拍摄并确认今天的第一餐，核对待补记餐显示在「今天」下方，昨天仍位于首屏之外。完全退出应用再打开，核对照片、拍摄日期和由旧到新的顺序。
2. 在启用实时活动且带灵动岛的 iPhone 上，拍照后返回系统桌面。长按灵动岛，点两侧猫咪循环切换，点中间猫咪保存。核对对勾反馈、活动收起并且同一餐回写首页。
3. 在首页右滑今天待补记的餐，确认分享入口关闭。长按该餐的爪贴，核对选择器贴着爪贴展开。用同一根手指左右滑，每次换档核对一次触感，松手即保存。只按住后直接松手应保留待补记。保存后右滑核对合成图预览及系统分享。
4. 长按共桌猫咪，默认选最新一餐。按住先上下选另一餐，再左右换档，松手后核对只更新选中餐。用今天已补记的一餐复核分享图的拍摄日期、餐别织纹及对应橘猫。左滑今天的另一餐，看桶盖跟手抬起；过线松手或点桶后，看桌布滑出、底色退淡、桶盖合拢和下一餐补位。点「撤销」核对原餐和照片恢复。再次删除并退出重开，核对饱腹感和删除结果。
5. Check camera and library inputs against the [photo acceptance cases](acceptance.md#记录补记与本机数据). Compare a single plate with space around it, a centered overhead noodle soup, a tilted bowl with sides, a pot, a shared table and a clipped dish. Verify conventional plating, porcelain and full-frame paper where appropriate. Swipe both ways between the suggestion and the original. Save each style, including landscape and portrait originals. Check the home scale beside the cat, the stitched border, full originals and matching orientation in the diary and history. Taps and long presses on photos should leave the diary open. Relaunch and verify saved styles. Swipe yesterday’s and older meals in both directions and confirm that sharing and deletion stay unavailable.
   - Use a table setting with text at the top. Test portrait, then landscape in both directions. Keep the phone tilted briefly before lowering it over the table. Roll it slightly around level, tap to focus, adjust exposure, then take the photo. Check the original and the paper suggestion for correct width, readable text and no inversion. Retake at the same angle.
   - With the camera still open, turn the level phone a quarter turn in either direction. Check the saved orientation in the diary and share preview. Repeat with portrait lock enabled. When opening the camera already flat with no prior direction, the app uses the system camera angle. Tilt the phone and lower it again to establish a new direction.
6. 在快门左侧打开相册，选择一张较早拍摄的餐照。核对重选可再次打开相册，取消后返回拍摄页。确认保存后，核对日记定位到新增记录，日期和餐别对应原拍摄时间，并可继续补记饱腹感。
7. 对着光线稳定的场景轻点餐盘，再轻点较远的物体，核对对焦框跟随点击且镜头重新对焦。上下拖动小太阳，核对实时取景和实拍照片的亮暗变化。再次点按时保留当前曝光补偿，点「重拍」后恢复自动曝光的默认值。
8. 有较早餐照时，检查首次打开优先展示今天。在「今天」顶部短拉，核对缝线和小箭头跟手出现，松手后回到今天。拉过门槛时核对触感，松手后核对「历史回顾」和最近的历史日。从历史分别慢推和快滑回今天，核对旧桌布向上离场，今天对齐时不回跳。点「回到今天」后立刻再下拉，重复两次并检查历史日一直对齐。核对今天、昨天和更早记录的单日桌布边距与宽幅比例一致。在天体模型上分别点按和左右滑一圈，核对日月年循环，切回地球时回到同一条时间线并对齐最近的历史日。在记录区空白左右滑时应保留当前视图。双指捏合和张开应逐级切换。在月视图点月份进入周记录，再点日期打开当周日桌布，最后点「回到今天」。

9. 点击首页猫头，核对它滑入个性化缩略图。点「完成」返回并确认原日记位置。切换外观、语言和触感反馈，退出重开核对设置。分别打开隐私政策、帮助、更新日志和恢复购买。
10. 在 Xcode 共享 scheme 下用 [本地 StoreKit 商品](../FullTake/Personalization.storekit) 验证解锁与恢复。在个性化页切换两枚备用图标，核对系统提示、桌面图标与设置缩略图。分别从照片和文件导入同一张透明 PNG，切换明暗底，确认整组替换。用不透明图片复测，核对原样式保留。再次打开并恢复默认。

餐别按拍摄时间所在时区自动判定。05:00–10:59 为早餐，11:00–15:59 为午餐，16:00–次日 04:59 为晚餐。从相册导入时优先使用照片内的拍摄时间和时区，缺少时区时使用当前时区，缺少拍摄时间时使用导入时间。记录和分享使用这餐保存的日期及时间。

验收结果见[任务进度](progress.md)。
重跑餐照批测见[餐照任务](tasks/T-022-meal-photo-processing.md#重跑照片批测)。

## 从 TestFlight 换到 App Store 正式版

内部 TestFlight 和正式版使用同一个应用标识 `com.fulltake.app`。保留已安装的 TestFlight 版，在 App Store 的 FullTake 页面直接安装正式版。以同一应用原位更新时，iOS 保留日记所在的应用支持目录。首次启动后先核对餐数、餐照与饱腹状态。删除应用会删除本机应用数据。[Apple TestFlight 安装说明](https://testflight.apple.com/) · [Apple 应用更新数据说明](https://developer.apple.com/library/archive/technotes/tn2285/_index.html) · [Apple 删除应用说明](https://support.apple.com/108429)

直装的 FullTake Trial 使用 `com.fulltake.app.settingstrial` 和独立的数据容器。正式版只会读取正式应用的容器。TestFlight 沙盒购买资格按 Apple 规则留在测试环境。[Apple TestFlight 内购说明](https://testflight.apple.com/)
