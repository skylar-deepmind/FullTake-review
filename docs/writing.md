# Writing FullTake documents

Follow the [writing conventions](task-workflow.md#writing-conventions). Read the related task and decisions first. Update only affected material. Keep one authoritative record and link it from the nearest index. Add new topics and directories to the [documentation index](README.md) when they have content. Keep directory guides short and specific to their scope.

## Detail files

- Keep brief tasks in [progress](progress.md). For extended investigations, substantial evidence or parallel edits, create a detail in `tasks/`. Name new details in any category `YYYY-MM-DD-T-058-short-description.md` using the original creation date in Asia/Shanghai, the actual task ID and an English description. Reuse the same file for follow-ups.
- Start with YAML front matter delimited by `---`. Put each field on its own line. Use a unique `id` such as `TASK-058`, `REQ-001`, `SCR-001`, `ADR-001` or `EXP-001`. Set `task` to an existing progress ID. Include `title`, `type`, `status`, ISO dates `created` and `updated`, `owner` and an inline list of `related` IDs (use `[]` if empty). Multiple documents may cite the same task.
- Explain context, goals and scope. Put actual changes, verification and evidence in the body. Resolve placeholders, mark unknowns and use relative links. Apply the same format to standalone prompts and comparisons in category folders.
- Use the [workflow](task-workflow.md#choosing-the-scope-of-work) to choose guidance for requirements, design, architecture and experiments. For an interface change, cover applicable states, entry and return paths, and [acceptance](acceptance.md). Record missing capabilities as candidates until confirmed.

## Decisions

Keep brief choices in [decisions](decisions.md). Link substantial decisions there with their status, source, date and associated task. Separate confirmed, proposed and deferred choices from observed behavior and current recommendations. Follow [revision rules](task-workflow.md#决策变更).

For technical decisions use `type: architecture-decision` and level-two headings **Why**, **Reject** and **Revisit When**. Explain the evidence and trade-offs, alternatives rejected and triggers for reconsideration. Brief decisions can cover these inline. Identify unknown historical reasons explicitly and label present-day advice separately.

## Existing formats and evidence

- Top-level documents, README files and guides retain their format. Keep existing paths, IDs, Chinese headings used as anchors, dated history and localized materials. Continue undated `tasks/T-xxx-*.md` files in place. Existing decision rounds and Q numbers remain authoritative. No retrospective metadata or renumbering is required.
- The progress index accepts legacy Chinese status lines. Use [English status lines](task-workflow.md#任务收尾) for new updates. Only substantive body text counts as a task update.
- The [checkers](task-workflow.md#document-and-experiment-checks) validate new detail files. The [design archive](design/) and shipped materials in [app-store](app-store/) and [readme](readme/) retain their existing roles. Verification reports under `DerivedData/Verification/T-xxx/` are local evidence and can be absent from another checkout. Summarize outcomes in Git and check local evidence when recording it.
