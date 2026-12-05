# T-043 同步 Figma 定稿并分发内部 TestFlight

2026-12-05 用户要求按当前实装更新 Figma 唯一设计稿，并分发新的内部 TestFlight。应用源码以本地 `1f61388` 为准，内测版本取 1.1（41），接续 1.0 首发线和独立试用构建 40。

## Figma 唯一设计稿

- 原位更新今天首页、三档橘猫素材与桌布比例。补齐长按爪贴、三档浮层、先选餐的共桌浮层及松手收起的行为说明，原型可从首页进入并返回保存状态。[长按与拍后实装画板](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=462-2125)
- 更新装盘、可切换的原图、仅原图及处理中状态。画板可横滑或点分页圆点切换两个可用样式。保存原图后的日记保持矩形比例。同步分享弹窗方形织纹、待补记原照留白和已补记成图。[拍后确认](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=382-999) · [分享弹窗](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=391-2089)
- 历史日采用实装桌布比例与原图矩形，原单餐详情退出当前原型。右滑分享和左滑删除已有画板与原型连线。旧代码层移至现有历史归档页，设置区保留既有定稿。回读了连线、节点和素材，并查看拍后状态、长按浮层、历史日与分享卡的 Figma 渲染。[历史日](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=417-2181)

## 内部 TestFlight

- 签名归档和 TestFlight Internal Only 导出成功。校验主应用 `com.fulltake.app` 和实时活动扩展 `com.fulltake.app.mealactivity` 均为 1.1（41），最低系统为 iOS 17.0。IPA 通过 `codesign --verify --deep --strict`，已核对主应用内的隐私清单。[归档](../../DerivedData/Verification/T-043/FullTake-1.1-41.xcarchive) · [分发包](../../DerivedData/Verification/T-043/Export/FullTake.ipa)
- iOS 18.6 模拟器回归通过 18 项单元测试和 13 项界面测试，跳过 3 项依赖真机相机或灵动岛的用例。README 的链接及 GIF 体积核对通过。[模拟器回归](../../DerivedData/Verification/T-043/Regression.xcresult)
- 用户重新登录 Xcode 和 App Store Connect 后，命令行仍返回 `Failed to Use Accounts`。改用 Xcode Organizer 的 TestFlight Internal Only 上传，Apple 在 14:55（北京时间）确认收件。App Store Connect 显示版本 1.1（41）正在处理。上传提示 iOS 26.2 SDK 将从 2027 年 4 月起不再满足提交要求，本次上传成功。[上传回执](../../DerivedData/Verification/T-043/organizer-upload-receipt.log)
- 2026-12-05，Apple 完成构建处理后，将 1.1（41）添加到现有「FullTake 内部测试」群组。重新打开群组，确认 1 名测试员、2 个构建版本，1.1（41）标记为「内部」及「正在测试」。构建详情 · [群组状态](../../DerivedData/Verification/T-043/testflight-group-41.txt)
