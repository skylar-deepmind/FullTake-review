# Task numbers and UUIDs

## Claim a new task

Work at the Git root with Python 3.9+ and SQLite. For every authorized assignment, including small changes, use `python3 scripts/check_task_ids.py --reserve "Review the export"` once with the actual English title. Run it before writing the task, plan row or branch name. The command allocates the next T number and a UUID together. Use the returned `id`, `task_uuid` and `title` in the [task log](writing.md#detail-files). Keep the number in the filename, plan rows, commits and visible titles. The UUID belongs in task metadata. Never infer identity from a matching title.

The [allocator](../scripts/check_task_ids.py) uses an immediate SQLite transaction in the common Git directory. It reads local branch tips and local task records, including staged and uncommitted allocations across linked worktrees, before reserving the next number. The reservation persists before the command returns. Changes to the project files and index remain under the task owner's control. Keep the local database `task-reservations.sqlite3` and its journals out of commits and backups intended for publication.

## Resume or hand off

- Read [Next Steps](progress.md#next-steps) and check the existing assignment first. Hand off both identifiers to another owner. The coordinator reserves once and shares the baseline before parallel edits.
- Run `python3 scripts/check_task_ids.py --lookup T-001` with the actual ID to recover it. After an interruption use `python3 scripts/check_task_ids.py --pending` to see local claims absent from branch tips. Verify owner, branch and scope before resuming. A matching title alone is insufficient. Never reserve again for the same work.
- Keep cancelled, abandoned and completed numbers assigned. Gaps are safe. Never delete, reset or manually edit the database to resolve contention. If a transaction fails, check pending claims and fix the cause before retrying. Restore missing pending claims from a trusted local backup or reconcile with all owners before allocating again.
- One common Git directory covers its linked worktrees. Independent clones, forks, machines and remote-only refs do not share this lock. Coordinate allocations through one checkout and exchange the committed assignment before work in a different clone.

## Verify the proposed commit

Run `python3 scripts/check_task_ids.py` for local branch tips. Run `python3 scripts/check_workflow_docs.py --staged` on the actual proposed index. It includes `python3 scripts/check_task_ids.py --staged`. The ID check reads committed records on other branches and the committing index, including Git's temporary index. Other worktree drafts affect allocation only. Stop on missing or unreserved identities, altered UUIDs, reused UUIDs, or conflicting titles for one number. Check original evidence before correcting a record. Never invent a replacement UUID to make a check pass.

For older records, preserve the optional reviewed `docs/task-identities.json` map and original headings. Use the assigned UUID in any new continuation. Only a migration may create that map. New tasks always use their own logs.
