# T-032 灵动岛切换饱腹感响应

2026-12-03 用户报告点击展开的灵动岛右侧猫咪后，偶尔很久才会切换。

## 排查和改动

- 用 iPhone 15 Pro Max（iOS 27.2.1）上的隔离应用对比。各依次点击 7 次左右相邻猫咪，同时记录测试发送点击、App Intent 执行和系统无障碍树出现新状态的时间。旧版的一次右切在 App Intent 提交后约 1.81 秒才读到新档，旧版 7 次 App Intent 仅用 2.1–5.5 ms。测试发出动作到读到新档的时间含 XCTest 和无障碍查询开销。[旧版报告](../../DerivedData/Verification/T-032/baseline-retry.xcresult) · [旧版计时](../../DerivedData/Verification/T-032/baseline-summary.txt)
- 让猫咪轨道通过 WidgetKit 的 `invalidatableContent` 提供等待更新反馈。轨道每次横移一个位置，动画时长设为 0.16 秒，开启减弱动态效果时直接换档。状态循环、点击区与保存回执沿用原交互。[系统交互文档](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) · [灵动岛代码](../../FullTakeActivity/MealActivityWidget.swift)
- 新版同一流程 7 次从测试发送点击到读到新按钮为约 0.60–0.69 秒，App Intent 返回到读到新按钮为约 0.23–0.29 秒。旧版分别为约 0.56–2.12 秒和 0.25–1.81 秒。新版这一轮没有重现长尾，典型点击到新按钮的中位数仍接近。此计时测到系统可查询状态，未逐帧测量实际显示或点击反馈。实测双向回绕、中间猫保存、收起和日记回写均通过。[新版报告](../../DerivedData/Verification/T-032/faster.xcresult) · [新版计时](../../DerivedData/Verification/T-032/faster-summary.txt) · [展开状态](../../DerivedData/Verification/T-032/island-top.png)

## 原位更新

- iOS 18.6 模拟器 22 项通过，2 项真机用例跳过。[模拟器回归](../../DerivedData/Verification/T-032/simulator.xcresult)
- 已验证通用 iPhone 签名 Release 1.0（构建 12）并原位替换 iPhone 15 Pro Max 上的构建 11。升级前后的 10 条记录和 24 个已有文件的路径、文件大小、修改时间一致，核对新版已启动、进程仍在运行。已清理耗时测试使用的隔离应用。[签名构建](../../DerivedData/Verification/T-032/release.log) · [安装](../../DerivedData/Verification/T-032/Installed/install.log) · [记录核对](../../DerivedData/Verification/T-032/Installed/verification.txt)
