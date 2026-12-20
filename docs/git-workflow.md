# Git workflow

## Repository and privacy

Read the [repository policy](profile.md#repository-policy) and verify fetch and push destinations. Reuse the private working repository. Repository creation, remote or visibility changes, pushes, PRs, merges and releases each need authority covering the action. Always follow the [separate public review process](task-workflow.md#同步公开评审仓库) when the user requests publication of sanitized history.

Before sharing, inspect the exact outgoing refs, commits, metadata and objects, including deleted paths, large files, archives and media. Check tracked, staged, untracked and ignored materials. Keep credentials, private prompts, personal data, local paths and raw experiments out. Review all reachable history before any first upload. Resolve findings and coverage gaps for the outgoing scope. Check [README and media](task-workflow.md#readme-与素材) and retain the independent pre-push guard.

## Branches and worktrees

- Confirm base revision, branch, owner, checkout and target. Use `master` for integration and English slugs with the `codex/` prefix for new branches. For grouped work, branch from the plan baseline and integrate assignments back into the plan before integration into `master`.
- Reuse a suitable checkout for sequential work. [Claim the task](task-identities.md) before naming a branch. Isolate independent writers by task and give shared files one owner. Avoid detached work and duplicate checkouts.
- Before any new checkout or large allocation, including downloads, experiments and generated assets, check the actual destination volume. Below 100 GiB free, pause that allocation, notify the user and recheck after manual intervention. Share read-only inputs where safe. Isolate writable builds, databases, test fixtures and ports.

## Delivery and cleanup

Follow [commit and merge rules](task-workflow.md#提交与合并). Recheck dependencies, conflicts and integration results. Default to one authorized draft PR per plan. Use the [PR template](../.github/pull_request_template.md) with an English outcome, relevant IDs, verification, risks and rollback steps. Verify source, target and incoming commits. Report local completion, push, review, merge and release separately.

Clean up only on request. Check sessions, locks, ignored and untracked files, pending edits, unique commits and actual integration first. Preserve uncertain work.
