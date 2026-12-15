# T-032 灵动岛切换饱腹感响应

2026-12-03 用户报告点击展开的灵动岛右侧猫咪后，偶尔很久才会切换。

## 排查和改动

- 用 iPhone 15 Pro Max（iOS 27.2.1）上的隔离应用对比。各依次点击 7 次左右相邻猫咪，同时记录测试发送点击、App Intent 执行和系统无障碍树出现新状态的时间。旧版的一次右切在 App Intent 提交后约 1.81 秒才读到新档，旧版 7 次 App Intent 仅用 2.1–5.5 ms。测试发出动作到读到新档的时间含 XCTest 和无障碍查询开销。[旧版报告](../../DerivedData/Verification/T-032/baseline-retry.xcresult) · [旧版计时](../../DerivedData/Verification/T-032/baseline-summary.txt)
- 让猫咪轨道通过 WidgetKit 的 `invalidatableContent` 提供等待更新反馈。轨道每次横移一个位置，动画时长设为 0.16 秒，开启减弱动态效果时直接换档。状态循环、点击区与保存回执沿用原交互。[系统交互文档](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) · [灵动岛代码](../../FullTakeActivity/MealActivityWidget.swift)
- 新版同一流程 7 次从测试发送点击到读到新按钮为约 0.60–0.69 秒，App Intent 返回到读到新按钮为约 0.23–0.29 秒。旧版分别为约 0.56–2.12 秒和 0.25–1.81 秒。新版这一轮没有重现长尾，典型点击到新按钮的中位数仍接近。此计时测到系统可查询状态，未逐帧测量实际显示或点击反馈。实测双向回绕、中间猫保存、收起和日记回写均通过。[新版报告](../../DerivedData/Verification/T-032/faster.xcresult) · [新版计时](../../DerivedData/Verification/T-032/faster-summary.txt) · [展开状态](../../DerivedData/Verification/T-032/island-top.png)

## 原位更新

- iOS 18.6 模拟器 22 项通过，2 项真机用例跳过。[模拟器回归](../../DerivedData/Verification/T-032/simulator.xcresult)
- 已验证通用 iPhone 签名 Release 1.0（构建 12）并原位替换 iPhone 15 Pro Max 上的构建 11。升级前后的 10 条记录和 24 个已有文件的路径、文件大小、修改时间一致，核对新版已启动、进程仍在运行。已清理耗时测试使用的隔离应用。[签名构建](../../DerivedData/Verification/T-032/release.log) · [安装](../../DerivedData/Verification/T-032/Installed/install.log) · [记录核对](../../DerivedData/Verification/T-032/Installed/verification.txt)

## 构建 12 后的预先切换研究

