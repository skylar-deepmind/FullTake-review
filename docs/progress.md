# 任务进度

See the [task workflow](task-workflow.md) and [documentation index](README.md).

## Next Steps

- **Current stage** — [T-059](progress/2026-12-20-T-059-xcode-27-2.md#first-update-investigation) reproduced early collapse on iPhone and isolated a [refresh timing condition](prototypes/2026-12-20-EXP-003-first-island-update.md) on the simulator. Xcode 27.2 remains the default with 26.3 available for rollback. [T-022](progress/2026-12-20-T-022-meal-photo-styles.md#internal-testflight-12) delivered 1.2 (50) from `codex/t-022-paper-bowl` to the existing one-tester internal TestFlight group. App Store Connect shows it is testing. It retains trial 49's home sizes, overhead camera handling and Live Activity fix. [T-032](tasks/T-032-live-activity-response.md#build-46-design-alignment) remains the [accepted design](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=381-791) for 1.1 (46). [1.1 (45)](tasks/T-053-app-store-1.1.md#正式分发与商店搜索) remains the released build.
- **Confirmed next action** — The first-update investigation is complete. The save animation remains unchanged. No product fix or distribution change was requested. Await daily-use feedback on build 50.
- **Recommendations** — Validate compact presentation timing on the separate phone trial before adopting a workaround. Include immediate expansion, rapid taps and direct save. Preserve the save animation. Verify gesture coordinates on Duo separately. For photo acceptance, compare a full shared hot-pot table, a single pot, centered noodles and ordinary plates. Then review the accepted build and align Figma. At the next authorized submission, retain FullTake and the [approved subtitles](app-store/Listing.md#下次送审的副标题) from T-053. If US discoverability is still a priority, retest on a US storefront device. The December 11 web recheck was inconclusive.
- **Blockers and decisions needed** — Early collapse affected the [27.2 simulator](prototypes/2026-12-20-EXP-002-island-collapse.md) and the 27.2.1 phone. The earlier vertical jump was not reproduced. Duo also failed the photo swipe and expansion checks. The general runtime reports a signature verification error despite booting. Simulator Vision initialization failed and a level camera start relies on system orientation. Real-photo acceptance, design alignment and integration remain pending.
- **Resume here** — See [T-059 reports and logs](progress/2026-12-20-T-059-xcode-27-2.md#first-update-investigation), [T-022 archive and upgrade evidence](progress/2026-12-20-T-022-meal-photo-styles.md#internal-testflight-12), [photo acceptance](acceptance.md#记录补记与本机数据) and the [workflow](task-workflow.md).
- **Verification** — An identical update without a tap closed the expanded island twice on the simulator. Both taps without updates kept it open. Each initial iPhone UI run passed one of three cases. Both follow-up flows completed, one after reopening. Photo position held across four saves. All 132 diary filesystem entries matched by path, size and modification date. Both iPhone 16 Pro runs on iOS 27.2 had 47 passes, one failure and two physical camera skips. Xcode 27.2 reproduced the [earlier results on iOS 18.6 and 26.3.1](progress/2026-12-20-T-059-xcode-27-2.md#dated-work-and-verification). The signed archive, local export and a fresh Release build using the new default passed. The simulator upgrade from 45 to 50 retained all seven fixture meals and photos byte for byte. Production signing identities match. For the same sources, [trial 49](progress/2026-12-20-T-022-meal-photo-styles.md#trial-49) passed 47 tests with three skips on iOS 18.6, four on iOS 26.3.1 and three on a compact screen. On-device diary continuity after TestFlight installation remains unverified.

## Task index

| Task | Record | Plan |
| --- | --- | --- |
| T-022 | [Meal photo styles](progress/2026-12-20-T-022-meal-photo-styles.md) | Standalone |
| T-058 | [Upgrade the project workflow](progress/2026-12-20-T-058-project-workflow.md) | Standalone |
| T-059 | [Validate FullTake and switch to Xcode 27.2](progress/2026-12-20-T-059-xcode-27-2.md) | Standalone |

The following entries preserve the original history. For work resumed under workflow 1.4, use the linked log above for current status and evidence. See [task identities](task-identities.md) before allocating work.

## T-001 建立项目基线

- 范围为本地 Git、项目指引、产品意图、决策记录和任务进度。首轮决策为 `Q-001` 和 `Q-002`。
- 验证方法为检查 Git 根目录、文档链接、忽略规则和暂存差异。
- 2026-11-28 已验证 Git 根目录、5 个文档链接和 `.DS_Store` 忽略规则。`git diff --cached --check` 通过，暂存范围为 `.gitignore`、`AGENTS.md` 和上述三份项目文档。
- 应用验证待平台和实现确定后补充。

## T-002 确认记录时机和 iOS 范围

- 2026-11-28 记录用户对 `Q-001 A` 和 `Q-002 A` 的确认。首版完整范围仍待确认。
- 提出第 2 轮 `Q-003`、`Q-005` 和 `Q-006`，待确认后继续澄清 `Q-004`。
- 验证方法为检查文档链接、决策编号、用户确认记录与暂存差异。应用验证命令待实现时确定。
- 验证结果为 5 个文档链接有效，6 个决策编号及状态符合本轮记录，`git diff --check` 和 `git diff --cached --check` 通过。

## T-003 确认小猫状态、历史顺序和本机保存

- 2026-11-28 记录用户对 `Q-003 A`、`Q-005 A`（最新一餐在底部）和 `Q-006 A` 的确认。
- `Q-004` 进入第 3 轮。分享方式和完整首版范围待确认。
- 验证方法为检查文档链接、决策状态、历史排序和同步范围。应用验证待实现时进行。
- 验证结果为 5 个文档链接有效，6 项决策状态、历史顺序和同步范围一致，`git diff --check` 和 `git diff --cached --check` 通过。

## T-004 确认饭后分享图，提出餐别选择

- 2026-11-28 记录 `Q-004` 的用户自定义方案，饭后分享图由餐照、对应小猫、日期和无文字餐别图标组成。
- 提出 `Q-007` 确认餐别来源。完整首版范围、待补记时的分享、系统分享方式及日期来源等待确认。
- 验证方法为检查文档链接、决策状态、用户确认的图片内容及待确认范围。应用验证待实现时进行。
- 验证结果为 5 个文档链接有效，7 项决策状态、分享图要素及待确认范围一致，`git diff --check` 和 `git diff --cached --check` 通过。

## T-005 确认餐别确定方式并汇总首版范围

- 2026-11-28 记录用户确认 `Q-007 A`，按拍摄时段预选餐别，饭后补记时可改选。
- 汇总完整首版范围及三项分享提案，等待用户确认。确认后将生成 `docs/project-prompt.md`。
- 验证方法为检查文档链接、决策状态、餐别校正和完整范围状态。应用验证待实现时进行。
- 验证结果为 6 个文档链接有效，7 项决策及范围引用一致，餐别校正已记录，完整范围仍待确认。`git diff --check` 和 `git diff --cached --check` 通过。

## T-006 确认首版范围并交付实施提示词

- 2026-11-28 用户确认完整首版范围，涵盖 `Q-001` 至 `Q-007` 和三项分享细节。
- [项目提示词](project-prompt.md)记录目标、输入、需求、交付物、验收方法和实施完成条件。
- 验证方法为检查文档入口、7 项决策引用、分享细节和暂存差异。应用构建、测试命令及真机验收待实施阶段执行。
- 验证结果为 13 个文档链接有效，7 项实施要求和 5 个验收场景均可追溯至已确认范围，三项分享细节均已落入提示词。`git diff --check` 和 `git diff --cached --check` 通过。

## T-007 建立私有 GitHub 仓库

- 2026-11-28 根据用户要求创建同名私有仓库，并将本地 `origin` 指向该仓库。[GitHub FullTake](https://github.com/skylar-deepmind/FullTake)
- `gh repo view` 核验仓库为 `skylar-deepmind/FullTake`、可见性为 `PRIVATE`，核验时仓库为空。`git remote get-url origin` 及 `git remote get-url --push origin` 均指向该仓库。
- 建仓时首次推送待用户授权，「今天收工」规则也尚未启用。

## T-008 启用「今天收工」推送规则

- 2026-11-28 用户明确要求为 FullTake 启用，规则已写入[项目指引](../AGENTS.md)。
- 批准的映射为当前任务分支推送至 `origin` 上的同名分支，仓库为 `skylar-deepmind/FullTake`。默认分支及会建立默认分支的首次推送需要单独授权。
- 验证结果为仓库仍为私有空仓库，`origin` 的拉取和推送地址一致，规则范围和 14 个本地文档链接正确。`git diff --check` 和 `git diff --cached --check` 通过。首次推送待单独授权。

## T-009 将收工流程改为按需读取

- 根据用户要求，[项目指引](../AGENTS.md)仅保留「今天收工」触发入口，具体操作移至[收工推送流程](end-of-day-push.md)。
- 验证方法为检查入口和文档链接，并逐字比较移动前后的操作正文。
- 验证结果为触发入口和 17 个本地文档链接有效，移动后的操作正文与原文一致。`git diff --check` 和 `git diff --cached --check` 通过。

## T-020 约定任务索引和详情拆分方式

- 状态 **已完成**
- [T-058](#t-058-upgrade-the-project-workflow) supersedes the original filename and reminder conventions for new work. See [detail files](writing.md#detail-files) and [current checks](tasks/T-020-task-record-check.md#检查方式).
- 已完成。按[任务工作方式](task-workflow.md#任务记录)维护一个任务总索引，复杂任务按需建立以任务编号开头的详情文件，并在任务记录中链接独立证据。
- 验证通过。任务入口链接和命名规则一致，现有任务编号均保留且无重复，文档差异通过 `git diff --check`。此次改动仅涉及文档，未运行应用验证。
- 2026-12-01 补上 FullTake 的 Codex 任务记录检查。隔离仓库中验证漏记会触发续做，并在原任务编号下补记。[检查方式与验证](tasks/T-020-task-record-check.md)
- 已信任并启用 FullTake 的两条项目钩子，在新会话实测通过。`init-project` 已加入项目级 Hook 模板，临时起始仓库通过完整初始化及补记检查。[启用与初始化验证](tasks/T-020-task-record-check.md#验证)
- 2026-12-01 加入任务收尾条件、未收尾提醒和主分支合并前的范围检查。隔离仓库七项检查通过，FullTake 新开的 Codex 会话收到未收尾项和剩余步骤。[收尾规则与验证](tasks/T-020-task-record-check.md#收尾状态与提醒)
- 约定每次任务回复的最后一行用中括号简报。已核对项目指引中的格式、示例、提交号和待收尾说明，文档差异检查通过。[回复格式](task-workflow.md#回复格式)
- 2026-12-01 将收尾状态、未收尾提醒、提交和合并范围检查、末行简报提取到共享 `init-project` 模板。默认起始仓库、自定义任务文档和 Skill 发现均验证通过。[模板验证](tasks/T-020-task-record-check.md#验证)
- 2026-12-01 FullTake 与 `init-project` 模板统一采用按需阅读的 `AGENTS.md` 入口。详细任务规则移至[任务工作方式](task-workflow.md)。FullTake 入口从 34 行缩至 13 行，迁移后的链接和隔离仓库验证通过。

## T-010 实现 FullTake 首版 iPhone 用餐记录

- 2026-11-28 在 `f7d6ba3` 交付 SwiftUI 工程。相机生成的 JPEG 和拍摄时间、时区在本机保存。拍完即在按时间正序排列的历史中出现，支持补记、修改饱腹状态和删除。
- 饱腹感用三张原创小猫插画和对应标签呈现。餐别预选分界为 05:00、11:00、16:00，补记时可改选。待补记分享原 JPEG，补记后分享餐照、当前小猫、拍摄日期和最终餐别图标组成的 JPEG。
- Xcode 26.3 的通用 iPhone Release 构建通过，产物为 arm64，最低部署版本为 iOS 17.0。命令和签名方法见[构建与运行](run.md)。构建日志为本地 `DerivedData/Verification/DeviceRelease.log`。
- iPhone 16 Pro 模拟器（iOS 18.6）和 iPhone 17 Pro 模拟器（iOS 26.3）各通过 6 项测试，包含 3 项单元测试和 3 项界面测试。测试报告为本地 `DerivedData/Verification/FullTake-iOS18.6.xcresult` 和 `DerivedData/Verification/FullTake-iOS26.3.xcresult`。
- 测试使用独立的样本记录，核对正序历史、待补记状态、餐别预选及校正、编辑、删除和跨启动保留。两种记录都成功打开系统面板，面板识别 JPEG 并显示「存储到文件」。原图字节逐一比对，合成图通过像素比对核对餐照、小猫和最终餐别图标，并用文字识别核对拍摄日期。合成图测试使用与验证日不同的拍摄日期，并覆盖 UTC 和拍摄时区属于不同日期的情况。
- 本地 `DerivedData/Verification/Previews/` 存有界面截图及历史页三版对照，工程采用单列卡片。相机入口在模拟器中通过不可用提示和关闭返回验证。配对的 iPhone 15 Pro Max 在本轮不可连接，真机权限、实拍后重开，以及通过系统分享保存图片待按[真机验收步骤](run.md#用-iphone-验收)验证。

## T-011 补齐构建、运行和验收文档

- 新增[构建与运行](run.md)，在项目指引和实施提示词中加入入口，记录 Xcode 调试、命令行测试、无签名 Release 构建和真机验收步骤。
- 核对 7 份 Markdown 文件的本地链接、共享 scheme、工程配置和暂存差异，均通过。

## T-012 按 Figma 注释更新饱腹感和应用图标

- 已完成。饱腹感显示为「还饿」「刚刚好」「很撑」，存储值沿用原有三档。略收「刚刚好」橘猫的腹线，共用插画覆盖补记、回顾和分享图。应用图标采用浅杏底的笑脸橘猫头像。[Figma 注释](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=13-1138)
- 2026-11-28，iPhone 16 Pro（iOS 18.6）和 iPhone 17 Pro（iOS 26.3.1）各通过 6 项测试。核对了三档数量及文案、保存和重开、系统分享，以及两台模拟器上饱腹感选项的实际显示。通用 iPhone 无签名 Release 构建通过，构建产物包含新版应用图标。未进行真机验证。
- 本地 `DerivedData/Verification/T-012/` 保存两份 `.xcresult` 测试结果和 `DeviceRelease.log`。`Previews/` 包含补记页截图和三版图标对照，实际采用最左版。

## T-013 精简 Figma 日记和分享设计稿

- 已完成。按「日记遮罩」批注移除当前稿里的日历入口和按日期回看稿，保留连续的逐餐日记。已删除「五种饱腹感」上的旧批注，工作稿显示「还饿」「刚刚好」「很撑」三档。现有 App 已用单一历史列表承载记录，未修改应用代码。[日记与补记](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=5-279)
- 工作稿保留日记、拍照、单餐详情和详情右上分享。按天拼图、灵动岛、五档横滑、分享备选及相关组件移入[归档页](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=144-2705)，保留原始图层。
- 2026-11-28 核对 Figma 工作页和归档页的图层、工作页截图、旧批注删除状态，以及详情右上分享打开面板和关闭返回的原型连线。此次为 Figma 和任务记录变更，未运行应用测试。
- 应用户要求，将原逐餐回顾、按天拼图及六个单餐详情恢复至[当前方案 · 回顾](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=153-213)。核对两个原型起点、12 个餐照入口、6 个返回动作及原画面。独立日历回看仍在归档页。
- 已在 Figma 将柿釉方盘首页接入回顾。右上「回顾」进入原版逐餐视图，逐餐和拼图页的「日记」返回首页，拼图保留独立原型入口。首页使用实装的睡猫和方盘素材。已核对图片、各入口的导航目标和三页截图。对照图在本地 `DerivedData/Verification/T-013-Review/Home-and-Review.png`。[首页回顾原型](https://www.figma.com/proto/z371eGnHTKk5a1lNtXUtXs?page-id=153%3A213&node-id=157-1091&starting-point-node-id=157%3A1091)
- 按三条新批注更新工作稿。首页右上采用手绘叠放卡片作为入口，逐餐和拼图移除「回顾」标题与「日记」按钮，日期组上移。双指捏合和展开仍作为手势标注，拼图可从其原型起点查看。已核对 8 个回顾画面、12 条餐照连线与首页入口，截图在本地 `DerivedData/Verification/T-013-Review/Annotations/`。
- 已删除三条处理完的批注。将当前首页、逐餐和拼图并排放置，旧空日记、页眉备选及两块重复回顾展示板移入[旧稿 · 首页与回顾](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=167-1171)。核对三个原型入口、12 条餐照连线、6 个详情返回动作和两条手势标注。整理后截图在本地 `DerivedData/Verification/T-013-Review/Simplified/`。
- 按用户截图将首页回顾入口替换为黑色正面叠卡，可编辑矢量由圆角方框与上方两层卡片边缘组成。已核对点击区域和逐餐目标，截图差异仅在入口内。本地截图为 `DerivedData/Verification/T-013-Review/Home-Stack-Glyph.png`。

## T-014 比较空日记页眉的三个方案

- 早期 Figma 对照包含奶牛猫图标、蓝灰猫侧脸配「日记」和深绿眯眼猫印章，三版共用空日记构图和盘中的橘猫。[Figma 三版对照](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs?node-id=149-144)
- 2026-11-28 核对三版完整画面和图层，清除已处理的「日记遮罩」旧批注。对照截图在本地 `DerivedData/Verification/T-014/empty-diary-options.png`。此次为设计对照，未运行应用测试。
- 2026-11-28 用户选定后续对照的 A 版。首次打开页左上为静态趴睡橘猫，白瓷盘周围循环飘落枯叶，底部为原版黑色「记一餐」按钮。已单独导出 `A-原版趴睡-首页.gif`，逐帧核对与对照稿中的 A 版一致，循环时长为 6.72 秒。交付为设计预览。
- 用户随后要求落叶静止，并去掉界面的泛黄和模糊感。保留趴睡橘猫、蓝边白瓷盘和黑色按钮，交付单叶留白、斜角双叶、盘沿落叶三版。已目视核对对照稿及三张 1170 × 2280 PNG 的底色和主要控件。落叶构图待选，交付为设计预览。
- 用户进一步要求灰黑色落叶和橙色深纹餐盘。交付橘棕细边、焦橘宽边和赭陶刻纹三版。已核对中性白底、深棕猫纹和三张 1170 × 2280 PNG，盘面待选。
- 用户选定焦橘宽边首页作为新底版，并重新开放餐盘造型、釉色和图案。交付豆形尾纹、柿釉圆角方盘、灰釉八角、花口枝纹、墨陶长盘五版。已目视核对五张 1170 × 2280 PNG，并逐像素确认差异集中于餐盘区域。新盘待选。
- 用户选定柿釉圆角方盘，移除盘外左上和右下的两片落叶，保留细线。已导出 `柿釉方盘-首页定稿.png`，核对 1170 × 2280 PNG 的像素差异仅在两片落叶所在区域。首页设计已定稿。
- 2026-11-28 已将定稿实装到 iPhone 空日记首页。iOS 18.6 和 26.3.1 模拟器各通过 6 项测试，通用 iPhone Release 构建通过。另在 iPhone SE 核对浅色和深色布局。[实现与验证](tasks/T-014-empty-diary.md)

## T-015 设计日式手绘橘猫应用图标

- 2026-11-28 用内置 ImageGen 交付三款候选，分别为奶油底水粉猫、深绿底版画猫和淡黄底蜡笔猫。[三款对照](design/T-015-app-icon/comparison.png) · [生成提示词](design/T-015-app-icon/prompts.md)
- 三张原图均为 1254 × 1254 的不透明 RGB PNG。已目视核对圆角预览、60 px 和 40 px 缩略图。A 的笑弧与 B 的歪头轮廓在小尺寸下清楚，C 的舔嘴细节在 40 px 下较弱。本次交付为设计候选，未运行应用测试。
- 2026-11-28 用户选定 A 版「刚刚好」作为当前正式应用图标。按原构图缩放为 1024 × 1024 的不透明 sRGB PNG，替换工程的 `AppIcon` 资源。
- 通用 iPhone 无签名 Release 构建通过，已检查产物的主图标声明、1024 px 图标资源和生成的 120 px 图标。iOS 18.6 模拟器通过全部 6 项测试，已在模拟器主屏幕目视核对新版图标。构建日志、测试报告和主屏幕截图存于本地 `DerivedData/Verification/T-015/`。未进行真机验证。

## T-016 设计灵动岛与应用内饭后补记

- 首稿交付三版可交互的 iPhone 15 Pro Max 比例原型，并同步 Figma 设计。已验证从拍照保存到长按展开、选择、确认收起和日记同步，也验证应用内保存、改餐别及关闭后保留待补记。[原型、设计与验证](tasks/T-016-after-meal.md)

- 已按本轮 Figma 注释改为既有逐餐首页、灵动岛左餐照右滑猫，以及应用内独立补记页。三档点猫即保存，已核对循环、保存、收起与状态同步连线。已清理相关旧注释，旧画板已归档。[新版设计与验证](tasks/T-016-after-meal.md#按新增注释修订设计)
- 第二轮移除灵动岛状态小字和滑动指示，收紧三只猫的间距，改用对勾随灵动岛缩小消失的保存反馈；首页统一使用趴睡橘猫，并补齐首次打开的空白状态。已核对原型连线、画板截图和注释清理。[第二轮设计与验证](tasks/T-016-after-meal.md#按第二轮注释精简显示与收起动画)
- 已把 Figma 当前首页和 SwiftUI 时间线统一为最新一餐在底部，并实装空白首页、应用内横滑补记与灵动岛 ActivityKit 回执。iPhone 15 Pro Max（iOS 27.2.1）签名安装并实测拍两餐、两条补记路径、对勾和自动收起；iOS 18.6 模拟器 6 项通过，通用 iPhone Release 构建通过。[实装与真机证据](tasks/T-016-after-meal.md#时间线正序和-iphone-实装)
- 第三轮按两条新注释放大时间线上的三档橘猫，统一灵动岛三只猫的间距和落脚线，并校准保存回执。已清理上一轮五条注释，核对三档原型连线。[第三轮设计与验证](tasks/T-016-after-meal.md#第三轮注释调整猫咪比例)
- 两套 Figma 补记原型改为裁切轨道内同向横滑，循环衔接时保留画面位置。已核对 12 条方向与回绕连线。[原型动效验证](tasks/T-016-after-meal.md#补记原型的连续横滑)
- 两个原生补记入口已实装连续横滑。iPhone 15 Pro Max 8 项测试通过，覆盖实拍、两处双向回绕、保存、收起及首页回写。iOS 18.6 模拟器和通用 iPhone Release 构建通过。[实装与真机验证](tasks/T-016-after-meal.md#连续横滑原生实装与真机验证)
- 已移除饭后补记的右上角入口和详情页的饱腹感、餐别编辑。新餐按拍摄时段判定餐别。iPhone 15 Pro Max 的 4 项界面测试和 4 项单元测试分别通过，模拟器和通用 iPhone Release 构建通过。[删减与验证](tasks/T-016-after-meal.md#移除饱腹感和餐别编辑)
- 在本地可点击原型的手机旁增加四根滑杆和三组预设，浏览器已验证实时调节和两条补记路径。[调节原型与验证](tasks/T-016-after-meal.md#灵动岛猫咪位置调节原型)
- 将选定的猫咪位置、112% 大小与 78 pt 间距同步到 Figma 和 iPhone 灵动岛，真机验证展开、双向回绕、保存对勾、自动收起和日记回写。[布局与真机验证](tasks/T-016-after-meal.md#同步选定的灵动岛猫咪布局)
- 灵动岛餐照改为 2:1 横向裁切，按可用宽度与猫咪对齐。已同步 Figma 和浏览器原型，iPhone 15 Pro Max 验证尺寸、对齐、切换和收起通过。[餐照与猫咪对齐](tasks/T-016-after-meal.md#灵动岛餐照与猫咪对齐)

## T-021 首页时间线避让与平滑衔接

- 已实装。曲线和圆点按待补记与三档状态朝餐照侧偏移，文字和橘猫在另一侧按可用宽度排列。相邻记录和跨日日期段平滑衔接。
- iOS 18.6 模拟器 7 项通过，1 项真机用例跳过。通用 iPhone Release 构建通过，已目视核对普通字号、紧凑屏幕及最大辅助字号。[实现与验证](tasks/T-021-home-timeline.md)
- 已把记录间和跨日处的直线改成连续缓弯，连接处保持同一切线和曲率。[曲线修订与验证](tasks/T-021-home-timeline.md#连续曲线修订)
- 已按曲线和圆点统一左右布局的留白。几何回归覆盖 1,728 种单条布局，另核对了 2,048 组三条连续记录组合及四种状态的左右布局截图。[间距修订与组合验证](tasks/T-021-home-timeline.md#间距修订与组合验证)

## T-022 餐照抠图、装盘与本地存储

- 状态 **已完成**，试用构建 37 已原位安装。
- 新餐照在本机抠图并配圆盘、深碗、木托板或杯垫。拍后可查看并保存完整照片。系统分享移除了存入相册入口。
- 两批 333 张真实餐照中，加入补救将自动装盘从 40 张提高至 82 张，66 张经目视核对通过。27 张高分辨率照片连同蒙版共减少 51.4% 空间，1440 px 的 SSIM 中位数为 0.990。
- 两个模拟器、iPhone 15 Pro Max 和通用 iPhone Release 构建通过。[结果与实装截图](tasks/T-022-meal-photo-processing.md)
- 优化配菜完整度与边缘截断检查。冻结参数后的 144 张新餐照同图复测，通过 30 → 40（20.8% → 27.8%），误抠 20 → 7，原图文件逐字节一致。两台模拟器各通过 11 项，通用 iPhone Release 构建通过，本轮真机不可连接。[配菜与边缘复测](tasks/T-022-meal-photo-processing.md#配菜遗漏与边缘复测)
- 交付拍摄提示与拍后确认的可点击原型。已验证装盘和带框原图都先预览，重拍返回相机，确认后才写入日记。可切换三种布局。[流程与验证](tasks/T-022-meal-photo-processing.md#拍摄提示与拍后确认原型)
- 三种预览布局均改用红色圆形重拍按钮和绿色圆形确认按钮，浏览器复测两个操作通过。
- 选定底部确认布局，交付三种与主页配色一致的底板和加粗图标。浏览器复测三版重拍、两种预览、确认保存与窄屏显示。[流程与验证](tasks/T-022-meal-photo-processing.md#拍摄提示与拍后确认原型)
- 已实装第 1 版「日记灰通栏」。拍后先展示装盘或带框原图，确认才保存并启动待补记。iOS 26.3.1 全套 12 项通过，iOS 18.6 紧凑屏幕深色流程、iPhone 15 Pro Max 真机和通用 iPhone Release 构建通过。[实装及验证](tasks/T-022-meal-photo-processing.md#日记灰通栏实装)
- 已修复取景比拍后原图更近的问题。iPhone 15 Pro Max 实拍构图对照、重拍与保存通过，iOS 18.6 模拟器及通用 iPhone Release 构建通过。[取景与确认验证](tasks/T-022-meal-photo-processing.md#拍摄取景与确认画面对齐)
- 2026-12-02 修复食物悬出餐盘的问题。圆盘和木托板按盘面角度投影并在内沿留白，深碗和杯垫按实际摆放位置对齐。两台模拟器各通过 15 项测试，通用 iPhone Release 构建通过。[装盘前后对照与验证](tasks/T-022-meal-photo-processing.md#装盘角度与盘沿对齐)
- 2026-12-02 改用轻俯视圆盘并按食物轮廓放大，保留松饼等食物的高度。36 张圆盘样本均在内沿内。模拟器测试和通用 iPhone Release 构建通过。[前后对照与验证](tasks/T-022-meal-photo-processing.md#放大圆盘食物并保留立体感)
- 2026-12-02 iPhone 15 Pro Max 连线后，已原位更新并核验装盘新版 1.0（Build 2）。[真机安装记录](tasks/T-022-meal-photo-processing.md#装盘新版真机安装)
- 2026-12-04 完成拍后原图兜底的三版交互设计，建议在拍后确认页切换「装盘／原图」，首页按原比例展示矩形餐照。已复核保存、已保存样式回切和 320 px 布局。[兜底设计](tasks/T-022-meal-photo-processing.md#拍后原图兜底方案)
- 2026-12-04 交付选定的「拍后切换」完整原型。已走通拍照、重拍、保存原图、首页与详情切换，以及补记前后的分享预览。[流程与验证](tasks/T-022-meal-photo-processing.md#拍后切换完整原型)
- 2026-12-04 拍后原型将重拍与保存改为纯图标，交付缩略图、角标、横滑和并排点选四种切换方式，已复测窄屏与保存原图。[切换方式](tasks/T-022-meal-photo-processing.md#精简预览和切换方式)
- 2026-12-05 实装第三版「横滑翻页」和已保存餐照的持久选择。真机和模拟器验证重拍、保存原图及旧餐切回装盘。FullTake Trial 构建 33 已原位更新，三条原有试用记录保留。[实装验证](tasks/T-022-meal-photo-processing.md#实装横滑翻页) · [TestFlight 迁移](run.md#从-testflight-换到-app-store-正式版)
- 2026-12-05 拍后抠图未通过时仍提供两页，原图可直接保存，装盘页说明状态。用用户提供的多碗餐照在真机复测，试用构建 34 已原位更新并启动。[装盘不可用的复测](tasks/T-022-meal-photo-processing.md#装盘不可用时保留翻页)
- 2026-12-05 样式在拍后保存时确定，移除已保存餐照的详情页和长按菜单。历史日视图通过桌布「⋯」操作。模拟器和 iPhone 15 Pro Max 验证相关流程，试用构建 35 已原位启动，原有三条餐记录的文件清单一致。[验证与安装](tasks/T-022-meal-photo-processing.md#保存后收起详情入口)
- 2026-12-05 装盘成功时默认显示装盘，并提供原图切换。不能装盘时直接显示原图，隐藏切换。模拟器和 iPhone 15 Pro Max 验证两条流程，试用构建 36 已原位启动。[预览与验证](tasks/T-022-meal-photo-processing.md#仅在装盘成功时提供切换)
- 2026-12-05 首页和历史日视图的原图按保存时的方向和比例完整显示，去掉历史桌布「⋯」，复用右滑分享、左滑删除。iPhone 15 Pro Max 及模拟器验证，试用构建 37 已原位启动，四条原有记录均保留。[原图与手势验证](tasks/T-022-meal-photo-processing.md#原图矩形和桌布手势)

## T-023 从相册导入餐照

- 状态 **已完成**
- 2026-12-01 已在快门左侧加入相册入口，选图后可预览、重选或确认保存。归档优先使用照片内的拍摄时间。
- iOS 18.6 和 26.3.1 模拟器测试、紧凑屏相册导入流程和通用 iPhone Release 构建通过。[实现与验证](tasks/T-023-photo-library-import.md)
- iPhone 15 Pro Max（iOS 27.2.1）通过打开和取消相册、重选、按拍摄时间归档、补记和重启检查。[真机验收](tasks/T-023-photo-library-import.md#真机验收)

## T-024 用餐日记首页三版设计

- 状态 **已完成**
- 2026-12-02 交付单列日记、照片日记和每日相簿三版可点击设计。A、B 按比例显示完整餐照，C 在相簿中使用裁切缩略图。三版沿用由旧到新的记录顺序。[三版对照](design/T-024-diary-home/comparison.png) · [可点击原型](design/T-024-diary-home/index.html)
- 浏览器核对 1272、390、320 px 宽度的布局，以及原图与装盘切换、补记和横竖照片试放。[设计与验证](tasks/T-024-diary-home.md)
- 2026-12-02 基于 A 版完成柔雾横带、侧向铺色和错落晕染。去掉框线和行内文字，以照片虚化铺色，放大猫咪，并用深浅自适应的图案表示餐别。已核对深浅外观、窄屏和原图入口。[A 版改稿与验证](tasks/T-024-diary-home.md#a-版的虚化背景改稿)
- 2026-12-02 按用户选中的柔雾横带继续改稿。照片四边渐隐并与虚化层衔接，三版首页各留一只猫。已核对横竖原图、窄屏深色外观和详情。[边缘与猫咪密度改稿](tasks/T-024-diary-home.md#柔雾横带的照片边缘与猫咪密度)
- 2026-12-02 交付每天一只、点脚印看猫和页尾留猫三版。沿用无框餐照与餐别底纹，核对深浅底色和小猫到对应餐次的交互。[三版设计与验证](tasks/T-024-diary-home.md#小猫的位置与出现时机)
- 2026-12-02 独立重做共用一只猫、单餐展开、餐照翻面三版。已核对横竖照片比例、浅色和深色底纹、窄屏，以及展开、翻面和查看原照。[重做设计与验证](tasks/T-024-diary-home.md#从空白重做无框日记)
- 2026-12-02 交付同状态共桌、一餐一块布和整日长桌三版。核对深浅外观下三种餐别织纹、窄屏，以及补记相同状态后把第三餐拼到同一块布。[桌布设计与验证](tasks/T-024-diary-home.md#餐别织纹与桌布)
- 2026-12-02 用户选定同状态共桌。预览收为单版，页眉采用简笔猫头，待补记采用猫爪，日期只显示「今天」「昨天」并移除日期横线。[定稿与验证](tasks/T-024-diary-home.md#同状态共桌定稿)
- 2026-12-02 页眉换为蜡笔橘猫头像，待补记换为沿爪形收边的放大布贴。核对深浅外观、窄屏和补记拼桌。[手绘与布贴修订](tasks/T-024-diary-home.md#蜡笔猫头与爪形布贴)
- 2026-12-02 在现有 Figma 文件建立完整审阅页。用同状态共桌、蜡笔橘猫和爪形布贴统一记录、补记、回顾、分享与灵动岛。已核对主要原型路径，并确认该页在 Codex 右侧打开。[完整设计稿与验证](tasks/T-024-diary-home.md#figma-完整审阅稿)
- 2026-12-02 按四条批注移除详情式分享和删除，改为首页桌布左右滑，恢复灵动岛三猫循环与左右紧凑区。已核对 Figma 连线、开盖变红、首页弹窗和保存收起。[批注修订与验证](tasks/T-024-diary-home.md#桌布左右滑与灵动岛批注)
- 2026-12-02 按批注把灵动岛收起态排成左餐照、中间饱腹感、右猫咪，并固定垃圾桶盖的铰接点。已核对两张效果图、三档收起目标和七处铰接位置。[收起态与桶盖修订](tasks/T-024-diary-home.md#灵动岛收起态和垃圾桶盖)
- 2026-12-02 将待补记文字垂直居中，移除四个自定义紧凑态下叠放的系统胶囊。已补记分享图铺满桌布，日期移到右上角，系统分享同步使用同一成图。已核对两处预览和系统分享入口。[待补记与分享图修订](tasks/T-024-diary-home.md#待补记胶囊与满版分享图)
- 2026-12-02 对齐垃圾桶把手、桶盖与桶身中轴。已核对七处实例和开合两态的放大图。[桶盖中轴校正](tasks/T-024-diary-home.md#桶盖中轴校正)
- 2026-12-02 交付当前定稿的 Figma 可点击原型。补齐左右滑的中间状态和鼠标点击热区，在浏览器走通拍照、相册、补记、分享、删除与灵动岛。[原型入口及验证](tasks/T-024-diary-home.md#定稿可点击原型)

## T-025 两天首页与历史回顾三版

- 状态 **已完成**
- 2026-12-02 交付按周相簿、月份索引和逐日桌布三版交互预览。三版从今天和昨天起步，继续上翻进入历史，支持查看单餐及回到今天。[三版设计与验证](tasks/T-025-history-review.md)
- 2026-12-02 选定逐日桌布，补齐日、周、月的双指缩放及逐级饱腹标注。已在浏览器验证双向缩放、日期下钻和 320 px 深色布局。[缩放原型与验证](tasks/T-025-history-review.md#逐日桌布的日周月缩放)
- 2026-12-02 按反馈交付桌布手账、胶片相册及生活年鉴三种历史回顾风格。日视图恢复猫咪，周视图用照片和文字标签，年视图组合微缩餐照与餐数统计。已核对四级缩放及逐级进入单餐。[三种风格与验证](tasks/T-025-history-review.md#照片与小猫的三种回顾风格)
- 2026-12-02 修订桌布手账，周记录从月份进入，日行右侧改用三档竖向分段条。月、年去掉可见餐数，图例集中在历史回顾标题下。已核对月份往返、跨月边界和缩放路径。[桌布手账修订](tasks/T-025-history-review.md#桌布手账的月内周记录)
- 2026-12-02 桌布手账默认显示今天和昨天，连续上翻限于含今天的最近七个自然日。边界可按月查看更早记录，已核对封顶及进入更早日期后的返回。[七天浏览边界](tasks/T-025-history-review.md#七天浏览边界)
- 2026-12-02 移除桌布手账的七天边界入口，日视图翻到头停住。交付右上角无文字的日历图标、缩略图密度、缩放刻度三种切换方式。[无文字切换](tasks/T-025-history-review.md#无文字视图切换)
- 2026-12-02 将切换控件和捏合限定在历史回顾，日视图的月份集中显示一次。重做版式缩略图、逐级缩放、展开预览三种控件。[版式预览切换](tasks/T-025-history-review.md#版式预览切换)
- 2026-12-02 沿日记本、日历、书架的顺序重做三个滑条方案。用重复的书页、书签和书脊表现时间层级，并核对点击、拖动、键盘和窄屏。[日记本到书架的滑条](tasks/T-025-history-review.md#日记本到书架的滑条)
- 2026-12-02 根据用户提出的地球、月亮和太阳，交付并排点选、展开轨道和旋转拨盘三种历史视图控件。已核对点选、展开、旋转和窄屏。[天体轨道切换](tasks/T-025-history-review.md#天体轨道切换)
- 2026-12-02 沿用天体模型，把横滑区移到模型下方，并加强地球、月亮和太阳的视觉差异。已核对手指抬起前切换焦点、窄屏和返回首页。[横滑切换天体焦点](tasks/T-025-history-review.md#横滑切换天体焦点)
- 2026-12-02 去掉天体模型底框和下方控件，模型和记录区空白均支持横滑。已用鼠标和窄屏单指触摸验证左右起手、同向循环和反向回退。[模型与内容区双向横滑](tasks/T-025-history-review.md#模型与内容区双向横滑)
- 2026-12-02 以太阳档为基准右移地球档和月亮档，统一三档图形的右侧留白。已核对窄屏三档构图及横滑切换。[天体模型右侧对齐](tasks/T-025-history-review.md#天体模型右侧对齐)
- 2026-12-02 将确认后的历史回顾画板与可运行手势预览并入完整 Figma 定稿，并在项目中指定为唯一设计参照。已核对三档构图、主流程入口及预览手势。[并入应用设计定稿](tasks/T-025-history-review.md#并入应用设计定稿)

## T-026 相机点按对焦与曝光补偿

- 状态 **已完成**
- 2026-12-02 在取景页加入点按对焦和测光。上下拖动小太阳可实时调整曝光，快门等最新补偿生效后拍摄。重新点按时保留补偿，重拍时恢复默认值。曝光控件支持 VoiceOver 调节。
- iPhone 15 Pro Max（iOS 27.2.1）通过对焦点切换、曝光双向拖动、边缘控件、实拍和重拍测试。比对同一场景的调亮和调暗画面，确认实时取景和实拍照片均有亮度变化。[真机测试报告](../DerivedData/Verification/T-026/device-final.xcresult)
- iOS 18.6 模拟器通过 15 项测试，跳过 2 项真机用例。通用 iPhone 无签名 Release 构建通过。[模拟器测试报告](../DerivedData/Verification/T-026/simulator.xcresult) · [Release 日志](../DerivedData/Verification/T-026/release-final.log)

## T-027 落地应用设计定稿并安装到 iPhone

- 状态 **已完成**
- 2026-12-02 将共桌日记、桌布滑动、分享卡、天体历史回顾及拍照补记界面接入原生应用。签名 Release 1.0（构建 2）已原位安装到 iPhone 15 Pro Max 并启动，7 条原有记录均保留。[真机安装与验证](tasks/T-027-final-design-install.md)
- 最终 iOS 18.6 模拟器回归通过 17 项，跳过 2 项真机用例。真机验证相机曝光与实拍、历史及首次灵动岛补记回写。第二次灵动岛返回应用的入口在自动化中超时。[验证记录](tasks/T-027-final-design-install.md#真机安装与验收)

## T-028 细化日记手势与饱腹感编辑

- 状态 **已完成**，签名构建 6 已在 iPhone 15 Pro Max 上原位安装并启动。
- 天体切换跟随横滑，桌布操作区随拖动加深，桶盖逐渐抬起。首页优先显示今天，越过历史边界有短暂阻尼。长按猫咪或爪贴可补记或改一餐的饱腹感，首页餐照关闭详情跳转。[交互与验证](tasks/T-028-journal-gestures.md)
- iOS 18.6 回归通过 18 项，另有 2 项真机用例按预期跳过。iOS 26.3.1 三项针对性测试、iPhone 两项真机复测通过。Release 构建 3 已在 iPhone 15 Pro Max 上原位安装并启动，升级前的 6 条记录均保留。[安装与测试记录](tasks/T-028-journal-gestures.md#验证)
- 将触感挪到昨天最后一餐与「今天」标题之间，往返经过时各触发一次，增强阻尼和反馈力度。拍摄今天第一餐后固定对齐今天。模拟器回归通过 19 项，另跳过 2 项真机用例。iPhone 15 Pro Max 实拍复测通过，构建 4 已原位安装并启动。[修正与验证](tasks/T-028-journal-gestures.md#日期交界与拍照返回首页修正)
- 离开「今天」时即切换到「历史回顾」。加强交界阻力并限制短划惯性，替换三档饱腹感的旧橘猫图。模拟器通过 19 项，另跳过 2 项真机用例，iPhone 真机通过 2 项针对性测试。[调整与验证](tasks/T-028-journal-gestures.md#加强日期交界并同步饱腹感定稿)
- 首页长按猫咪或爪贴在原位展开，按住左右滑动，换档有触感，松手保存。模拟器通过 20 项、跳过 2 项真机用例，iPhone 通过 2 项针对性测试。[手势与验证](tasks/T-028-journal-gestures.md#首页原位滑动修改饱腹感)

## T-029 垃圾桶图案与删除手势三版预览

- 状态 **已完成**，签名构建 8 已在 iPhone 15 Pro Max 上原位安装并启动。
- 2026-12-03 预览包含翻盖桶、侧边按钮和投递盒。分别演示左滑开盖后松手删除、左滑露出后点按删除，以及把餐照拖入投口。三版均可撤销预览中的删除。
- 在浏览器核对三版的滑动、确认和撤销，以及 320 px 深色外观和投递盒的单指触摸。[浅色对照](../DerivedData/Verification/T-029/inspection.png) · [深色对照](../DerivedData/Verification/T-029/inspection-dark.png)
- 2026-12-03 用户选定「翻盖桶」继续细化。从松手位置接续餐垫离场，底色逐渐退淡，桶盖合拢后由下一餐平滑补位，预览外框保持稳定。浏览器复核分段动效、重播与撤销，以及 320 px 深色外观和减少动态效果下的触摸删除。[收尾关键帧](../DerivedData/Verification/T-029/Refined/sequence.png)
- 2026-12-03 在原生首页实装「翻盖桶」。删除后提供 6 秒撤销，恢复时连同照片、抠图文件和元数据一起回到原位。真机通过继续左滑删除、点桶删除、撤销、重启和分享用例。签名 Release 1.0（构建 7）已装到 iPhone 15 Pro Max 并启动，升级前后的 9 条本机记录标识一致。[真机测试](../DerivedData/Verification/T-029/Native/iphone.xcresult) · [动画关键帧](../DerivedData/Verification/T-029/Native/animation-frames.jpg) · [安装](../DerivedData/Verification/T-029/Native/install.log)
- iOS 18.6 模拟器通过 20 项回归，2 项真机用例按预期跳过。[模拟器回归](../DerivedData/Verification/T-029/Native/regression.xcresult)
- 2026-12-03 依照翻盖桶预览校正桶身轮廓、桶盖把手与右侧转轴。滑动区只显示桶图，删除后提供「撤销」按钮。单日视图统一桌布比例和边距，单指横滑切换限制在天体模型触区。iPhone 通过日视图尺寸与空白横滑、天体切换、删除与撤销两项流程测试。构建 8 已原位安装并启动，更新前后 9 条本机记录标识一致。[真机画面](../DerivedData/Verification/T-029/Fidelity/device-fidelity.png) · [真机测试](../DerivedData/Verification/T-029/Fidelity/iphone.xcresult) · [安装](../DerivedData/Verification/T-029/Fidelity/install.log)
- 构建 8 对应的 iOS 18.6 模拟器回归通过 20 项，2 项真机用例按预期跳过。[模拟器回归](../DerivedData/Verification/T-029/Fidelity/regression.xcresult)

## T-030 历史回顾下拉阻力与提示三版预览

- 状态 **已完成**，签名构建 10 已在 iPhone 15 Pro Max 原位安装并启动。
- 2026-12-03 沿用用户确认的宽幅桌布，预览缝线绷紧、露出旧桌布、星轨点亮三种提示。短拉随手指展示提示，松手回到今天。越过门槛后松手进入昨天，切换历史回顾标题。三版按各自的阻力曲线和门槛运行。
- 浏览器验证三版演示、返回今天及 320 px 深色外观下的单指短拉与长拉，也覆盖减少动态效果。[三版门槛对照](../DerivedData/Verification/T-030/threshold-comparison.png) · [窄屏历史](../DerivedData/Verification/T-030/dark-settled.png)
- 2026-12-03 实装「缝线绷紧」。在今天的起始位置向下拉时，小箭头与缝线随拖动展开。手指移动 145 点时触发触感，短拉或退回门槛前松手回弹，过门槛松手后直接对齐最近可看的历史日。真机两项测试覆盖短拉、长拉、昨天对齐、历史切换及实拍返回。签名构建 9 已在 iPhone 15 Pro Max 原位安装并启动，升级前后 9 条原记录标识一致。[原生动效关键帧](../DerivedData/Verification/T-030/Native/stitch-installed-frames.jpg) · [真机测试](../DerivedData/Verification/T-030/Native/iphone-installed.xcresult) · [安装](../DerivedData/Verification/T-030/Native/install.log)
- iOS 18.6 模拟器通过 20 项回归，2 项真机用例按预期跳过。[模拟器回归](../DerivedData/Verification/T-030/Native/regression-installed.xcresult)
- 2026-12-03 修正手动推回今天时旧桌布从屏幕上沿重新闪入。等手指离开且滚动停止后再移除已离场的历史区域，在重新定位期间保持今天内容的屏幕位置。真机复测慢推、快滑、重新进入昨天及拍照返回。签名构建 10 已原位安装并启动，9 条原有记录标识一致。[原版回跳关键帧](../DerivedData/Verification/T-030/Return/baseline-scan.jpg) · [真机测试](../DerivedData/Verification/T-030/Return/iphone.xcresult) · [安装](../DerivedData/Verification/T-030/Return/install.log)
- 修复后逐帧核对快滑时旧桌布离开上沿后未再闪回。iOS 18.6 模拟器通过 20 项回归，2 项真机用例按预期跳过。[修复后关键帧](../DerivedData/Verification/T-030/Return/fixed-scan.jpg) · [模拟器回归](../DerivedData/Verification/T-030/Return/regression.xcresult)

## T-031 发版前核查拍照等待与餐照占用

- 状态 **已完成**，拍摄流程优化已在 iPhone 15 Pro Max 原位更新至签名构建 16。
- 核对相机启动、拍后装盘与保存流程。iPhone 15 Pro Max 内 9 条记录合计约 10.6 MB，新餐照的存储编码目标由最长边 2560 px 调至 1920 px。27 张高分辨率样本的照片文件合计减少约 44%。[排查、大小和画质复测](tasks/T-031-camera-and-storage.md)
- iOS 18.6 模拟器通过 21 项、跳过 2 项真机用例，通用 iPhone 无签名 Release 构建通过。真机核查使用已安装的构建 10，新压缩参数在模拟器和 macOS 样本上验证。[模拟器回归](../DerivedData/Verification/T-031/simulator.xcresult) · [构建日志](../DerivedData/Verification/T-031/release.log)
- 2026-12-03 改为先显示拍到的照片并允许重拍，再完成装盘和压缩。iPhone 15 Pro Max 三次实拍从快门到预览为 724–801 ms。22 项模拟器回归、两项真机流程及相册重选保存通过，通用 iPhone Release 构建通过。顺带核查了首页桌布和历史回顾的详情入口差异。[拍后等待与详情入口](tasks/T-031-camera-and-storage.md#缩短拍后等待)
- The 2026-12-05 [Q-005 revision](decisions.md#q-005-历史记录) supersedes the decision to keep photo details in build 11.
- 2026-12-03 用户确认首版保留详情页。拍照提速和新餐照压缩一并装入签名 Release 1.0（构建 11），更新前后 10 条餐记录、24 个原有文件的路径、大小和修改时间一致。[安装与核对](tasks/T-031-camera-and-storage.md#签名真机更新)
- 2026-12-03 提前准备取景和首次装盘，并行执行压缩和装盘，去掉实拍路径的两处转圈。真机预览到可确认中位数由 228 ms 降到 176 ms，快门到预览仍约 0.8 秒。144 张照片的存储和蒙版结果逐字节一致，模拟器回归、相册重选和真机拍摄通过。原位更新构建 16 保留 12 条餐记录。[阶段计时、验证和安装](tasks/T-031-camera-and-storage.md#继续优化取景和拍后响应)

## T-032 灵动岛切换饱腹感响应

- Status **Completed**
- 2026-12-15 — Aligned [Figma 1.1 (46)](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=381-791&version-id=2433199638663355882) with local source `6522e13`. Verified three selections on both surfaces, the 1.1 release notes, 66 prototype transition checks and simulator captures. Full regression passed 39 tests with 3 skips. All four iOS 26.3.1 checks passed. [Build 46 verification](tasks/T-032-live-activity-response.md#build-46-design-alignment)
- 2026-12-15 — Kept the header and meal photo in place while the confirmation checkmark appears. In iPhone 17 Pro simulator recordings the photo moved up 76 px on the island and 68 px in Notification Center before the fix, then 0 px on both after the fix. On iPhone 15 Pro Max both flows kept the photo in place, dismissed and wrote back one meal. [Device comparison](../DerivedData/Verification/T-032/Confirmation/iphone-confirmation.png) · [Save confirmation](tasks/T-032-live-activity-response.md#save-confirmation) · [Frame comparison](../DerivedData/Verification/T-032/Confirmation/confirmation.png)
- 展开标题再次上移，构建 20 已在 iPhone 15 Pro Max 原位更新并启动。
- 猫咪轨道加入系统等待反馈，缩短横移动画。真机 7 次左右切换约 0.60–0.69 秒，保存、收起及回写通过。iOS 18.6 模拟器 22 项通过、跳过 2 项真机用例。更新前后 10 条原有记录和 24 个文件一致。[真机计时、验证与安装](tasks/T-032-live-activity-response.md)
- 2026-12-03 研究构建 12 后的预先切换。隔离测试版的右切在新档提交前已显示完整的新猫咪画面。模拟器复现抢先保存会写入旧档，验证了等待新档确认后再保存的保护。正式构建 12 未更新。[方案与对照](tasks/T-032-live-activity-response.md#构建-12-后的预先切换研究)
- 2026-12-03 候选通过真机快速连点的选档与保存核对，确认前点击未写入旧档。逐张核对画面发现双击时预览回旧档、两侧快点时发生叠影。候选与测试留在本地验证目录，未替换原有构建 12。[连点验收与项目状态](tasks/T-032-live-activity-response.md#先切画面候选的验收)
- 2026-12-03 用户确认以单次点按反应验收。真机左右单点在确认前已显示下一档，保存保护通过，11 条原有餐记录保留。iOS 18.6 模拟器 22 项通过、跳过 3 项真机或新系统用例。[验收与构建 13](tasks/T-032-live-activity-response.md#单次点击验收与构建-13-真机更新)
- 2026-12-03 构建 13 的先显示下一档被反馈为原地闪现。构建 14 让所点猫咪先显示触碰反馈，随后同一轨道横移一格。模拟器录屏逐帧核对横移，真机确认两侧均有提前反馈、确认前不误存。14 项单元测试通过，原位升级保留 11 条记录。[动效证据与构建 14](tasks/T-032-live-activity-response.md#恢复横移与构建-14)
- 2026-12-03 移除切换时两侧的短横线。真机确认左右画面和确认前的保存保护，模拟器录屏核对双向横移，14 项单元测试通过。原位更新构建 15 时保留 12 条餐记录。[验证与构建 15](tasks/T-032-live-activity-response.md#去掉短横线与构建-15)
- 2026-12-03 将展开时的标题和时间移到同一条全宽标题行，真机及模拟器最大辅助字号均确认完整显示，换档和保存通过。构建 18 原位更新保留 10 条餐记录。[截图与验证](tasks/T-032-live-activity-response.md#修复展开时两角文字裁切)
- 2026-12-03 微调展开标题行。同宽真机截图中，标题与餐照的可见间隙由 5 px 增至 13 px。真机和模拟器大字号复测通过，构建 19 原位更新保留 11 条餐记录。[间距对照与安装](tasks/T-032-live-activity-response.md#留出标题与餐照的距离)
- 2026-12-03 将展开标题与时间再上移 8 pt。真机同宽截图的可见留白从 13 px 增至 29 px，餐照上沿位置一致。大字号与真机补记复测通过，构建 20 原位更新保留 11 条餐记录。[真机截图与安装](tasks/T-032-live-activity-response.md#再上移标题行)

## T-033 重绘两档饱腹感猫咪

- 状态 **已完成**，三张定稿已实装并在 iPhone 15 Pro Max 更新至签名构建 17。
- 沿用当前橘猫的彩铅笔触、奶油色口鼻和暖橘条纹。「还饿」分别用抬爪、探头和起身来表现。「吃撑了」分别用伏趴、侧躺和坐瘫来表现。逐张检查透明轮廓和缩小后的可辨性。[选稿记录与生成提示词](tasks/T-033-fullness-cats.md)
- 2026-12-03 以两张已选的 A 为对照，补画侧坐、伏卧和站立三版「刚刚好」。在两种底色及约 62 px 尺寸核对三档轮廓。[备选记录与生成提示词](tasks/T-033-fullness-cats.md#选定两端状态并补画刚刚好)
- 2026-12-03 用户截图选定「刚刚好」的并爪坐姿。核对首批原图并保存，三档选稿齐备。[最终选稿](tasks/T-033-fullness-cats.md#三档最终选稿)
- 2026-12-03 替换应用内与灵动岛的三档猫咪，解决灵动岛大图显示占位的问题。模拟器 22 项回归通过，真机核对三只猫、换档和保存。构建 17 原位更新保留 11 条餐记录。[实装与验证](tasks/T-033-fullness-cats.md#替换应用素材)

## T-034 清理推送素材并完善 README

- 状态 **已完成**，仅清理未推送历史，完成 README、四段 GIF 和合并前核对流程。
- 已归档十张高清原稿并验证 27 个本地提交，GitHub 发布分支基点保持不变。启用了本地大文件推送检查。README 四段 GIF 合计约 2.02 MiB，录屏流程和 14 项单元测试通过。[清理与验证](tasks/T-034-repo-and-readme.md) · [README](../README.md)

## T-035 App Store 首发准备

- 状态 **已完成**，用户在 iPhone 试用 TestFlight 1.0（21），反馈未发现问题。内部 TestFlight 验收已收尾。
- 已补应用内隐私入口、离线政策和 Apple 隐私清单，准备公开政策与支持页、商店资料和审核步骤。首发排除中国大陆，按免费、过审后手动发布准备。无签名 Release 归档和 22 项 iOS 18.6 模拟器回归通过。[首发准备与验证](tasks/T-035-app-store-prep.md)
- Cloudflare Pages 正式地址已公开验证，并接入 App、README 和商店资料。旧临时站点已关闭公开访问。[正式网址](tasks/T-035-app-store-prep.md#正式支持和隐私网址)
- 已在 App Store Connect 草稿保存正式支持与隐私政策网址，验证应用与灵动岛扩展的分发签名。[应用记录与分发签名](tasks/T-035-app-store-prep.md#应用记录与分发签名)

## T-036 App 与支持网站的语言切换

- 状态 **已完成**，App、灵动岛、隐私和支持页提供简体中文、繁体中文和英文。
- 23 项 iOS 18.6 模拟器回归、iOS 26.3 灵动岛专项和 Release 归档通过。站点验证浏览器语言、手动切换和旧入口。商店文案补齐三种语言，README 更新并重录历史回顾。[语言支持与验证](tasks/T-036-localization.md)
- 网站页眉改用「简 / 繁 / En」切换栏。验证在离线时也能切换两页的语言，保持当前页面且没有新增网络请求。[网站即时切换](tasks/T-036-localization.md#网站即时切换)

## T-037 提交 FullTake 1.0 给 App Store 审核

- 状态 **已完成**。2026-12-03 已正式提交 1.0（22），Apple 显示「等待审核」。通过后手动发布。
- 归档和上传通过。已核对三语文案与截图、隐私标签、4+ 年龄分级、审核联系资料和非交易商申报。首发免费，面向 iPhone，排除中国大陆。[送审记录与验证](tasks/T-037-app-store-submission.md)

## T-038 首版合并与收工推送

- 状态 **已完成**。按用户确认，将已送审的 1.0 纳入 `master`，任务分支与主分支指向相同的首版源码。
- 清理三份尚未推送的历史快照中的临时站点地址，原历史仅在本地保留。14 项单元测试、README 和四段 GIF、待上传对象检查均通过。[合并验证](tasks/T-038-first-release-merge.md)

## T-039 设置内容与布局

- 状态 **已完成**。用户选定「猫头滑入」，设置画板及可点击预览已并入唯一 Figma 设计稿，版本更新规则已落档。
- 建议首页顶部居中猫头打开设置，右上角的隐私政策移到设置一级。推荐分组清单，按「个性化」「偏好」「支持」排列，另提供小猫预览和偏好优先两版。
- 建议预置应用图标切换与三档饱腹猫导入共用一次性内购。饱腹猫支持复制提示词、从相册或文件导入、整组预览与恢复默认。语言沿用 iOS 单 App 语言设置，外观支持跟随系统、浅色和深色，触感反馈默认开启。
- 用户要求移除「我的饱腹猫」和中间分隔横线，保留顶部三档预览。交互草图给出留白分组、预览内操作和双列偏好三版。320 px 浏览器检查了三版布局、浅色和深色、触感开关与更换小猫预览。
- 在留白分组上移除「更换小猫」行和应用图标旁的「默认」。图标行保留当前图标缩略图，三档预览整块进入「小猫样式」。在 320 px 浏览器检查了右侧尖括号、右上角圆按钮、底部文字提示三版，逐版验证了打开下级页与返回。
- 将小猫预览与应用图标放进同一张卡，在缩略图右侧加向右箭头。提供同卡双入口、整卡单入口、图标行在上三版。320 px 浏览器检查了三张卡和箭头位置，逐版验证小猫与图标入口及返回。
- 用户取消设置首页顶部的小猫预览，将原「应用图标」行改为「个性化」。该行右侧显示当前图标和箭头，下一页列「小猫样式」和「应用图标」。在 320 px 浏览器核对两页布局及两个详情入口的进入和返回。
- 用户要求个性化内容全部在二级页展开。草图把图标选择、三档猫图替换、复制提示词和恢复默认放在同一页；外观与语言改为设置首页的三段式选择，触感反馈只更新滑钮。支持展示三语完整隐私政策、帮助与反馈，以及恢复购买的检查与结果。320 px 浏览器核验了偏好选项、三语切换、图标和猫图操作、两个支持正文页及恢复购买演示。内购演示使用本地样例状态。
- 图标去掉文字和白底，饱腹样式改为图标触发一次选一张三联图，或一起选三张图，预览确认后整组应用。提示词先让外部 AI 分轮询问题材、参考、画风和三档表现，再按 FullTake 的素材要求确认后生成；题材由用户选择。恢复默认使用 Toast。「外观」图标在自动、浅色、深色间循环，语言改为同一行的「简／繁／En」，三个二级页统一标题与返回按钮的对齐。320 px 浏览器核验了外观循环、三语切换、两种导入、取消、无效图片反馈、恢复默认与返回导航。
- 用户将饱腹样式收敛为一张图。原型将可复制提示词与单张透明 PNG 的导入规则统一。图片按等宽三列切分，三档使用同一缩放比例并分别居中，确认前可切换浅底和深底。320 px 浏览器核验了 1536 × 512 与 768 × 256 样本的自动裁切、预览与确认。不透明 PNG、空格、跨线、过小图片和 JPEG 均得到对应提示，错误时保留已应用的样式。
- 用户澄清个性化仍提供应用自带的预置图标。草图恢复三枚无文字、无白底的图标选择与设置行缩略图，外观按钮只显示状态图标，并提高设置标题、项目名和分组字重。320 px 浏览器核对预置选择、缩略图同步、外观三态、英文标题及单张三联图导入。
- 「复制提示词」成功后只弹「提示词已复制」，正文可在 AI 工具的输入框内粘贴后编辑。「复制」与「还原」提供短文字、双图标、紧凑工具条三种居中组合。320 px 浏览器逐版核验复制与还原提示、提示词区域未展开和返回设置。
- 延续双圆按钮，为复制提示词提供对话框、文档、星光三版，右下均嵌入小复制角标。320 px 浏览器逐版核对组合图标、复制提示词 Toast、还原与正文收起状态。
- 用户要求星光放进复制图标右下的方框。交互稿提供描边单星、实心单星和一大一小两颗星三版。核对浏览器实际渲染尺寸和框内位置，逐版验证复制 Toast。
- 用户选定双星复制图标。恢复默认的回转箭头加大到与复制图标相同尺寸，并加粗笔画。两枚按钮提供按压回弹、暖底提亮、实色反白三版即时反馈。320 px 浏览器核对三个按压样式、点击后短暂停留以及复制和还原状态提示。
- 用户选定第一版并要求更跟手。两枚按钮按下即缩小到 90%，松手或取消时立即释放，回弹为 100 ms、零延迟。320 px 浏览器核对按下比例、松手时按住状态清除、过渡时长及最终比例，并验证复制与还原提示。
- 复制与还原的按钮边缘间距从 12 调到 20 px。320 px 浏览器测得间距 20 px，整组水平居中偏移为 0 px。
- 以应用设计定稿的日记画面为参照，将顶部居中的猫头接入设置交互草图。提供猫头滑入、底部上推、猫头展开、侧向推入和轻移淡入五版，进入用时 205 至 290 ms，点击完成可返回。320 px 浏览器逐版核对进出、中途画面、画布高度一致及过渡元素清除，并复测个性化入口。[日记首页设计定稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=382-843)
- 用户选定「猫头滑入」。两张首页的猫头居中并添加设置角标，设置与个性化、导入预览和四项支持内容同步到唯一设计稿。应用内「支持 → 更新日志」按版本展示文字摘要，以 1.0 首个版本为样例。每次版本更新同步官网详版及 GIF，已写入[发布规则](task-workflow.md#版本更新日志与官网演示)。[Figma 设置定稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=440-1823)
- 目视核对 Figma 首页、设置、个性化、支持正文与更新日志的图标、字重及对齐。浏览器核对猫头进入 270 ms、反向返回 238 ms、三语更新日志、外观循环、隐私和帮助返回、恢复购买样例、预置图标缩略图同步，以及复制和恢复 Toast。透明三联 PNG 通过切分、明暗预览与整组应用，不透明 PNG 被拒绝。
- 同页以代码图层承载可点击预览，在 Figma 内实测「首页 → 设置 → 更新日志 → 设置 → 首页」。可编辑画板承载布局和状态，交互预览承载过渡与操作样例。[Figma 猫头滑入预览](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=443-2126&autoplay-code-preview=443-2126)

## T-040 原生设置与个性化

- 状态 **已完成**。首页猫头过渡、付费个性化、三语偏好与四个支持入口已接入。正式内购配置随发布准备。
- 当轮验证覆盖 17 项单元测试、本地 StoreKit 购买、iOS 18.6 设置和日记回归、iOS 26.3 文件导入明暗预览与应用，以及通用 iPhone Release 构建。[原生设置与验收](tasks/T-040-native-settings.md)
- 2026-12-04 将独立试用构建 28 装到 iPhone 15 Pro Max 并启动，预先解锁个性化。修复「完成」的辅助功能热区，真机核对猫头往返、印章和蜡笔桌面图标以及透明 PNG 的明暗预览、整组应用和重启保留。[iPhone 试用记录](tasks/T-040-native-settings.md#2026-12-04-iphone-试用)
- 2026-12-04 更新日志自动按正式版本号从新到旧展示。以乱序版本检查 `1.10` 排在 `1.9` 上方，模拟器复测更新日志与语言切换。

## T-041 分享弹窗桌布修正

- 状态 **已完成**。以四行花纹的完整周期铺桌布，修正分享图里两处过密的接缝。待补记餐的弹窗也铺对应餐别的桌布，系统分享保留完整餐照。已补记餐的弹窗和系统分享使用同一张合成图。
- iOS 18.6 模拟器验证三款纹样的两个接缝像素均匀重复、待补记 JPEG 逐字节保留、补记后合成图和系统分享。iPhone 15 Pro Max 核对早餐和晚餐待补记预览、午餐补记预览以及系统分享。在原试用包上安装构建 29 并启动，已导入的饱腹样式文件一致。重录 README 分享 GIF，通用 iPhone Release 无签名构建通过。[三餐真机截图](../DerivedData/Verification/T-041/three-meals.png) · [真机回归](../DerivedData/Verification/T-041/iPhone.xcresult) · [模拟器回归](../DerivedData/Verification/T-041/Simulator.xcresult)
- 待补记和已补记统一使用同尺寸方形预览。待补记餐照完整居中，四边各预留画布宽度的 15%，露出更多餐别桌布。iPhone 15 Pro Max 实测三餐预览和系统分享，构建 30 已原位更新并启动。模拟器复测待补记原 JPEG 逐字节一致及 HEIC 的完整餐照导出。通用 iPhone Release 无签名构建通过，README 已重录待补记分享。[新版三餐真机截图](../DerivedData/Verification/T-041/SquarePreview/three-meals.png) · [新版真机回归](../DerivedData/Verification/T-041/SquarePreview/iPhone.xcresult) · [新版模拟器回归](../DerivedData/Verification/T-041/SquarePreview/Simulator.xcresult)

## T-042 放大长按选择器并统一桌布小猫尺寸

- 状态 **已完成**。已放大长按浮层里的三只猫，校正「很撑」的横卧轮廓。保存后，单餐和共桌的猫咪在桌布右侧对齐。
- 2026-12-05，iPhone 15 Pro Max 的 FullTake Trial 构建 38 已原位更新并启动，七条餐记录的路径、大小和修改时间一致。三个已保存状态通过窄屏位置回归。模拟器相关流程和通用 iPhone Release 构建通过。[效果与验证](tasks/T-042-journal-cat-sizing.md)
- 2026-12-05 修复长按浮层收起后的小猫残影以及共桌切换时餐照闪过占位图的问题。逐帧核对松手后的合桌和分桌画面，iPhone 试用构建 40 已原位更新并启动。[逐帧与真机验证](tasks/T-042-journal-cat-sizing.md#修复松手后的小猫残影)

## T-043 同步 Figma 定稿并分发内部 TestFlight

- 状态 **已完成**。已原位同步唯一设计稿。1.1（41）已上传为内部 TestFlight 构建并分发至「the internal testing group」，群组显示「正在测试」。[设计同步和分发记录](tasks/T-043-figma-testflight.md)

## T-044 历史回顾天体与轨道切换方向

- 状态 **已完成**。原位收放已实装，iOS 18.6 模拟器验收与回归通过，Figma 定稿已同步原生关键帧并保存命名版本。
- 现有太阳横坐标从月档的 59 或日档的 99 插值到年档的 77，太阳的入场方向因此由前一档决定。沿用三档静态构图，交付太阳跟手、整组横移、弧线接力三版。
- 浏览器逐帧核对三版左右进年时的太阳位移和最终落点，并核对短拖回弹、反向循环、单指触摸、减少动态效果和 320 px 深色画面。[浏览器验证](../DerivedData/Verification/T-044/browser-verification.json) · [年档画面](../DerivedData/Verification/T-044/year-dark-settled-320.png)
- 2026-12-07 扩展「太阳跟手」与「弧线接力」为完整历史回顾试用。两版使用相同示例记录，各自保留当前视图。浏览器核对双向跟手、回弹、循环、捏合、从年档查看单餐并返回，以及从今天下拉重进历史。[手势验证](../DerivedData/Verification/T-044/Full/gestures.json) · [导航验证](../DerivedData/Verification/T-044/Full/navigation.json)
- 2026-12-07 按试用反馈将天体和所在轨道一并跟手移动。旧轨道沿手指方向离场，新轨道从另一侧朝同一方向进场。完整预览提供轨道接力、整组平推和轨道收放。浏览器在 320 px 视口逐帧核对 36 次双向切换的各天体及轨道坐标，并验证短拖回弹、单指触摸、减少动态效果和年份下钻。[逐帧记录](../DerivedData/Verification/T-044/Continuous/browser-motion.json) · [交接画面](../DerivedData/Verification/T-044/Continuous/relay-month-to-year-320.png)
- 2026-12-07 按反馈改为天体局部收放、同向交接，轨道在原处连续变形。三版覆盖六种档位组合及各自的左右手势，共核对 756 个过渡位置。[方案与验证](tasks/T-044-orbit-handoffs.md)
- 原生版本接入 20 点的主天体局部位移、地球淡接及贝塞尔轨道变形。小屏模拟器实测从左右任一起手经过日、月、年循环及回退，短拖回弹。通用 iPhone Release 构建通过，README 已重录历史回顾。[原生实装与验收](tasks/T-044-orbit-handoffs.md#原生实装与验收)
- 整套回归通过 34 项，跳过 3 项依赖真机相机或特定系统环境的用例。源码为 `de3b941`，定稿已核对日、月、年点按连线及本地验收构建标记。[Figma 命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=470-2540&version-id=2430078637299501302)

## T-045 规定定稿与当前构建同步验收

- 状态 **已完成**，已将唯一入口、构建对照和 Figma 命名版本写入项目规则。
- 核对项目入口、决策记录和验收规则的链接与口径。最近的定稿同步记录对应内部 TestFlight 1.1（41）。本轮为流程文档更新，未重新逐屏验收 1.1（41）或运行应用测试。[同步与验收规则](task-workflow.md#设计定稿与构建对齐) · [构建 41 同步记录](tasks/T-043-figma-testflight.md)

## T-046 仅允许当日餐照分享与删除

- 状态 **已完成**。原生权限已实装并验证，Figma 定稿已归档旧操作并保存命名版本。
- 今天已补记的餐可分享和删除，今天待补记的餐可删除。昨天和更早的餐保留饱腹记录功能。判断日期沿用日记的拍摄日分组，到午夜刷新入口并复核已打开的分享状态。
- iOS 18.6 模拟器验证待补记右滑无分享、左滑删除与撤销、补记后发起系统分享，以及昨天和更早餐照的双向手势。回归初次有一项因自动化在历史视口外操作而失败，修正定位后于 iPhone SE 和 iPhone 16 Pro 均复测通过。通用 iPhone Release 构建与 README 检查通过。[验收记录](tasks/T-046-meal-action-permissions.md)
- 源码为 `e2631c9`。已在定稿核对今天有效的分享与删除入口、归档后的历史入口及本地构建证据。[Figma 命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=478-2145&version-id=2430087853777913814)

## T-047 记录正式发版的更新提醒

- 状态 **已完成**。已在项目入口记录正式发版决定时的更新提醒，覆盖应用内日志、官网说明与演示、商店新内容及素材和 README 演示。
- 已核对提醒时机和现有版本规则入口。此次仅更新项目文档。[项目入口](../AGENTS.md#项目文档)

## T-048 修复回到今天后再次下拉闪回

- 状态 **已完成**。修复通过两种 iOS 版本的专项复测、iOS 18.6 完整模拟器回归和 Figma 定稿核对。
- 修正点「回到今天」后旧滚动定位覆盖下一次历史定位的情况。再次下拉时，等最近的历史日稳定对齐后再接管手动滚动。
- iOS 18.6 和 26.3.1 都复现原版第二次下拉失败。修复后各连续往返四次，覆盖从日视图和月视图返回。完整回归 36 项通过，3 项受设备条件限制跳过。通用 iPhone Release 构建通过。[复现与验收](tasks/T-048-history-reopening.md)
- 定稿已补原生验收关键帧，对应 `1.0（1）` 本地构建和源码提交 `d4df2d8`。[Figma 命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=481-2145&version-id=2430096568260388213)

## T-049 安装三项修复到 iPhone

- 状态 **已完成**。2026-12-07 用 `48c1436` 签名构建 Release 1.1（42），将 iPhone 15 Pro Max 上的 FullTake 1.1（41）原位更新并启动。主应用和灵动岛扩展的版本与签名标识已核对。[签名构建](../DerivedData/Verification/T-049/signed-build.log) · [安装](../DerivedData/Verification/T-049/install.json) · [启动](../DerivedData/Verification/T-049/launch.json)
- 构建包含 T-044 原位收放、T-046 餐照分享与删除权限、T-048 回到今天后再次下拉。核对 8 条原有餐记录均保留，23 个餐照和记录文件的路径、大小与修改时间一致。本轮真机核对安装和启动，交互沿用各任务已完成的模拟器回归。构建 42 为本地直装。[安装核验](../DerivedData/Verification/T-049/install-verification.txt)

## T-050 切回地球时恢复日记时间线

- 状态 **已完成**。已统一下拉进入与天体循环切回日档的入口。iPhone 15 Pro Max 原位安装并启动 1.1（43），8 条餐记录保留。
- 构建 42 在点按或横滑日、月、年一轮后会显示地球和日视图状态，内容区仍保留月卡片。「回到今天」后重新下拉会恢复昨天和今天的时间线。[复现与验收](tasks/T-050-history-day-timeline.md)
- iOS 26.3.1 专项 4 项通过，iOS 18.6 完整回归 37 项通过、3 项按设备条件跳过。定稿已补原生验收关键帧，对应源码 `45a9213`。[Figma 命名版本](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=484-2145&version-id=2430154507922280342)

## T-051 英文历史页图例间距试用

- 状态 **已完成**。用户选定图例额外下移 `7 pt`，已实装到英文月视图和年视图，两种 iOS 版本的相关用例共 5 项通过。iPhone 15 Pro Max 已从 1.1（43）原位更新至 1.1（44）并启动，8 条餐记录保留。Figma 定稿已保存对应的装机命名版本。[实装与核对](tasks/T-051-english-legend-spacing.md)
- 以 1.1（43）对应源码的 iOS 26.3.1 英文历史页为参照，交付在会话中可调的全屏原型。滑杆从当前 `0 pt` 到额外下移 `32 pt`，可快捷比较 `0`、`8` 和 `20 pt`。
- 默认展示月视图。通过真实样本画面核对当前布局，保留点按、横滑循环、月份和周记录点选及回到今天。浏览器验证 320 px 和 402 px 预览、滑杆联动、回到日视图及下钻。原型使用模拟器示例餐照。[英文画面](../DerivedData/Verification/T-051/reference.png) · [年视图 +20 pt](../DerivedData/Verification/T-051/browser-year-20.png)

## T-052 建立 FullTake 自主验收流程

- 状态 **已完成**。已建立功能验收表和任务触发规则，专项与完整回归沿用 Xcode 共享 scheme。
- 核对 Figma 应用设计定稿结构、产品决定和现有用例，整理 18 个场景，关联全部 41 个 XCTest 用例，并标明系统相册实际选图保存、个性化系统入口与真机相机等专项范围。项目入口已链接验收表，任务流程规定改动前选范围、改后跑专项、交付试用或合并分发前跑完整回归。用例名、文档相对链接和标题锚点核对通过。[功能验收表](acceptance.md) · [触发规则](task-workflow.md#自主验收) · [运行命令](run.md#从命令行验证)
- 以应用和测试源码 `f0140f3` 运行 Debug 验证。iPhone 16 Pro 模拟器（iOS 18.6）完整回归 38 项通过，0 项失败，跳过 2 项真机相机测试和 1 项灵动岛测试。iPhone 17 Pro 模拟器（iOS 26.3.1）专项 2 项通过，覆盖切回日视图和灵动岛确认保存。两项真机用例本轮未执行。 [完整回归](../DerivedData/Verification/T-052/Regression-iOS18.xcresult) · [专项结果](../DerivedData/Verification/T-052/Focused-iOS26.xcresult)

## T-053 FullTake 1.1 正式发版准备

- 状态 **已完成**。1.1（45）与个性化内购均已批准，用户完成手动发布，Apple 美国区目录确认 2026-12-08 06:51（北京时间）可获取 1.1。完整回归 38 项通过，iOS 26 专项 2 项通过。官网 1.1 更新页和演示已部署，16 个生产 URL 的响应内容与发布包逐字节一致。联合送审详情 · [官网生产部署](tasks/T-053-app-store-1.1.md#官网生产部署)
- 1.1 草稿已录入三语更新文案、简中预览及三语大中屏共 18 张定稿。每组依次展示用餐日记、五个月的历史和装盘餐照分享。1.1 草稿 · [宣传图定稿](../DerivedData/Verification/T-053/StorePromotions/A-Final/Overview.jpg)
- 「个性化」一次性内购美国区 US$0.99，三语资料已录入。购买由 StoreKit 确认并验证，既有本地购买和界面回归通过。内购资料
- 核对商店搜索，174 个国家或地区可供应，中国大陆是唯一未供应地区，沿用首发决定。美国、香港、台湾、新加坡和日本的 Apple 公开搜索 API 可按品牌词查到 1.1。美区 iPhone 网页商店同词无 FullTake 的结果，商品页直链可正常打开并显示 1.1。Mac App Store 未开启分发。[分发与搜索检查](tasks/T-053-app-store-1.1.md#正式分发与商店搜索)
- 已在正式 1.1 版本保存三语推广文本，重新加载后逐项核对。用户确认 App 名称保留 FullTake，三语副标题定稿随下一版送审录入。[推广文本与核对结果](tasks/T-053-app-store-1.1.md#商店推广文本) · [下版副标题](app-store/Listing.md#下次送审的副标题)

## T-054 记录决策替代关系

- 状态 **已完成**。
- 沿用 Q-004、Q-005、Q-007，补齐分享权限、饱腹感编辑、历史横滑触区与餐别改选的现行规则和历史替代关系。将确认日期与实装、验收版本分开，修订项目提示词的横滑用例并标注旧方案。[决策记录](decisions.md) · [历史回顾验收](acceptance.md#历史回顾) · [决策变更流程](task-workflow.md#决策变更)
- 将同一做法补入本机共用 `clarify-intent`、`init-project`（含任务流程模板）及 `migrate-project-memory`。三项技能通过结构校验，Codex 与 OpenCode 均从共用目录各发现一份。核对新增和更新的文档链接、标题锚点以及历史手势与现行验收说明的一致性，文档差异检查通过。

## T-055 开源评审、官网首页和 1.1 视频

- 状态 **已完成**。两个仓库已同步英文 README 及简繁中文版本，并更新 About。已在 GitHub 核对语言导航、五项功能预览、App Store 徽章和仓库官网入口。[任务详情](tasks/T-055-open-source-and-website.md) · [公开仓库](https://github.com/skylar-deepmind/FullTake-review)

## T-056 官网全屏开场与滚动功能展示

- 状态 **已完成**。简繁首屏文案更新为「拍张餐照，记下感受。」的对应字形，移除下滑提示与箭头。三语拍照演示的关闭按钮现在完整可见，生产环境已核对 60 个文件。[任务详情](tasks/T-056-single-screen-homepage.md) · [官网](https://fulltake-support.pages.dev/)

## T-057 中文横屏宣传片

- 状态 **已完成**。2026-12-12 本地交付《这一餐，刚刚好》，简体中文横屏 34 秒，1920 × 1080，30 fps。参考早期概念片与 1.1 宣传片，沿用配乐与无旁白形式，用同一份晚餐串起拍照装盘、滑动选猫和分享，再回顾日、月、年。使用 T-056 的隔离模拟器录屏，相机取景合成示例餐照。
- [成片](../DerivedData/Verification/T-057/Delivery/FullTake-这一餐刚刚好.mp4) · [封面](../DerivedData/Verification/T-057/Delivery/封面.jpg) · [12 帧预览](../DerivedData/Verification/T-057/Delivery/全片预览.jpg) · [工程包](../DerivedData/Verification/T-057/Delivery/FullTake-可编辑工程.zip) · [素材署名](../DerivedData/Verification/T-057/Delivery/素材署名.txt)。产物按项目约定本地保留，未发布。基线 `ea87bed`，没有应用变更，未运行应用回归。
- [HyperFrames 检查](../DerivedData/Verification/T-057/verified.json)无错误与警告。核对场景、转场与手势，修正取景框边缘与分享提示时间。试听后调低操作音。H.264 全片 1,020 帧与 AAC 双声道均为 34 秒，完整解码通过，未检出黑帧和超过 2.85 秒的停帧，工程包解压校验通过。[音视频参数](../DerivedData/Verification/T-057/delivery.json) · [复核记录](../DerivedData/Verification/T-057/just-right/REVIEW.md)

## T-058 Upgrade the project workflow

- Status **Completed**
- This status covers the 1.1 upgrade. See the [task index](#task-index) for the continuation.
- 2026-12-15 — Upgraded the project from baseline `9534b63` to workflow 1.1. Preserved historical records, the approved design entry, release reminders and publishing boundaries. Added a single handoff, [documentation index](README.md), [writing rules](writing.md) and staged document checks. Reconciled Q-003 labels, the retired photo detail, first-submission checks and next-submission subtitles with their source records.
- On macOS 15.6.1 with Python 3.15.2, all 19 [isolated Git checks](../DerivedData/Verification/T-058/hook-tests.log) passed, covering legacy snapshots, dated details, status and commit checks, reminders, links, decisions and experiment exclusions. Codex reported both existing hooks enabled and trusted.
- Repeated scaffold preview found no missing files. Checked 368 repository references including 195 anchors, verified local evidence paths, and passed `python3 .codex/check_workflow_docs.py --staged`, `python3 tools/check-readme.py` and Git whitespace checks. No app changes or Xcode run.
