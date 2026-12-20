# T-020 Codex 任务记录检查

**Historical record.** [Workflow 1.4](../task-workflow.md#任务记录) supersedes the inline status, installation and reminder instructions below. Both registrations were retired on 2026-12-20. Use the [staged checks](../task-workflow.md#document-and-experiment-checks) for current work.

FullTake 中每轮实际修改都要补记做了什么和怎么验证。已交付任务的后续修改继续用原编号。独立的小任务可直接记在[任务进度](../progress.md)。

## 启用

本机 FullTake 的 `UserPromptSubmit` 和 `Stop` 已于 2026-12-01 信任并启用。[Codex 钩子文档](https://learn.chatgpt.com/docs/hooks#review-and-trust-hooks)

## 检查方式

**Workflow 1.1** — The [task checker](../../.codex/check_task_record.py) accepts existing and date-prefixed detail paths and English or Chinese status labels. It excludes YAML metadata from task evidence. New snapshots live in ignored `.codex/task-record-state/`. Reminders show only open task and dirty path counts with a link to the progress file. The [document check](../task-workflow.md#document-and-experiment-checks) runs at Stop and can be run against the index. The following notes describe the earlier snapshot location, filenames and reminder behavior.

- 本轮开始时记录工作树状态。结束时对比 Git 跟踪的文件和未忽略的新文件。已经提交的文件修改也能检出。本轮开始前已存在的改动和被 Git 忽略的构建产物无需为本轮另写记录。
- 发现改动后，检查 `docs/progress.md` 的任务条目以及 `docs/tasks/T-xxx-*.md` 是否补了正文。漏记时，Codex 会续做一次，依据本轮请求和项目记录确定任务编号，再补写改动和验证。续做后仍缺记录时会显示提示。正文是否对应实际任务仍由 Codex 核对。
- 检查摘要保存在本机的 `DerivedData/CodexTaskRecordChecks/`。收尾检查需要回合运行到结束阶段。同一工作树里并行修改文件时，检查会看到这些共同产生的差异。

## 收尾状态与提醒

- 任务状态位于进度条目顶部。未收尾时在状态行写清下一步，例如 `- 状态 **待收尾**，等待 iPhone 真机验收。`。历史任务在后续推进时沿用原编号登记状态。
- Codex 结合需求和验收结果填写状态。标记完成后，Hook 会检查任务记录和详情是否已进入本地提交。若这一轮只有一项任务或本轮任务都标为完成，还会比对本轮项目文件是否仍有未提交改动。完成状态通过检查后会提示已收尾。
- 有未收尾任务或未提交改动时，新会话会提示。相同提醒在同一会话首次展示，剩余工作有变化时会更新。转到独立任务前，Codex 会再核对未收尾项和 Git 归属。
- 合并前按[项目收尾规则](../task-workflow.md#提交与合并)检查目标分支实际会收到的提交。提醒读取当前工作树的任务记录。

## 验证

- 2026-12-01 在隔离的 Git 仓库通过七项检查，覆盖只读、已有未提交改动、已提交的小改动、新会话、新文件、删除文件以及只更新任务记录。另核对了空白和标题不能作为补记正文、构建产物不触发检查。[脚本检查](../../DerivedData/Verification/T-020/check-task-record.log)
- Codex CLI 实跑一次已有任务的小改动。首次收尾缺少记录时自动续做，更新原 `T-023` 示例条目后通过。[运行证据](../../DerivedData/Verification/T-020/codex-stop.log)
- 按用户授权通过 Codex `/hooks` 信任当前 FullTake 的两项项目钩子。桌面版附带的 App Server 确认两项均受信任且已启用。在 FullTake 新开只读会话，观察到开始和收尾两项检查均执行成功。[启用后运行记录](../../DerivedData/Verification/T-020/enabled-hooks.log)
- 共享的 `init-project` Skill 已加入项目级 Hook 配置、检查脚本和初始化说明。实跑一个带已有 Hook 的临时起始仓库，保留原条目，安装两项检查并提交基线。默认记录路径和已有项目的等价路径均通过补记检查。受限环境的试跑遇到 `.codex/` 写入和 Git 暂存受限，Skill 已记录正常审批及报告待完成项的做法。[初始化验证](../../DerivedData/Verification/T-020/init-project-install.log)
- 2026-12-01 在隔离 Git 仓库通过七项收尾检查。旧任务暂存改动保留原处时，新任务可单独提交并收尾。另覆盖跨会话提醒、同会话去重、缺失状态或下一步、只提交记录、补做提交后收尾、原编号重开和无关本地改动。[收尾检查](../../DerivedData/Verification/T-020/task-closure-fixtures.log)
- 用桌面版附带的 Codex CLI 在 FullTake 新开只读会话。开始和收尾 Hook 均执行成功，会话收到 `T-020` 的具体剩余步骤及 `T-023` 的状态记录待提交提示。App Server 复核两项 Hook 仍受信任且已启用。[会话记录](../../DerivedData/Verification/T-020/task-closure-codex.log)
- 2026-12-01 提取共享 `init-project` 的任务规范模板和通用检查脚本。新项目初始化时把规范写入仓库，Codex 项目同时配置 Hook。六项隔离 Git 检查通过，覆盖已有 Hook 保留、跨会话提醒、独立提交、原编号重开、中英文状态和自定义文档路径。Skill 校验通过，Codex 和 OpenCode 均识别到同一份共享 Skill，并核对 `clarify-intent` 仍从该入口初始化。[通用模板验证](../../DerivedData/Verification/T-020/init-project-workflow.log)
- 2026-12-01 将详细规则放到独立工作方式文档，`AGENTS.md` 指明按何种操作查阅。核对 FullTake 中迁移后的链接和标题，并在默认与自定义目录的隔离仓库验证入口、任务索引和规则互链。六项 Hook 检查复跑通过，Codex 和 OpenCode 继续发现共享 Skill。[按需入口验证](../../DerivedData/Verification/T-020/init-project-entrypoint.log)
