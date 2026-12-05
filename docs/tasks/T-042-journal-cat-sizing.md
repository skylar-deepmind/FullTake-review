# T-042 放大长按选择器并统一桌布小猫尺寸

2026-12-05，根据试用构建 37 的反馈调整首页。长按浮层最宽从 176 pt 增至 272 pt，三只猫围绕各自的中心显示，并在屏幕较窄时缩放。选中的小猫比两侧更大，左右换档仍保持原先的手指移动距离。对比紧凑浮层、宽幅浮层与居中三栏后，在试用版采用宽幅浮层。[三版对照](../../DerivedData/Verification/T-042/picker-comparison.png)

单餐和共桌共用桌布右侧的中心与尺寸规则。沿用日记定稿的餐照和猫咪布局，以猫咪可见轮廓的面积校正默认插画的宽度，保留「很撑」的横卧姿势。历史日桌布也采用同样的尺寸比例。导入的自定义图组继续按组保持相对缩放比例。[Figma 定稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=381-791) · [同一桌布的三个实际截图](../../DerivedData/Verification/T-042/saved-states.png)

## 验证

- iOS 18.6 窄屏模拟器通过首页长按、共桌换档、删除与撤销、重启保留及历史桌布滑动。新增同一餐三档猫咪位置回归，通过实际长按保存后核对三档猫咪框位置和尺寸一致。[窄屏回归](../../DerivedData/Verification/T-042/Compact.xcresult) · [三档位置](../../DerivedData/Verification/T-042/ThreeStates.xcresult)
- 常规 iOS 18.6 模拟器通过 18 项单元测试和 3 项界面测试，覆盖首页长按、拍后预览及分享。通用 iPhone Release 无签名构建通过，README 的操作说明仍适用，链接及 GIF 大小核对通过。[模拟器回归](../../DerivedData/Verification/T-042/Simulator.xcresult) · [Release 构建](../../DerivedData/Verification/T-042/release.log)
- iPhone 15 Pro Max 通过首页及共桌长按改档、撤销和重启回归。FullTake Trial 1.0（构建 38）原位更新并启动。试用容器升级前后的七条餐记录文件路径、大小和修改时间一致。[iPhone 回归](../../DerivedData/Verification/T-042/iPhone-Final.xcresult) · [启动记录](../../DerivedData/Verification/T-042/launch.json)

## 修复松手后的小猫残影

2026-12-05，回看构建 38 的录屏，确认浮层收起和桌布重排的两段动画会叠画旧猫。把浮层收起和饱腹感保存放在同一个无动画的界面更新中，已经加载的餐照通过有内存上限的缩略图缓存复用。逐帧核对合桌和分桌，松手后的画面直接显示新位置的猫咪与餐照。[修复前后对照](../../DerivedData/Verification/T-042/Ghost/before-after.png) · [修复后完整录屏](../../DerivedData/Verification/T-042/Ghost/final.mp4)

- 窄屏 iOS 18.6 模拟器通过三档位置、长按与共桌切换、历史桌布操作 3 项界面回归。常规模拟器通过 18 项单元测试及系统分享回归。通用 iPhone Release 无签名构建通过。[窄屏验证](../../DerivedData/Verification/T-042/Ghost/Compact-Final.xcresult) · [常规模拟器](../../DerivedData/Verification/T-042/Ghost/Simulator-Final.xcresult)
- iPhone 15 Pro Max 通过三档位置、长按及共桌 2 项界面回归。FullTake Trial 1.0（构建 40）已原位启动，七条餐记录的路径、大小和修改时间一致。[真机验证](../../DerivedData/Verification/T-042/Ghost/iPhone-Final.xcresult) · [启动记录](../../DerivedData/Verification/T-042/Ghost/launch-final.json)
