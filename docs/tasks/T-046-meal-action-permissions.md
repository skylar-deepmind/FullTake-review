# T-046 仅允许当日餐照分享与删除

2026-12-07 用户确认，分享仅限今天已补记的餐，删除仅限今天的餐。昨天和更早的餐保留查看和饱腹记录功能。手势、辅助功能菜单、分享预览提交与删除执行使用同一日期规则。日期按日记里的拍摄日判断，待补记状态在提交分享前从已保存记录读取。

## 原生验收

- iOS 18.6 回归共 38 项。初次通过 34 项、跳过 3 项，剩余一项在今天的餐滚到可见区域前发起了分享手势。补上定位后，于 iPhone 16 Pro 和 iPhone SE 模拟器通过。单元测试还覆盖拍摄时区与午夜失效。[回归](../../DerivedData/Verification/T-046/Regression.xcresult) · [iPhone 16 Pro 复测](../../DerivedData/Verification/T-046/Archive-Retest.xcresult) · [iPhone SE 复测](../../DerivedData/Verification/T-046/Compact-Archive.xcresult)
- 实际画面核对今天待补记的餐左滑删除和撤销、补记后打开系统分享，以及昨天与更早记录的双向滑动。从月视图进入周记录后，今天的餐依旧可以分享。[界面证据](../../DerivedData/Verification/T-046/permissions-evidence.png)
- 无签名 iPhone Release 构建通过，三语帮助已同步。README 分享示例重录了今天已补记的餐。[构建日志](../../DerivedData/Verification/T-046/release.log) · [分享示例](../readme/share.gif)

## Figma 定稿

本地验收构建为 1.0（1），源码 `e2631c9`。已将待补记分享、历史日分享删除的旧画板和热区移入原有归档。回读今天已补记的分享卡与系统面板、今日删除入口及历史回到今天的入口，核对定稿页的构建标记和证据。[现行定稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=478-2145) · [本轮命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=478-2145&version-id=2430087853777913814)
