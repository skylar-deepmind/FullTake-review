# 任务工作方式

## Choosing the scope of work

Distinguish discussion, review and implementation. Read-only questions need no task record. For changes, check [progress](progress.md), reuse the task ID and read applicable guides from the root to each affected directory. Update only the affected areas. Keep requests with their tasks. Consult the [index](README.md) for scope, decisions and delivery materials. Publishing, uploading and pushing require authorization covering the action.

- Use `migrate-project-memory` for this existing project’s documentation and workflow upgrades.
- For consequential ambiguity in requirements or implementation prompts, check the evidence first. Use `clarify-intent` only for unresolved choices, then return to the task. Handle straightforward changes directly.
- Use `product-design` for features, comparisons and experience trade-offs, considering both product and design. Use `system-architecture` for significant architecture, contract or module changes.
- Use `prototype` when missing evidence could change the decision. Follow [experiment rules](#document-and-experiment-checks) before creating a workspace.

Load only relevant skills. If a skill is unavailable, follow the documented workflow and report any gaps.

Route new development, changes and resumptions through `plan-task`. Confirm scope, ownership, checkout, dependencies, acceptance and evidence first. A standalone task needs only its log. For a new feature, resolve material gaps and check revised prompts against the affected design, contract and plan. Planning grants no implementation or sharing permission. Follow the [Git workflow](git-workflow.md) before branching, large allocations, committing or sharing.

## Implementation plans

- Check approval, behavior and failure states, architecture review triggers, experiment limits, project facts and baseline checks. Map requirements to acceptance and real evidence.
- Update a task, add work to its plan, promote an oversized task to a linked child plan, or insert a distinct plan. Preserve IDs and prior work. Order by dependencies and priority. Recheck changed contracts, blockers and downstream acceptance. A child returns to its original task for parent acceptance. Avoid circular ownership and repeated planning.
- Use the [record format](writing.md#implementation-plans). Under `## Assigned work` keep a nine-column Markdown table in this order — Task, Priority, Depends on, Files or contracts, Change, Done when, Check, Parallel safety and owner, Rollback impact. Use plain T IDs, comma-separated same-table dependencies or a dash. Link task files outside the table. Separate external dependencies and unassigned proposals.
- One plan coordinator allocates IDs across branches and worktrees, shares the approved baseline and owns the plan, shared contracts and indexes. Task owners update their own files. Use the [Git workflow](git-workflow.md) before changing branches, allocating storage, committing or sharing work.
- Keep sequential work in the current session. Delegate only when authorized. Prefer separate sessions and task worktrees for sustained independent development. Obtain explicit user requests for creating separate chats and permission for cross-chat messages. Check existing scope first and bundle missing permissions once per plan. Continue independent local work. Record actual results, reconcile logs and rerun integration checks.

## Writing conventions

Write Git commit messages in English, including the subject and any body. Follow the repository's commit format and include the assigned task ID. Review the message before committing.

Write project documentation and updates in English, including task entries, verification results, decisions and release notes. Keep original quotes, identifiers, literal UI strings and localized content intact. Preserve historical documents and Git history. Use English for filenames, branches, issues, PRs and evidence. Keep private prompts and local session identifiers out of Git. Use the user's language in chat and session titles.

## 任务记录

Read the [task index](progress.md#task-index) before editing. For new assignments, [reserve the number and UUID](task-identities.md#claim-a-new-task) once. On resumption [recover the original claim](task-identities.md#resume-or-hand-off), including for legacy work. Keep one authoritative [task log](writing.md#detail-files) per task under `progress/`. Link it from the index without duplicating status. Preserve [historical entries](writing.md#existing-formats-and-evidence).

Record each round of real changes, including fixes after delivery. Append dated scope, decisions, checks, results, evidence and remaining steps. Record the owner, base revision, working branch, integration target and any dependencies or blockers. Keep the task ID in commits. Check [completion evidence](writing.md#completion-evidence) and [decision sources](writing.md#decisions).

### Session handoff

- When starting or resuming, read **Next Steps** in [progress](progress.md#next-steps). Check the request, branch, working tree, recent commits and linked evidence. For a general request to continue, resume the first unfinished, confirmed action under its existing task ID. Reuse valid results.
- If only suggestions remain, explain the leading option and resolve any material choice. A general request to continue preserves existing scope. Recommendations and past one-time approvals grant no new permissions.
- Before pausing, when priorities change and at each round's close, refresh that single summary in place. Show the stage, confirmed next action, ranked suggestions and reasons, blockers or decisions needed, task and file links, and verified results with remaining gaps. Make unknowns and empty fields explicit. Omit private details.
- Retire obsolete or finished actions from the summary. Preserve parallel work and historical evidence in the task records. Skip unchanged summaries.

## 决策变更

- 确认替代一条已有规则时，沿用原决策编号。在[决策记录](decisions.md)条目顶部写现行规则，在历史决定旁标出替代它的决定或日期。部分替代时指明改动的是哪条规则。
- 把用户确认日期和实装、验收或发布的版本分开记录。理由和版本有证据时再补，分别链接相关确认、任务和验收场景。尚待确认的修订标为提案。
- 同步受影响的现行需求和验收说明。历史设计稿或任务记录若仍容易被读作操作指引，在相应旧段落补充替代说明及现行规则链接。

## 任务收尾

Use one `status` field in the task log. Use Pending, In progress, Awaiting input, Blocked, Paused, Pending closeout, Completed or Cancelled. State the next action or condition to resume. Reopen the same log for follow-ups. Older Chinese and English inline status lines are historical.

Reconcile the owning checkout, revision, evidence, blockers and handoff on claim, change, pause, return, resumption and closeout. Refresh the current session title with the task ID and verified state when supported. Keep user-customized titles and report unavailable changes. The integration owner maintains shared Next Steps. Count promoted work once after parent acceptance.

Use Pending closeout for outstanding delivery, verification or commit work. Completed requires the agreed delivery, passing required checks and a local commit containing the changes and record. Include the completion entry in that commit and verify it landed. Track integration and release separately.

## Document and experiment checks

- Before writing, read the [documentation rules](AGENTS.md). Update affected requirements, decisions, interface contracts, architecture, verification and procedures where they already live. Link new topics and local guides from the [index](README.md).
- Keep experimental code, data and raw logs outside every Git repository, including ignored directories. Never copy experiment code into app sources. Only written findings belong in `docs/prototypes/`. Keep `.agent-prototypes`, `agent-prototypes`, `.probe-workspace` and `.prototype-code` outside the repository. See [evidence rules](writing.md#existing-formats-and-evidence) for normal build and acceptance reports.
- Before each commit, inspect the entire index and run `python3 scripts/check_workflow_docs.py --staged` from the repository root with Python 3.9 or newer. Fix issues in the intended change and check affected links, anchors and evidence manually. The [document checker](../scripts/check_workflow_docs.py) includes the [staged identity check](task-identities.md#verify-the-proposed-commit). Run both through that command at closeout and before integration. The old [Codex reminders](tasks/T-020-task-record-check.md) are retired.
- For app verification, use the [Xcode commands](run.md#从命令行验证) and [device procedure](run.md#用-iphone-验收). Keep reports under `DerivedData/Verification/T-xxx/` and link results from the relevant task log.

## 自主验收

1. **开始前确定范围。** Codex 从[功能验收表](acceptance.md)选择直接改动的场景，顺着共用数据、组件、入口和返回路径扩展到相邻场景。功能新增或行为变更时，根据已确认的设计与决定同步验收表。预期有冲突或尚未确定时，记录差异并请用户决定。
2. **改完先跑专项。** 用[命令行验证](run.md#从命令行验证)运行相关断言，并检查实际界面、保存结果和相邻流程。修复可稳定重现的问题时，尽量让同一条断言在旧实现上失败、在修复后通过，并保留为回归。已有断言缺少的场景由 Codex 用隔离的模拟器或测试包复测。可稳定判定的缺口优先沉淀为用例。
3. **交付前跑核心回归。** 对包含应用改动的候选，在交给用户试用（含直装）、合并或分发之前，运行共享 `FullTake` scheme 的完整模拟器回归，并按验收表补这次变更所需的小屏、新系统、真机或系统服务专项。同一份应用与测试源码、构建配置和设备组合已有有效报告时可沿用。涉及签名、扩展或数据升级时，另外核对实际交付构建。只改文档时按文档范围验证。
4. **报告证据和缺口。** 在任务记录中写明源码提交、构建配置、实际测试设备与系统、通过和失败项、跳过或未运行的场景及原因，并链接报告或画面。必验场景未通过或缺少证据时，保留待验收状态。使用隔离测试数据。主应用原位升级的记录保留按交付任务单独核对。

## 设计定稿与构建对齐

- 「最新版本」默认指当前已验收的 FullTake 构建。始终从 [Figma · FullTake 应用设计定稿](https://www.figma.com/design/z371eGnHTKk5a1lNtXUtXs/FullTake?node-id=381-791)打开。若要看某个已上线或已分发的版本，以用户点名的版本和构建号查对应快照。
- 候选方案在独立工作页或交互预览中评审。选版后继续用工作稿交接实现。定稿页只展示已实装、已验收的界面与原型，旧画板和试验入口归档。
- 每次更新定稿前，先锁定用于验收的版本、构建号和源码提交。用该构建逐项核对本轮涉及的画板、组件状态、文案、导航、手势和动效，并走一遍受影响的原型入口与返回路径。实装中定下的调整也要同步回定稿。系统界面或原型无法准确复现的行为，在对应画板附实际构建的截图、录屏或验收证据。
- 核对通过后，在同一个定稿页原位更新画板和连线，在页首标明对应的版本与构建号。重新从固定入口核对版本标记、变更画板和原型，再保存 Figma 命名版本。任务记录同时留版本、构建号、源码提交、Figma 版本链接和验收证据。涉及用户可见改动时，设计与实装均核对通过才算收尾。若新构建已经分发但定稿还没同步，保留并明确告知上次对齐的版本和待补范围，核对通过后再更新定稿的版本标记。

## 提交与合并

- 开始独立任务前，查看未收尾项、Git 暂存区和未提交改动，向用户简短提示旧任务还差哪一步。
- 可以独立验证和回退的功能或任务步骤使用独立提交，提交消息包含任务编号。提交前核对整个暂存区，只将本任务的改动纳入提交。文件有交叉或范围难以分开时，使用独立工作树接着做。
- 提交前运行相关验证。应用验证方法见[构建与运行](run.md)。在任务记录里填写实际结果、证据位置，以及未通过或未运行的验证。
- 用户要求合并到主分支时，先核对目标分支实际会收到的提交和差异，逐项确认涉及的任务范围和收尾状态。如果会带入用户这次未授权合并的任务或未完成工作，先把要合入的改动独立出来。若要合并的任务依赖未完成的工作，等依赖收尾后再合并。

## README 与素材

Review the complete outgoing diff against the English, Simplified Chinese and Traditional Chinese homepages, including links, demos, badges and usage rights. Keep the seven markers in order. Use the README review checkbox in the PR template. If the PR changes neither the homepages nor their logo or demos, add a standalone `README-Review: <first eight characters of current PR head SHA> <specific reason>` line to its description. Refresh it after each new commit.

- 用户看得到的功能、入口、操作步骤、系统要求或示例画面有变化时，在同一个 PR 或同一轮本地合并中同步 [README](../README.md)，并在当前版本重录受影响的演示。修复和纯内部变更在合并前也对照一次，有差异才编辑 README。
- 合并前运行 `python3 tools/check-readme.py`，并对照最新待合并版本的实际应用核对相关说明和 GIF。走 GitHub PR 时勾选 README 核对项并简述改动或无需改动的原因，后续提交改变对外行为时重新核对。自动检查核对勾选、链接和体积，实际行为由合并者复核。
- README 每个 GIF 最多 800 KiB，合计最多 3 MiB。优先裁掉等待和无关操作，再调整尺寸、帧率和色板，保留可读文字。仅提交压好的 GIF，录屏、设计原稿和构建产物放 Git 工作区外或已忽略的 `DerivedData/`。源码、随应用打包的定稿和模型继续跟踪。
- 推送前核查这一整段待上传提交的 Git 对象，包括先引入又删除的文件。当前工作仓库启用 [推送检查](../.githooks/pre-push)。新检出可在仓库中运行 `git config --local core.hooksPath .githooks`，已有本地钩子时将检查接入原钩子。

## 同步公开评审仓库

- 日常开发、任务记录与验收在私有 FullTake 仓库进行。用户要求同步公开历史时，从已提交的开发历史生成脱敏副本，推送到 [FullTake-review](https://github.com/skylar-deepmind/FullTake-review)。两个仓库共用 README、官网、App Store 链接和 `T-xxx` 任务编号。评审意见在公开仓库的 Issues 收集，涉及实现的意见沿用工作仓库的任务记录跟踪。
- 公开历史保留设计决定、实现迭代、验证结论、提交顺序与分支关系。个人邮箱以 GitHub noreply 地址替换，涉及个人信息的后台链接和账户流程做脱敏。仅本地保存的录屏、构建包和诊断日志沿用原来的本地归档。对应提交的哈希不同，需要跨仓库对照时使用任务编号或本地提交映射。
- 从隔离副本生成待发布历史，重用私有工作区 Git 目录下 `fulltake-review/` 的脱敏规则与映射。可以从该工作区运行其中的 `prepare-reviewed-history` 生成并初检副本。按已公布的分支范围核对变更，检查新产生的 Git 对象、文档、媒体元数据和常见凭证。核对最新 README、App Store 下载链接、官网、公开 Issues 入口和本次任务记录。
- 同步采用普通快进推送，更新前确认公开版本的分支头在新历史中。同步后核对公开分支和 README。若需要变更已公开的提交或要发布额外分支，按对应范围处理。工作仓库的 `origin` 指向私有仓库，公开推送从隔离副本发起。

## 版本更新日志与官网演示

When the user decides on a formal release, remind them to update the in-app changelog, website notes and feature demos, and App Store “What’s New in This Version”. Also remind them to review store screenshots, preview videos and README demos and update affected material. Check the [listing](app-store/Listing.md#下次送审的副标题) for confirmed changes before submission.

- 每次正式版本更新，在应用「设置 → 支持 → 更新日志」新增该版本的文字摘要，记录用户能感知的功能变化与修复。保留往期条目，按版本由新到旧展示。
- 每个版本同步在 [FullTake 官网](https://fulltake-support.pages.dev/) 发布详细说明和 GIF 演示。用对应的发布构建录制 GIF，展示本次主要变化的入口、操作和结果。应用内摘要与官网详版使用同一版本号。
- 官网首页采用全屏开场，后续用真实应用界面随滚动展示核心功能。支持、隐私政策和更新日志从页脚进入，各版本的详细演示留在更新日志。
- 发布前核对应用内条目、官网对应版本和 GIF 的可访问性。未发布的方案或交互草图不作为已发布更新展示。

## 回复格式

- 每次推进任务后的最终回复，在最后一行用中括号写任务编号、状态和一条关键进展，例如 `[T-xxx｜待收尾｜还差 iPhone 真机验收]`。已完成时附本地提交号，待收尾时写还差哪一步。
