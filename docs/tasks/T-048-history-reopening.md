# T-048 修复回到今天后再次下拉闪回

原生界面在「下拉进入历史 → 回到今天 → 再下拉」时可能立刻关闭历史。iOS 18.6 的 iPhone SE 模拟器与 iOS 26.3.1 的 iPhone 17 Pro 模拟器都在第二次下拉复现。滚动日志显示，系统布局在最近历史日定位后把偏移改回今天，触发了原本用于手动滚回今天的自动关闭。[iOS 18.6 复现](../../DerivedData/Verification/T-048/Baseline-Compact.xcresult) · [iOS 26.3.1 复现](../../DerivedData/Verification/T-048/Baseline-iOS26.xcresult) · [滚动日志](../../DerivedData/Verification/T-048/baseline-trace.log)

## 修复与验收

- 点「回到今天」时重新建立滚动视图并对齐今天顶部。下一次进入历史使用独立的定位请求，确认最新历史日的偏移和画面位置稳定后，才启用手动滚回的判断。
- 两种 iOS 版本均通过连续四次下拉和按钮返回。覆盖从历史日、月返回，检查第二次下拉对齐昨天。iOS 26.3.1 复测拍照后返回今天及从历史慢推、快滑回今天。通用 iPhone Release 构建通过。[iOS 18.6 专项](../../DerivedData/Verification/T-048/Reopening-Compact.xcresult) · [iOS 26.3.1 专项](../../DerivedData/Verification/T-048/Reopening-iOS26.xcresult) · [构建](../../DerivedData/Verification/T-048/release.log)
- iOS 18.6 的 iPhone 16 Pro 模拟器完整回归 36 项通过。两项真机相机测试和一项需较新模拟器的灵动岛测试按原有条件跳过。[完整回归结果](../../DerivedData/Verification/T-048/Regression.xcresult)
- 对照现有 README 历史 GIF，保留首次下拉和层级切换的示例。另录本轮连续往返。[复测录屏](../../DerivedData/Verification/T-048/reopen-demo.mp4) · [连续往返关键帧](../../DerivedData/Verification/T-048/reopen-evidence.png)

## 设计定稿对齐

- 对齐 `1.0（1）` 本地构建，源码提交 `d4df2d8`。核对定稿历史回顾的「回到今天」入口，在其旁补上原生手势往返关键帧。从定稿首页的构建标记可打开对应证据。已在 Figma 版本历史打开保存的命名版本。[Figma 命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=481-2145&version-id=2430096568260388213)
