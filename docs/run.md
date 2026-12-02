# 构建与运行 FullTake

FullTake 面向 iOS 17.0 及以上的 iPhone，使用 SwiftUI、AVFoundation、ActivityKit、Vision、Core ML 和系统分享面板。使用的抠图模型随工程打包，构建无需额外安装依赖。

## 在 Xcode 运行

1. 打开 [FullTake.xcodeproj](../FullTake.xcodeproj)，选择共享 scheme `FullTake`。
2. 调试真机时，连接并解锁 iPhone。在 `FullTake` 和 `FullTakeActivity` 两个 target 的 **Signing & Capabilities** 中启用自动签名，并选择同一开发团队。如需更改 Bundle Identifier，实时活动扩展须保留应用 Bundle Identifier 前缀。
3. 选择 iPhone 并点击运行。点「记一餐」进入拍摄页。首次使用拍摄时允许相机权限。轻点取景画面指定对焦和测光位置，上下拖动对焦框旁的小太阳可调亮或调暗。也可点快门左侧的相册图标选择一张照片。预览装盘或带框原图后，点绿色对勾保存，或点红色回转箭头重拍或重选。
4. 用模拟器可运行历史、补记和分享测试。拍摄页会显示「当前设备无法使用相机」，仍可点相册图标导入。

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

1. 首次运行后拍一餐，核对快门上方有构图提示。预览时点重拍，再关闭相机，核对首页仍为空。接着拍摄并确认两餐，核对每次确认后待补记入口出现在时间线底部。完全退出应用再打开，核对照片、拍摄日期和由旧到新的顺序。
2. 在启用实时活动且带灵动岛的 iPhone 上，拍照后返回系统桌面。长按灵动岛，点两侧猫咪循环切换，点中间猫咪保存。核对对勾反馈、活动收起并且同一餐回写首页。
3. 在首页长按一条待补记的餐，选「用餐详情」，核对可分享完整餐照。「存储到文件」应可用，存入相册入口应隐藏。返回首页轻点这条餐，左右滑动补记页后点中间猫咪，核对同一餐的状态和补记后的分享图片。
4. 用跨日补记的一餐复核分享日期。从已补记的餐打开详情，核对饱腹状态和餐别以只读方式呈现。删除另一餐后退出重开，核对已补记结果保留、被删的餐已移除。
5. 拍一张留出桌面边缘的单盘，再拍一张贴边或包含多盘的照片。核对通过检查的餐照可在详情切换装盘和完整画面，回退时完整画面保留在细框内。
6. 在快门左侧打开相册，选择一张较早拍摄的餐照。核对重选可再次打开相册，取消后返回拍摄页。确认保存后，核对日记定位到新增记录，日期和餐别对应原拍摄时间，并可继续补记饱腹感。
7. 对着光线稳定的场景轻点餐盘，再轻点较远的物体，核对对焦框跟随点击且镜头重新对焦。上下拖动小太阳，核对实时取景和实拍照片的亮暗变化。再次点按时保留当前曝光补偿，点「重拍」后恢复自动曝光的默认值。

餐别按拍摄时间所在时区自动判定。05:00–10:59 为早餐，11:00–15:59 为午餐，16:00–次日 04:59 为晚餐。从相册导入时优先使用照片内的拍摄时间和时区，缺少时区时使用当前时区，缺少拍摄时间时使用导入时间。记录和分享使用这餐保存的日期及时间。

验收结果见[任务进度](progress.md)。
重跑餐照批测见[餐照任务](tasks/T-022-meal-photo-processing.md#重跑照片批测)。
