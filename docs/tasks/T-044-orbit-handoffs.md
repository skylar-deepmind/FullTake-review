# T-044 历史回顾天体原位交接

日、月、年沿用当前三档静态构图。每次横滑时，旧天体顺着手指方向收小淡出，新天体从相反一侧顺着同一方向进入自己的位置。地球在变换主次角色时先淡后显，避免同时看到两个地球。

日档的短弧与月、年档的椭圆对应到同一条可变形轮廓。滑动进度改变轮廓的宽度、倾角和下半弧的可见度，天体和轨道仍留在右上角原有区域。

- **原位收放**的主天体横移 20 点，收放与轨道变形同时进行。
- **沿弧交接**的主天体横移 24 点，交接时沿浅弧移动，轨道同步轻倾。
- **轨道先行**的主天体横移 14 点，轨道更早展开，天体随后就位。

在浏览器对每档出入和两个方向抽样。三版各核对 12 条手势路径，每条 21 个位置。旧与新天体的横坐标均沿手势方向单调变化，轨道保持可见并连续改变宽度。另在 320 px 核对实际拖动、短拖回弹、反向回退、单指触摸、减少动态效果及从年档进入月份。[逐帧与交互结果](../../DerivedData/Verification/T-044/InPlace/browser-motion.json) · [月到年中途画面](../../DerivedData/Verification/T-044/InPlace/unfold-month-year-mid-320.png)

## 原生实装与验收

2026-12-07 用户选定「原位收放」。在原有天体按钮内让天体逐个跟手交接，主天体最多横移 20 点，卫星位置的地球最多横移 9 点。轨道在当地插值变形。松手后从当前进度继续，未过 24 点门槛或手势被取消时回到起始档。开启减少动态效果时直接切换档位。

- 单元测试核对六种起止档位及两个方向，共 252 个位置。所有天体横坐标随方向单调变化，地球不叠出第二颗，轨道轮廓在按钮内连续变宽或变窄。松手和取消都从已拖到的位置开始。
- iOS 18.6 的 iPhone SE 模拟器验证左右两种起手、连续循环、反向回退和短拖回弹。月切年的录屏关键帧显示，松手前太阳分别在静止落点的左侧和右侧约 10 点，松手后顺着对应方向到位。[专项测试](../../DerivedData/Verification/T-044/Native/Compact.xcresult) · [录屏](../../DerivedData/Verification/T-044/Native/continuous-swipes.mp4) · [关键帧](../../DerivedData/Verification/T-044/Native/handoff-frames.png)
- 通用 iPhone 无签名 Release 构建及 README 五段 GIF 的链接和体积检查通过。历史回顾 GIF 来自本轮模拟器录屏。[Release 日志](../../DerivedData/Verification/T-044/Native/release.log) · [历史回顾示例](../readme/history.gif)
- iOS 18.6 的 iPhone 16 Pro 模拟器回归共 37 项，34 项通过，3 项需要真机相机或特定系统环境的用例按预期跳过。[完整回归结果](../../DerivedData/Verification/T-044/Native/Regression.xcresult)

## Figma 定稿同步

本轮验收构建为 iOS 模拟器本地 1.0（1），源码 `de3b941`。在既有定稿原位修订历史回顾手势说明，旧手势预览入口改为原生验收关键帧。已从固定页面回读验收标记、查看左右滑逐帧证据，并核对点按原型的日 → 月 → 年 → 日连线。[定稿入口](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=381-791) · [原生证据](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=470-2540) · [本轮命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=470-2540&version-id=2430078637299501302)
