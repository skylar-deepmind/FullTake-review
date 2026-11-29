# T-016 灵动岛与应用内饭后补记

2026-11-28 交付浏览器原型和 Figma 设计，供试用和比较。

## 体验入口

- [本地原型](http://127.0.0.1:4176/)在 Codex 右侧打开。画面按 iPhone 15 Pro Max 的 430 × 932 pt 搭建，根据面板空间等比缩放。
- [Figma 可编辑设计稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=192-1118)位于「当前方案 · 日记与补记」。[从饭前拍照开始的 Figma 主流程](https://www.figma.com/proto/z371eGnHTKk5a1lNtXUtXs?page-id=5%3A279&node-id=192-1125&starting-point-node-id=192%3A1125)。
- 需要重新启动本地预览时，在仓库根目录运行 `python3 -m http.server 4176 --bind 127.0.0.1 --directory docs/design/T-016-after-meal`。

| 方案 | 灵动岛 | 应用内 |
| --- | --- | --- |
| A · 日记卡片 | 三只橘猫卡片，选好后确认 | 点日记餐卡打开底部补记面板 |
| B · 单餐详情 | 横向分段选择，选好后确认 | 单餐详情直接显示饱腹感和餐别 |
| C · 待补记列表 | 先选状态，再在独立回执式画面确认或重选 | 从待补记筛选进入纵向补记面板 |

## 两条路径

- 饭前按快门保存示例餐照，返回手机桌面时显示「待补记」。长按展开，选择「还饿」「刚刚好」或「很撑」，确认后先显示「已补记」，再收起活动。重新打开 FullTake 后，同一餐显示已选状态。
- 直接回 FullTake 后点该餐，可以手动补记和校正餐别。保存后，同一餐变为已补记，再回桌面时活动已经结束。
- 原型假设拍照保存后即为该餐准备活动，离开应用即显示，无用餐倒计时。浏览器以示例餐照模拟快门，使用页内状态演示。iOS 17+ 实装应在前台保存成功时启动 Live Activity，展开交互用 App Intents，保存成功后提交最终状态并结束活动。系统对灵动岛退出时序和动画的实际表现需要真机验证。[Apple 实时活动文档](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)

## 验证

- 浏览器验证了真实指针长按、键盘展开、轻点回到应用、选前确认禁用、选中后确认、成功状态和收起、回到日记保持同一餐的结果，以及应用内改餐别、退出保留待补记和 C 版确认前重选。
- 用窄视口核对三个方案的画面和完整机身显示，并确认 Codex 右侧浏览器已打开原型。浏览器截图存于本地 `DerivedData/Verification/T-016/` 的 `A-Island-Side.png`、`B-Detail.png` 和 `C-Sheet.png`。
- Figma 核对了三版全稿截图、三档橘猫组件和原型画板尺寸，以及 A 版的进入、长按、确认、自动收起和返回日记连线。全稿截图存于同一目录的 `Figma-After-Meal.png`。
- 本次为设计原型。真机 ActivityKit 行为和应用测试尚未验证。

## 按新增注释修订设计

- 2026-11-28 依据 6 条当前注释修改 [Figma 工作稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=203-1221)。采用注释指定的「撑了么」逐餐时间曲线首页。拍照后回到同一首页，新餐显示「饭后补记」入口。应用内入口通往独立页面。
- 灵动岛展开后左侧显示实拍餐照，右侧显示无底纹的三档橘猫。应用内和灵动岛均可循环滑动「还饿」「刚刚好」「很撑」。点当前橘猫直接保存，灵动岛先显示「已补记」，再自动收起。
- 清除了旧「刚刚好」橘猫腹线注释，并把 5 条新注释移到新版对应图层。指向首页来源的第 6 条注释保留在原稿。将旧确认按钮、日记卡片和弹窗画板移入早期方案归档。
- 已目视复核 19 个 430 × 932 pt 状态画板，检查 3 档双向循环、6 个直接保存目标、3 个自动收起和首页回写目标。定稿截图为 `DerivedData/Verification/T-016/Figma-After-Meal-Revision.png`。[Figma 原型](https://www.figma.com/proto/z371eGnHTKk5a1lNtXUtXs?page-id=5%3A279&node-id=203-1229&starting-point-node-id=203%3A1229)
- 本次修订范围是 Figma 设计稿和其中的原型。无 iOS 真机验证。

## 按第二轮注释精简显示与收起动画

- 2026-11-28 处理 5 条新注释，清理上一轮 6 条已完成的注释，并把本轮注释移到新版对应图层。[当前 Figma 工作稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=203-1221)
- 灵动岛三只猫的相邻中心间距从约 100 pt 收紧至 61 pt。移除猫咪状态小字和滑动指示。应用内补记去掉页面底部的操作提示，保留三档名称。
- 保存反馈以叠在猫身上的对勾表达。Figma 三档均连到带对勾的展开态、收起过渡态和恢复后的系统区域，宽度依次为 408、196、126 pt。对勾尺寸随收起缩小并消失。
- 记录前、待补记和完成后的首页都沿用已定稿的趴睡橘猫。新增 [首次打开的空白首页](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=210-417)，使用同一趴睡猫、柿釉方盘和「记一餐」按钮，画板为 430 × 932 pt。
- 已核对当前工作稿的三档左右滑、对勾收起连线和空白首页素材。全稿截图存于 `DerivedData/Verification/T-016/Figma-After-Meal-Revision-2.png`。本次为 Figma 设计修订，无 iOS 真机验证。

## 时间线正序和 iPhone 实装

- 2026-11-28 在 Figma 将记录前、待补记、补记完成和原版参考首页共 6 个画面统一改为从旧到新。最新一餐和补记入口在时间线底部。[拍照后首页](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=203-1277)
- SwiftUI 首页展示趴睡橘猫、交错餐照、日期及手绘曲线。首次打开保留柿釉方盘。拍照保存后定位到最新记录。应用内独立补记页支持三档循环横滑，轻点当前橘猫保存并返回首页。
- ActivityKit 扩展在拍照保存后建立该餐的实时活动。长按展开后左侧显示餐照缩略图，右侧可点两侧橘猫循环切换，点中间橘猫保存。成功后先显示猫身上的对勾，再结束活动由 iOS 收起。应用内保存同一餐也结束活动。原生实时活动把直接交互交给按钮或开关，左右滑动保留在应用内。[Apple 实时活动交互文档](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities)
- iPhone 15 Pro Max（iOS 27.2.1）签名安装通过。用独立测试数据在真机实际拍摄两餐，验证空白首页、待补记入口、灵动岛长按与切换、同一餐保存、对勾和收起，以及应用内横滑、保存、首页从旧到新和实时活动结束。对勾和收起的屏幕截图已目视核对。当时实拍餐照偏暗。
- iOS 18.6 模拟器通过 6 项测试，真机专用测试在模拟器上跳过。通用 iPhone Release 无签名构建通过。真机、模拟器和 Release 结果分别见本地 `DerivedData/Verification/T-016/Implementation/` 下的 `Physical-Receipt.xcresult`、`Simulator-Final.xcresult` 和 `ReleaseFinal.log`。真机回执和收起截图见该目录的 `PhoneAcceptance/`。

## 第三轮注释调整猫咪比例

- 2026-11-29 按两条新注释放大六个可见首页状态里的 16 处餐后感受插画，覆盖「还饿」「刚刚好」「很撑」。按坐、站、趴的原画比例缩放，在时间文字旁对齐落脚位置。[首页三档对照](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=7-565)
- 灵动岛三个状态的猫咪点击区统一为 62 pt，中心间距统一为 64 pt，并对齐落脚线。中间仍略大以标明当前可保存的状态。同步调整对勾回执和收起过渡的猫咪比例。[灵动岛三档对照](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=203-1221)
- 清理上一轮 5 条注释，保留本轮 2 条。核对三档循环切换、点猫保存和自动收起连线。设计截图存于本地 `DerivedData/Verification/T-016/CatScale/`。本轮修改范围为 Figma，未运行 App 验证。

## 补记原型的连续横滑

- 2026-11-29 更新灵动岛和应用内补记的 Figma 原型。猫咪画稿在裁切轨道内同方向移动一个间距，边缘的猫随轨道进出。到达下一档后，原型在相同画面位置续接循环，点猫保存的入口保留。
- 核对两个入口共 12 条正反向过渡，覆盖三档之间的切换及两端回绕。核对每只猫在原画与过渡画板之间的身份和位移，确认过渡终点的三只可见猫与静止画板逐项对应。对照截图见 `DerivedData/Verification/T-016/CarouselMotion/`。[全流程原型](https://www.figma.com/proto/z371eGnHTKk5a1lNtXUtXs?page-id=5%3A279&node-id=203-1229&starting-point-node-id=203%3A1229&scaling=scale-down)

## 连续横滑原生实装与真机验证

- 2026-11-29 将 0.28 秒的横移动效实装到 SwiftUI 补记页和灵动岛。应用内的猫跟随手指滑动，灵动岛长按展开后点左右猫切换。三档共用一条可循环的轨道，每次换档只移动一格，回绕时延续当前方向。开启 iOS 的「减弱动态效果」后直接切换。
- iPhone 15 Pro Max（iOS 27.2.1）签名安装，8 项测试通过。实际拍照两次，验证两处各自的双向切换与回绕、轻点灵动岛返回对应补记页、点中间猫保存、对勾和灵动岛收起、两餐从旧到新排列，以及编辑、删除、重开后保留记录和系统分享面板。测试使用独立数据。
- iOS 18.6 模拟器 7 项通过，真机专用测试跳过。通用 iPhone Release 构建通过。应用内动效已用模拟器录屏逐帧核对。灵动岛在真机上核对了切换方向、切换前后的画面和保存回执，真机录屏未成功导出，未复核中间帧。证据见本地 `DerivedData/Verification/T-016/NativeCarousel/` 下的 `App-Contact.png`、`PhoneScreens/`、`Physical.xcresult`、`PhysicalVisual.xcresult`、`Simulator.xcresult` 和 `Release.log`。

## 移除饱腹感和餐别编辑

- 2026-11-29 移除应用内饭后补记页右上角的用餐详情入口。补记仍可左右滑动选猫，点中间猫保存。首次保存后，再次请求写入时保留首次结果。已补记详情显示已保存状态和餐别，提供分享、删除。待补记的餐可在时间线上长按进入详情，以便查看、分享原照或删除。
- 新餐按拍摄时设备所在的时区判定餐别，05:00–10:59 为早餐、11:00–15:59 为午餐、其余为晚餐。旧记录沿用已保存的餐别。当前 Figma 的三档补记和六个横滑过渡画板均已是简化后的入口，核对右上角及原型连线后沿用现有版本。[饭后补记原型](https://www.figma.com/proto/z371eGnHTKk5a1lNtXUtXs?page-id=5%3A279&node-id=203-1438&scaling=scale-down)
- iPhone 15 Pro Max（iOS 27.2.1）上的 4 项界面测试全部通过，覆盖拍照、两条补记路径、灵动岛自动收起、只读详情、删除和待补记及已补记的分享。Xcode 首轮未能启动真机单元测试，独立运行时把分享日期的文字识别限定到日期区域，最终 4 项单元测试全部通过。iOS 18.6 模拟器 7 项通过，真机专用测试跳过。通用 iPhone Release 构建通过，测试后已打开正式应用数据。日志及截图存于本地 `DerivedData/Verification/T-016/ReadOnlyFollowUp/` 的 `Physical.log`、`PhysicalUnitFinal.xcresult`、`Simulator.xcresult`、`SimulatorUnitFinal.xcresult`、`Release.log` 和 `PhoneScreens/`。

## 灵动岛猫咪位置调节原型

- 2026-11-29 增加[本地可点击原型](http://127.0.0.1:4176/?tune=1)。打开即展开灵动岛，手机旁的四根滑杆分别控制左右位置、上下位置、整体大小和相邻中心间距，点击区随猫移动。三组参数可直接比较，点「当前」恢复默认的 0 pt、0 pt、100% 和 64 pt。“从拍照开始”可重新体验补记并保留当前参数。
- 在浏览器通过指针和键盘调节滑杆，检查参数、猫咪与餐照的画面位置、三组预设及 390 px 窄屏。实走拍照、退出应用、长按展开、双向切换、对勾与收起、日记回写、应用内横滑保存。证据在本地 `DerivedData/Verification/T-016/IslandTuning/`。本轮交付浏览器原型。

## 同步选定的灵动岛猫咪布局

- 2026-11-29 从用户正在操作的浏览器原型读取横向 +18 pt、纵向 −6 pt、大小 112%、相邻中心间距 78 pt。Figma 同步三张展开画板、六张切换过渡、三张保存回执和三张收起过渡。展开态三只猫的中心分别为 197、275、353 pt，落脚线为 120 pt。点击区跟随猫咪。核对六条过渡的落点，以及三个保存回执和收起目标。[Figma 灵动岛原型](https://www.figma.com/proto/z371eGnHTKk5a1lNtXUtXs?page-id=5%3A279&node-id=203-1336&starting-point-node-id=203%3A1229&scaling=scale-down)
- iPhone 的灵动岛展开态采用同组参数，按系统内容边距放置轨道，点击区间距与画面共用 78 pt。保存时对勾跟随选中猫的位置。测试坐标以 SpringBoard 返回的点击区宽度校准。
- iPhone 15 Pro Max（iOS 27.2.1）签名安装后，真机通过实拍、长按展开、两侧点击及双向回绕、保存对勾、自动收起和日记回写。展开及保存截图已目视核对，测试结束后已打开日常使用的应用。iOS 18.6 模拟器 7 项通过，真机专用测试跳过。通用 iPhone Release 构建通过。证据见本地 `DerivedData/Verification/T-016/TunedIsland/` 下的 `PhoneFinal.xcresult`、`Expanded.png`、`Saved.png`、`Ended.png`、`Simulator.xcresult` 和 `Release.log`。

## 灵动岛餐照与猫咪对齐

- 2026-11-29 修复展开态左侧餐照被布局压成窄竖条。餐照上限为 128 × 64 pt，始终按 2:1 居中裁切显示。应用按展开区的可用宽度等比缩小，并给猫咪留出至少 14 pt。照片下沿沿用猫咪的落脚线。
- Figma 的 12 张展开、切换和保存画板使用同一餐照尺寸。浏览器调节原型以用户已选参数为「当前」，照片随猫组的位置及留白自适应。浏览器验证原始 880 × 1100 的竖图正常显示为横照，验证猫组左移时的照片缩小与间距，并走通切换和保存收起。[本地调节原型](http://127.0.0.1:4176/?tune=1)
- 在 iPhone 15 Pro Max（iOS 27.2.1）上签名安装，测得 128 × 64 pt、与猫轨道同一落脚线，餐照边缘与左侧点击区有间隔。真机通过两侧切换、回绕、保存对勾、自动收起和日记回写。真机截图中的测试餐照较暗。通用 iPhone Release 构建通过，测试后已打开日常使用的 App。证据在本地 `DerivedData/Verification/T-016/IslandPhoto/`，含 `PhoneFinal.xcresult`、`Expanded-Full.png`、`Saved.png`、`Browser.png` 和 `ReleaseFinal.log`。
