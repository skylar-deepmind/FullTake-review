# T-020 Codex 任务记录检查

FullTake 中每轮实际修改都要补记做了什么和怎么验证。已交付任务的后续修改继续用原编号。独立的小任务可直接记在[任务进度](../progress.md)。

## 启用

从 FullTake 打开 Codex 会话，在输入区选择 **Review hooks**，也可打开 **Settings → Hooks**。审核并信任 FullTake 的 `UserPromptSubmit` 和 `Stop` 两项项目钩子。启用后，项目规则和检查适用于在该仓库中新开的本地会话。[Codex 钩子文档](https://learn.chatgpt.com/docs/hooks#review-and-trust-hooks)

## 检查方式

- 本轮开始时记录工作树状态。结束时对比 Git 跟踪的文件和未忽略的新文件。已经提交的文件修改也能检出。本轮开始前已存在的改动和被 Git 忽略的构建产物无需为本轮另写记录。
- 发现改动后，检查 `docs/progress.md` 的任务条目以及 `docs/tasks/T-xxx-*.md` 是否补了正文。漏记时，Codex 会续做一次，依据本轮请求和项目记录确定任务编号，再补写改动和验证。续做后仍缺记录时会显示提示。正文是否对应实际任务仍由 Codex 核对。
- 检查摘要保存在本机的 `DerivedData/CodexTaskRecordChecks/`。收尾检查需要回合运行到结束阶段。同一工作树里并行修改文件时，检查会看到这些共同产生的差异。

## 验证

- 2026-12-01 在隔离的 Git 仓库通过七项检查，覆盖只读、已有未提交改动、已提交的小改动、新会话、新文件、删除文件以及只更新任务记录。另核对了空白和标题不能作为补记正文、构建产物不触发检查。[脚本检查](../../DerivedData/Verification/T-020/check-task-record.log)
- Codex CLI 实跑一次已有任务的小改动。首次收尾缺少记录时自动续做，更新原 `T-023` 示例条目后通过。[运行证据](../../DerivedData/Verification/T-020/codex-stop.log)
- 桌面版已从 FullTake 识别到两项项目钩子，状态均为待信任。桌面会话的自动检查待审核启用后生效。
