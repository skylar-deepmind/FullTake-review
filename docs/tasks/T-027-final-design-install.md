# T-027 落地应用设计定稿并安装到 iPhone

2026-12-02，按用户要求将最新定稿接入原生应用并安装到配对的 iPhone。使用原工程的 `com.fulltake.app` 标识和用餐记录存储目录。[Figma 应用设计定稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=381-791)

- 首页按本地自然日显示昨天和今天，按实际拍摄日期归档。同一天相邻且已补记为同一状态的餐共桌。每餐保留自己的餐别织纹，待补记爪贴进入三猫补记。
- 桌布右滑分享，左滑删除。待补记发出原餐照，已补记发出满版餐别织纹、餐照、橘猫和拍摄日期。分享预览与系统分享使用同一张图片。历史详情展示餐照、状态、餐别和时间。
- 向更早记录翻进入历史。日视图的连续浏览覆盖最近七天，按天和月份分组。日、月、年复用定稿的天体素材，可从模型或记录区空白横滑切换。月卡进入当月周记录，点周记录里的日期进入该周的日桌布。
- 相机取景、拍后确认和补记沿用定稿的纸色、织纹与按钮，保留已完成的点按对焦和拖动曝光。紧凑灵动岛使用系统左右区域，保存后在右侧呈现饱腹感与对应猫咪。

## 真机安装与验收

- 使用工程签名构建 Release 1.0（构建 2），原位更新 iPhone 15 Pro Max（iOS 27.2.1）上的 `com.fulltake.app` 并启动。设备应用列表返回 1.0（构建 2）。升级前后应用目录的 7 个用餐记录标识一致。[签名构建](../../DerivedData/Verification/T-027/signed-magnify.log) · [安装](../../DerivedData/Verification/T-027/install.log) · [启动](../../DerivedData/Verification/T-027/launch.log)
- 真机验证了历史横滑、月内下钻、单餐和返回今天，以及相机点按对焦、拖动曝光、实拍和重拍。开发期间的一次捏合用例误触餐照，最终改用原生 SwiftUI 捏合手势后，已在 iOS 18.6 模拟器验证日到月到年、年回月。[真机用例](../../DerivedData/Verification/T-027/final-device.xcresult) · [捏合复测](../../DerivedData/Verification/T-027/native-magnify.xcresult)
- 真机核对了拍照保存、首次灵动岛展开、三猫双向循环、保存反馈与日记回写。第二次活动由系统创建，自动化在系统桌面等待待补记入口超时，未复核这一轮从灵动岛进入应用补记。[灵动岛复测](../../DerivedData/Verification/T-027/activity-device.xcresult)
- 安装版本对应的 iOS 18.6 模拟器测试通过 17 项，跳过 2 项真机用例。覆盖空日记、拍照预览和重拍、同状态拼桌、保存重开、桌布分享和删除、两种系统分享，以及历史横滑、捏合和下钻。[最终模拟器报告](../../DerivedData/Verification/T-027/installed-source-sim.xcresult)