- 用户试用构建 12 后仍能感到右切停顿。现有 `Button(intent:)` 在状态提交后等待 WidgetKit 重绘。改用 `Toggle(isOn:intent:)` 的两种预先归档画面，可以先显示一次明确的视觉变化。隔离原型把右边的开关打开态绘为下一档的完整猫咪轨道，左边仍用普通按钮作对照。[Apple 交互文档](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) · [Apple 对预先绘制的说明](https://developer.apple.com/videos/play/wwdc2023/10028/)
- iPhone 15 Pro Max 加入 4 秒诊断延迟。右切在实际提交前约 3.70 秒已截到新轨道，猫咪区域与提交后像素完全一致。左侧普通按钮在提交前仍是旧布局，只出现等待反馈。这证明首次右切的画面可以提前出现。截屏包含 XCTest 开销，不能用来推断触碰到首帧的精确时间。[真机对照](../../DerivedData/Verification/T-032/Optimistic/optimistic-proof.jpg) · [图像和时间核对](../../DerivedData/Verification/T-032/Optimistic/visual-proof.txt) · [真机报告](../../DerivedData/Verification/T-032/Optimistic/optimistic.xcresult)
- 在 iOS 26.3 模拟器，预先显示「刚刚好」后，在状态提交前点中间猫，记录仍写为「还饿」。原因是中间保存按钮携带上一次系统归档的档位。正式实现需要保护提交前的保存，并核对快速连点、左右回绕、系统提交失败和辅助功能。[旧档误存复现](../../DerivedData/Verification/T-032/Optimistic/early-save-simulator.xcresult) · [保存命令取到的档位](../../DerivedData/Verification/T-032/Optimistic/early-save-action.tsv)
- 同一模拟器另测保存保护。切换开始时先占用该活动的更新权，保存仅接受已确认的中心档。确认前点击仍收到旧档命令，但没有写入。系统确认后再次点击，只写入「刚刚好」。这是已触发切换时的保护验证，正式落地还需复核调度次序、两侧快速交替点击和真机保存反馈。[保存保护回归](../../DerivedData/Verification/T-032/Optimistic/protected-save.xcresult) · [两次保存命令](../../DerivedData/Verification/T-032/Optimistic/protected-save-actions.tsv)
- 建议保留三只猫和中间保存，优先采用一次点击预先显示一档的路径。如果产品优先支持快速连点，可以固定三档位置，改为直接点目标档位，避免每步都依赖轨道重新预览。本轮只做隔离验证，正式应用仍是构建 12。模拟器试验包已清理，iPhone 在验证后断开，真机试验包待重新联机清理。

## 先切画面候选的验收

- 按用户要求保留三只猫、左右切换和中间保存。候选把左右改为预绘轨道的系统开关。同一界面版本只接受一次切换，后续动作等已有切换完成后返回。保存命令必须匹配系统已确认的档位和界面版本，前一版控件延迟到达也不会写入旧档。候选和回归用例保存在本地补丁。[候选补丁](../../DerivedData/Verification/T-032/Production/optimistic-candidate.patch)
- 在 iPhone 15 Pro Max（iOS 27.2.1）和 iPhone 17 Pro 模拟器（iOS 26.3.1）用 3 秒诊断延迟覆盖同侧双击、左右和右左快速交替、确认前抢先点中间和确认后保存。同一界面版本只切一档，抢先保存未写入，最终日记只有一条「刚刚好」。iOS 18.6 回归 22 项通过、3 项跳过。[真机用例](../../DerivedData/Verification/T-032/Production/device-joined.xcresult) · [模拟器用例](../../DerivedData/Verification/T-032/Production/sim-joined.xcresult) · [iOS 18.6 回归](../../DerivedData/Verification/T-032/Production/regression.xcresult)
- 真机和模拟器截图都显示，同侧双击会在提交前撤回到上一档，两个方向交替时系统会同时呈现两侧开关的预览。测试了合成预览图层与提交前覆盖点击区。前者可减少叠影，但双击仍会回退且两侧预览可能与最终档位不符；后者干扰首次点击。快点时画面尚未达到验收条件。[真机截图](../../DerivedData/Verification/T-032/Production/device-joined-shots/manifest.json) · [分支与合成试验](../../DerivedData/Verification/T-032/Production/sim-conditional.xcresult) · [覆盖点击区试验](../../DerivedData/Verification/T-032/Production/sim-shield.xcresult)
- 候选未装入正式应用，主工作分支只保留试验记录。iPhone 的构建 12 保持在位，在 iPhone 和模拟器清理了隔离试验包与自动化 runner。[安装清单核对](../../DerivedData/Verification/T-032/Production/apps-after-research.json)

## 单次点击验收与构建 13 真机更新

- 用户确认日常很少快速连点，以单次点按能立刻看到换档反应为验收重点。保留三只猫、点击两侧预先换档与点中间保存。两个方向共用预绘轨道，预览层合成后交给系统展示。系统确认前的保存不会写入旧档，同一界面版本只提交一次切换。确认前快速反复点击时，系统预览仍可能短暂跳回或跳到另一档。
- 用 iPhone 15 Pro Max 的隔离应用对系统状态提交加入 3 秒诊断延迟。左右分别单点，确认前后的猫咪区域像素完全一致，且确认前的无障碍树仍是旧档。确认前抢先点中间、同侧双击及两侧交替均未写入旧档，最终确认后只保存了目标档位。正式包的切换路径没有诊断延迟。[真机用例](../../DerivedData/Verification/T-032/Build13/iphone.xcresult) · [画面对照结果](../../DerivedData/Verification/T-032/Build13/single-press-proof.txt)
- iOS 18.6 模拟器 22 项通过，3 项需要真机或新系统的用例按预期跳过。[模拟器回归](../../DerivedData/Verification/T-032/Build13/regression.xcresult)
- 签名 Release 1.0（构建 13）已原位安装到 iPhone 15 Pro Max 并启动。升级前 11 条餐记录、26 个原有文件的路径、大小与修改时间一致。隔离测试包与 runner 已清理。[签名构建](../../DerivedData/Verification/T-032/Build13/signed.log) · [安装核对](../../DerivedData/Verification/T-032/Build13/install-verification.txt)

## 恢复横移与构建 14

- 用户在构建 13 看到猫咪原地换图。带动画的预绘整组猫咪能在提交前横移，但正常时序的录屏仍可见两套猫咪叠影。改用预绘开关状态显示被点一侧的短亮线，系统确认后由唯一一条猫咪轨道沿对应方向横移一格，时长 0.24 秒。开启减弱动态效果时直接切换，保存保护沿用界面版本校验。[普通时序的双轨叠影](../../DerivedData/Verification/T-032/Slide/timing-left-scan.jpg) · [单轨动画帧](../../DerivedData/Verification/T-032/Slide/single-track-motion.jpg)
- 在 iOS 26.3 模拟器以正常确认速度录屏，逐帧检查左右点击反馈、猫咪间的连续位置和最终档位。iPhone 15 Pro Max 的隔离版用 3 秒诊断延迟确认左右反馈都先出现，旧保存控件在确认前不会写入旧档，最终确认后保存一次。[普通时序测试](../../DerivedData/Verification/T-032/Slide/single-track.xcresult) · [真机反馈画面](../../DerivedData/Verification/T-032/Slide/phone-feedback.jpg) · [真机测试](../../DerivedData/Verification/T-032/Slide/iphone-final.xcresult)
- iOS 18.6 的 14 项单元测试与通用 iPhone 签名 Release 构建通过。构建 14 已在 iPhone 15 Pro Max 原位更新并启动，11 条餐记录、26 个原有文件的路径、大小和修改时间一致。真机和模拟器的隔离包已清理。[单元测试](../../DerivedData/Verification/T-032/Slide/unit.xcresult) · [签名构建](../../DerivedData/Verification/T-032/Slide/signed14.log) · [安装核对](../../DerivedData/Verification/T-032/Slide/install-verification.txt)

## 去掉短横线与构建 15

- 移除两侧触碰时绘制短横线的开关样式，改用透明的 App Intent 按钮。左右点击换档仍使用同一条猫咪轨道，收到新档位后横移一格。沿用中间保存和界面版本校验。[灵动岛代码](../../FullTakeActivity/MealActivityWidget.swift)
- 在 iOS 26.3 模拟器用正常确认速度，录屏逐帧核对两侧点击后的横移。iPhone 15 Pro Max 隔离版用 3 秒诊断延迟截取左右确认前的画面，两侧均无短横线。单点、同侧双击、左右交替及确认前点中间的测试通过，最后只保存一次已确认的「刚刚好」。未测量真机触碰到横移首帧的时间。iOS 18.6 的 14 项单元测试通过。[模拟器横移帧](../../DerivedData/Verification/T-032/NoPressLine/normal-final-motion.jpg) · [真机画面对比](../../DerivedData/Verification/T-032/NoPressLine/phone-final-comparison.jpg) · [真机测试](../../DerivedData/Verification/T-032/NoPressLine/iphone-final.xcresult) · [单元测试](../../DerivedData/Verification/T-032/NoPressLine/unit-final.xcresult)
- 签名 Release 1.0（构建 15）在 iPhone 15 Pro Max 原位安装并启动。升级前 12 条餐记录、28 个原有文件的路径、大小和修改时间一致。隔离真机和模拟器测试包已清理。[签名构建](../../DerivedData/Verification/T-032/NoPressLine/signed15.log) · [安装核对](../../DerivedData/Verification/T-032/NoPressLine/install-verification.txt)

## 修复展开时两角文字裁切

- 构建 17 的真机截图中，「饭」字左侧和时间末位的边缘有可见裁切。将标题和时间从系统顶部两侧区域移到下方全宽区域，置于餐照和猫咪上方并分别靠左、靠右对齐。锁屏和收起态沿用原布局。[构建 17 截图](../../DerivedData/Verification/T-033/island-final-1.png) · [Apple 展开区域说明](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)
- iPhone 15 Pro Max 真机与 iOS 26.3.1 模拟器均复测了展开、左右换档及保存回写。真机截图和模拟器最大辅助字号截图中，标题和时间均完整显示。模拟器同时通过 14 项单元测试，测试后恢复原字号。[真机截图](../../DerivedData/Verification/T-032/Header/phone-final-1.png) · [真机结果](../../DerivedData/Verification/T-032/Header/iphone.xcresult) · [最大字号截图](../../DerivedData/Verification/T-032/Header/sim-large-1.png) · [模拟器结果](../../DerivedData/Verification/T-032/Header/sim-large.xcresult)
- 签名 Release 1.0（构建 18）已原位更新 iPhone 15 Pro Max 上的构建 17 并启动。更新前后的 10 条餐记录和 24 个文件的路径、大小与修改时间一致。[签名构建](../../DerivedData/Verification/T-032/Header/signed18.log) · [安装核对](../../DerivedData/Verification/T-032/Header/install-verification.txt)

### 留出标题与餐照的距离

- 展开且待补记时，去掉标题行上方的 3 pt 留边，将标题与餐照及猫咪所在行的间距从 6 pt 增至 10 pt。两张同宽真机截图中，标题下沿到餐照上沿的可见留白从 5 px 增至 13 px。真机换档和保存复测通过，iOS 26.3.1 模拟器最大辅助字号下标题及时间完整显示，15 项测试通过。[真机调整后](../../DerivedData/Verification/T-032/HeaderSpacing/phone-final-1.png) · [间距测量](../../DerivedData/Verification/T-032/HeaderSpacing/gap.txt) · [真机结果](../../DerivedData/Verification/T-032/HeaderSpacing/iphone.xcresult) · [大字号截图](../../DerivedData/Verification/T-032/HeaderSpacing/sim-large-1.png) · [模拟器结果](../../DerivedData/Verification/T-032/HeaderSpacing/sim-large.xcresult)
- 签名 Release 1.0（构建 19）已在 iPhone 15 Pro Max 原位更新并启动。安装前后的 11 条餐记录和 26 个文件的路径、大小及修改时间一致。[签名构建](../../DerivedData/Verification/T-032/HeaderSpacing/signed19.log) · [安装核对](../../DerivedData/Verification/T-032/HeaderSpacing/install-verification.txt)

### 再上移标题行

- 保留全宽区域的标题行，将「饭后补记」与时间额外上移 8 pt。两张同宽的真机截图中，餐照上沿位置一致，标题与餐照的可见间隙由 13 px 增至 29 px。真机左右换档与保存回写通过。iOS 26.3.1 模拟器最大辅助字号复测通过，共 15 项测试。[真机截图](../../DerivedData/Verification/T-032/HeaderRaised/phone-final-1.png) · [间距测量](../../DerivedData/Verification/T-032/HeaderRaised/gap.txt) · [真机结果](../../DerivedData/Verification/T-032/HeaderRaised/iphone-final.xcresult) · [大字号截图](../../DerivedData/Verification/T-032/HeaderRaised/sim-large-1.png) · [模拟器结果](../../DerivedData/Verification/T-032/HeaderRaised/sim-large.xcresult)
- 第一次真机自动化选中了同时呈现的原有待补记活动，触发一次换档，未保存餐记录。重试给隔离测试活动加专用标记后完成换档和保存复测，标记仅存在于测试工程。
- 签名 Release 1.0（构建 20）已在 iPhone 15 Pro Max 原位更新并启动。安装前后的 11 条餐记录和 26 个文件的路径、大小及修改时间一致，隔离验证包已清理。[签名构建](../../DerivedData/Verification/T-032/HeaderRaised/signed20.log) · [安装核对](../../DerivedData/Verification/T-032/HeaderRaised/install-verification.txt)

## Save confirmation

On 2026-12-15 the user reported a brief upward jump when saving from the expanded Dynamic Island and Notification Center. Both layouts removed the header before the system dismissed the activity. The island also added 3 pt of top padding. In Notification Center the photo briefly overlapped the fading title and the entire cat row dimmed while the intent ran.

- The [widget](../../FullTakeActivity/MealActivityWidget.swift) retains the title and time at their existing positions until dismissal. The notification layout now uses the same cat feedback as the island, without dimming the row during an intent. This also applies to side taps. Selection animation, save checks, the checkmark and the 850 ms dismissal delay are unchanged.
- On the iPhone 17 Pro simulator with iOS 26.3.1, the [old widget](../../DerivedData/Verification/T-032/Confirmation/baseline.xcresult) failed both header checks. Sampling only the photo position before and after the action missed the transient overlap. The [UI tests](../../FullTakeUITests/FullTakeUITests.swift) wait for the saved state, check that the title is still present and compare photo center positions within 1 pt. They also verify dismissal and exactly one matching meal in the isolated journal.
- [Frame comparison](../../DerivedData/Verification/T-032/Confirmation/confirmation.png) and [pixel measurements](../../DerivedData/Verification/T-032/Confirmation/motion.txt) from simulator recordings cover the tap through the checkmark, before system dismissal. The upper edge of the fixture photo moved from y=258 to 182 px in the island and from y=1664 to 1596 px and back in Notification Center. It stayed at 258 px across 53 frames and 1664 px across 51 frames respectively after the fix. The selected cat stayed in place without blinking.
- Xcode 26.3, Debug, base `677befb` plus the T-032 changes. The [iOS 26.3.1 run](../../DerivedData/Verification/T-032/Confirmation/fixed.xcresult) passed both UI flows and the carousel compatibility test, including two-way selection and rejection of a premature save. Both flows passed again at the [largest accessibility text size](../../DerivedData/Verification/T-032/Confirmation/accessibility.xcresult) with the title and time intact. Restored the original text size. The [iPhone SE (3rd generation) run](../../DerivedData/Verification/T-032/Confirmation/compact-final.xcresult) passed Notification Center and the carousel test on iOS 18.6. The [unsigned generic iPhone Release build](../../DerivedData/Verification/T-032/Confirmation/release.log) passed.
- [Full Debug regression](../../DerivedData/Verification/T-032/Confirmation/regression.xcresult) on iPhone 16 Pro Simulator, iOS 18.6, passed 39 tests with no failures. The two physical camera tests and the newer simulator island test skipped. The README workflow and demonstrations are unchanged. All three README files passed link and size checks.
- With user permission, ran a signed Debug copy on iPhone 15 Pro Max, iOS 27.2.1, with separate bundle identifiers, test-only accessibility labels and a fixture meal. Enabled the simulator-only Notification Center test in that copy. [Notification Center](../../DerivedData/Verification/T-032/Confirmation/iphone.xcresult) passed. This report includes an initial island failure because XCTest treated the compact test marker as non-hittable. Pressing the center of the identified marker opened the correct activity on [retry](../../DerivedData/Verification/T-032/Confirmation/iphone-island.xcresult). Both flows displayed the checkmark, dismissed and updated one meal. The [device captures](../../DerivedData/Verification/T-032/Confirmation/iphone-confirmation.png) show unchanged photo centers at 88.87 pt on the island and 378.67 pt in Notification Center. Frame-by-frame measurements were simulator-only. [Removed both test bundles](../../DerivedData/Verification/T-032/Confirmation/cleanup.log) and confirmed 1.1 (45) remained installed. No release build or design reference was replaced.

## Build 46 design alignment

On 2026-12-15 the user authorized updating the existing design reference, attaching simulator evidence and saving a named version. Local acceptance used source `6522e13` with Xcode 26.3 overrides `MARKETING_VERSION=1.1 CURRENT_PROJECT_VERSION=46`. Checked the [app and extension versions](../../DerivedData/Verification/T-032/Build46/version.txt) in Debug for Simulator and [unsigned Release for iPhone](../../DerivedData/Verification/T-032/Build46/release.log). The project defaults are unchanged. The installed and released version remains [1.1 (45)](T-053-app-store-1.1.md#正式构建). The physical checks above used the isolated test copy.

- Compared the app and extension with [the previous reference](T-051-english-legend-spacing.md#验收) at `cd98e68`. Changes since build 44 were the localized 1.1 release notes from build 45 and this widget fix. Updated the [release notes](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=440-1939) in place using the Simplified Chinese strings. Both home states lead through Settings to the log and return to the originating home.
- The [iPhone 17 Pro run](../../DerivedData/Verification/T-032/Build46/focused.xcresult) on iOS 26.3.1 passed four Debug tests covering the carousel, island, Notification Center and settings. Attached only the cropped [island](../../DerivedData/Verification/T-032/Build46/island.png) and [Notification Center](../../DerivedData/Verification/T-032/Build46/notice.png) simulator comparisons to the [evidence frame](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=507-2354). The [sampled regions](../../DerivedData/Verification/T-032/Build46/checks.txt) of the title, time, photo and center cat matched pixel for pixel in both pairs. The images are separate from the [editable states](../../DerivedData/Verification/T-032/Build46/verification.png).
- Reopened the [fixed entry](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=381-791) and checked the [build label](../../DerivedData/Verification/T-032/Build46/figma-509-2263.png), both image hashes and the [interaction graph](../../DerivedData/Verification/T-032/Build46/figma-alignment.json). All 66 transition checks passed. For all three selections on both surfaces the title, time, photo and selected cat keep the same bounds. The prototype uses a 220 ms checkmark transition followed by a 630 ms hold. The system controls actual dismissal. Notification Center is represented by the card, then a Home Screen icon to demonstrate journal synchronization. Verification used Figma interaction data and rendered frames, with the actual gestures and timing checked in the app.
- [Build 46 full regression](../../DerivedData/Verification/T-032/Build46/full.xcresult) on iPhone 16 Pro Simulator, Debug, iOS 18.6, passed 39 tests with no failures. Two camera tests required hardware and the island test required a newer simulator. That island test passed in the focused run. The [named Figma version](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=381-791&version-id=2433199638663355882) was saved after verification. Start the [island](https://www.figma.com/proto/z371eGnHTKk5a1lNtXUtXs/FullTake?page-id=381-791&node-id=382-1719) or [Notification Center](https://www.figma.com/proto/z371eGnHTKk5a1lNtXUtXs/FullTake?page-id=381-791&node-id=507-2242) flow from the same page.
