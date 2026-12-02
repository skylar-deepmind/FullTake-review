# T-028 细化日记手势与饱腹感编辑

- 天体横滑进度驱动地球、月亮和太阳的位置、尺寸与轨道透明度。松手后以弹簧动画完成切换或回到当前档。继续同向滑动按日、月、年循环，反向滑动回退。
- 分享和删除区按拖动距离连续加深。垃圾桶盖绕桶口右侧逐渐抬起，桶身和桶盖同步变红。拉到确认距离时反馈轻触感，松手执行。
- 首页先对齐今天。翻过昨天后，靠近历史边界时短暂放慢视觉位移，进入与退出使用不同阈值，越过边界时给一次触感反馈。
- 首页餐照停止跳转。长按猫咪或待补记爪贴打开选择器，左右滑动后点中间猫咪保存。已补记的餐从当前档开始；共桌默认选最新一餐，可从选单切换，保存只更新选中的记录。历史回顾仍可查看单餐详情。

## 验证

- iOS 18.6 模拟器通过 18 项，跳过 2 项真机用例。iOS 26.3.1 模拟器通过 3 项针对性用例，覆盖历史层级、首页长按与重启、删除及系统分享。[整轮回归](../../DerivedData/Verification/T-028/regression.xcresult) · [iOS 26 手势回归](../../DerivedData/Verification/T-028/sim26.xcresult) · [验证录屏](../../DerivedData/Verification/T-028/gestures.mp4)
- iPhone 15 Pro Max（iOS 27.2.1）通过首页今天优先、历史横滑与下钻、长按爪贴及共桌猫咪、重新分组、删除和重启保留两项流程测试。签名 Release 1.0（构建 3）已安装并启动，升级前后 6 条本机记录的标识一致。[真机测试](../../DerivedData/Verification/T-028/iphone.xcresult) · [签名构建](../../DerivedData/Verification/T-028/signed-final.log) · [安装](../../DerivedData/Verification/T-028/install.log)

## 日期交界与拍照返回首页修正

- 触感改在昨天最后一餐和「今天」标题之间触发。往返跨越各触发一次中等力度的反馈，扩大缓速范围和最大位移差。进入历史的标题切换与日期触感独立处理。
- 今天的照片保存后，按整段今天内容对齐首页。今天的餐照较少时，保留它们下方的留白；较早相片仍按原拍摄日期定位。
- 模拟器复现旧版保存后「今天」标题下移约 185 点。修正后在 iPhone 15 Pro Max 用真实相机拍摄当天第一餐，核对「今天」保持原位、昨天留在首屏之外，以及手动往返两天。[复现](../../DerivedData/Verification/T-028/Boundary/before.xcresult) · [真机复测](../../DerivedData/Verification/T-028/Boundary/device-recheck.xcresult)
- iOS 18.6 模拟器通过 19 项、跳过 2 项真机用例。新用例确认从拍照返回时没有跨界反馈，手动来回各跨界一次时各请求一次反馈。[模拟器回归](../../DerivedData/Verification/T-028/Boundary/regression.xcresult) · [触感条件记录](../../DerivedData/Verification/T-028/Boundary/feedback-simulator.log)
- 签名 Release 1.0（构建 4）已原位安装并启动。升级前后 5 条原有记录标识一致。[构建](../../DerivedData/Verification/T-028/Boundary/signed-build.log) · [安装](../../DerivedData/Verification/T-028/Boundary/install.log)

## 加强日期交界并同步饱腹感定稿

- 列表刚离开「今天」就切换到「历史回顾」。加强昨天最后一餐与今天标题之间的阻力，限制短划松手后的惯性，继续拖动可顺畅进入历史。往返跨过交界时继续提供触感。
- 饱腹感统一使用定稿的橘猫原图。[还饿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=382-785) · [刚刚好](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=382-787) · [很撑](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=382-789)
- iPhone 15 Pro Max（iOS 27.2.1）通过两项测试，覆盖短划后切换标题且「昨天」仍留在屏幕外、继续翻阅与返回，以及实拍后首屏保持在今天。签名 Release 1.0（构建 5）已原位安装并启动，升级前后的 5 条本机记录标识一致。[真机测试](../../DerivedData/Verification/T-028/Refinement/iphone-final.xcresult) · [签名构建](../../DerivedData/Verification/T-028/Refinement/signed-final.log) · [安装](../../DerivedData/Verification/T-028/Refinement/install.log)
- iOS 18.6 模拟器整轮回归通过 19 项，2 项真机用例按预期跳过。[模拟器回归](../../DerivedData/Verification/T-028/Refinement/regression-final.xcresult)
