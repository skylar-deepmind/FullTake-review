# T-050 切回地球时恢复日记时间线

旧版下拉进入日档时展示最近历史日和今天。天体依次切完日、月、年后，顶部已回到地球，内容区仍可能显示月份卡片。在 iOS 26.3.1 的 iPhone 17 Pro 模拟器以点按、横滑各复现一轮，历史日标签都消失，月卡片仍存在。点「回到今天」后再下拉可重新打开原时间线。[复现结果](../../DerivedData/Verification/History-Day-Entry/DayEntryResults.xcresult)

日档切换复用首次下拉的定位逻辑，将最近历史日放回首屏。月视图、年视图和明确点选的日期按各自状态渲染，避免复用上一档的内容。从周记录点选日期和双指放大仍可进入对应日期。

## 验证与安装

- iOS 26.3.1 专项 4 项通过。分别点按和横滑循环，切回地球时「昨天」对齐首次下拉的位置，「今天」仍在同一条时间线上，月份卡片已退出。历史日期下钻、双指缩放和回到今天后再次下拉也通过。[专项结果](../../DerivedData/Verification/T-050/iOS26-Days.xcresult) · [原生关键帧](../../DerivedData/Verification/T-050/cycle-evidence.png)
- iOS 18.6 完整回归 37 项通过，两项真机相机和一项需较新模拟器的灵动岛测试按原有条件跳过。[回归结果](../../DerivedData/Verification/T-050/Regression.xcresult)
- 历史回顾 README GIF 截止年视图，其画面与步骤继续适用。README 链接和体积核对通过。
- 签名 Release 1.1（43）对应源码 `45a9213`，已在 iPhone 15 Pro Max 从 1.1（42）原位安装并启动。安装前后 8 条餐记录和 23 个餐照及记录文件的路径、大小、修改时间相符。手势验证在模拟器完成。[构建](../../DerivedData/Verification/T-050/signed-build.log) · [安装与记录核对](../../DerivedData/Verification/T-050/install-verification.txt)

定稿日、月、年画板保留既有布局，历史日画板旁附下拉、点按切回和横滑切回的关键帧。定稿页首新增构建标记，已打开命名版本核对。[Figma 命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=484-2145&version-id=2430154507922280342)
