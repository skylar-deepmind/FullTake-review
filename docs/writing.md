# Writing FullTake documents

Follow the [writing conventions](task-workflow.md#writing-conventions). Read the related task and decisions first. Update only affected material. Keep one authoritative record and link it from the nearest index. Add new topics and directories to the [documentation index](README.md) when they have content. Keep directory guides short and specific to their scope.

## Detail files

Write each independent record in its own Markdown file, including small tasks, decisions and experiments. Create a category on first use. Keep later updates in that record. Indexes link to records without duplicating their state. Preserve existing paths, languages and history.

| Directory under `docs/` | Record ID | Contents |
| --- | --- | --- |
| `requirements/` | REQ | Scope, questions and acceptance |
| `design/` | DES | Product and experience specifications |
| `plan/` | PLAN | Goal, dependencies and integration |
| `progress/` | T | One authoritative task log |
| `decisions/` | D | User choices, reasons and revisions |
| `research/` | RES | Investigation and comparison |
| `prototypes/` | EXP | Text findings, limits and reproducibility |
| `architecture/` | ADR or ARCH | Technical decisions or contracts |
| `evidence/` | EVD | Independent verification results |

Use `YYYY-MM-DD-ID-short-english-slug.md`, for example `2026-12-19-T-086-email-verification.md`. Keep the original creation date in the Asia/Shanghai time zone and stable ID. Use English for new engineering text and metadata. Preserve required identifiers and localized product content. Follow [project rules](task-workflow.md#writing-conventions).

Use flat YAML front matter with one key per line. Include `id`, `title`, `type`, `status`, `created`, `updated`, `owner` and `related` (inline ID list). Use ISO dates. A task requires the immutable `task_uuid` from its [reservation](task-identities.md) alongside `id`. A task uses `type: task` and `plan: PLAN-012` or `plan: none` for standalone work. Other details reference the originating task with `task` where applicable. Link records in the body using relative Markdown. Mark unknown evidence explicitly. Never invent IDs for unassigned proposals.

Use [the workflow](task-workflow.md#choosing-the-scope-of-work) for skill selection. Include goals, scope, acceptance and evidence. For interface changes cover entry, return paths, applicable states and [acceptance](acceptance.md). Keep unconfirmed capabilities separate from requirements.

## Implementation plans

Use `type: implementation-plan`, `plan_schema: 2` and the [plan rules](task-workflow.md#implementation-plans). Link each assigned task and its plan both ways. For a promoted task, also record `parent_task` and `parent_plan` in the child plan, `child_plan` in the original task and a link from the parent plan. Keep the original task's plan unchanged. A promoted standalone task uses `parent_plan: none` in the child and retains `plan: none`. Link the originating task and child both ways. Preserve legacy plan schemas.

## Completion evidence

For every newly completed task, including small changes, append a real entry under `## Dated work and verification`. Start with `- YYYY-MM-DD <change>`. On separate lines write `Check: <method, environment and revision>` and `Result: Passed <observed outcome and evidence>`. Retain a failing reproduction in a preceding entry. Record failures as pending until resolved. After a child plan completes, the originating task remains open until its own criteria pass. Add `Parent acceptance: Passed <specific evidence>` to the final entry. A completed plan requires completed direct assignments and the agreed integration gate. Use the same English task status labels for new plans. Refresh an active plan when its first task starts, after acceptance changes and at integration. Preserve historical statuses and evidence.

## Decisions

For D and ADR records use `source_id` (a private source key such as `PROMPT-2026-12-19-003`, a known record ID or a verified commit hash). For unavailable original evidence use `source_id: unavailable` with a factual `## Source gap` explanation. Never fabricate a quote. Provide a real related task, ID in `related` or relative link to scope or evidence. Fill `## Context and source`, `## Decision` and `## Why` for D. Use `## Source and confirmation`, `## Current decision and applicable conditions`, `## Why`, `## Reject` and `## Revisit When` for ADR. Store only sanitized English. Verify the local source privately when available. A syntactically valid ID does not establish attribution.

Use one D file per decision and one ADR per independent technical choice. Record source ID, date, user request in English (label translations), stated reason, separate inference, alternatives, outcome, consequences, status, revisit conditions, related work and verification. Use Why, Reject and Revisit When sections for ADRs. Mark missing evidence unknown. Keep private original wording, credentials and personal paths outside Git. Follow [revision rules](task-workflow.md#决策变更).

Keep disposable probes and their code, data, dependencies, build products and raw logs outside every repository. Normal application sources and maintained tests belong in the project. Store only sanitized text findings in `prototypes/`. Never commit `.agent-prototypes`, `agent-prototypes`, `.probe-workspace` or `.prototype-code`.

## Existing formats and evidence

Keep existing top-level documents, localized content, Chinese anchors and Q identifiers. [Decisions](decisions.md) retains the original questions and revisions. Link new independent decisions there. For a revision of a Q entry, preserve its original ID and record the source or evidence gap. Do not recreate missing quotes.

The original [progress entries](progress.md) and undated [task details](tasks/) preserve historical status and supporting evidence. On first resumption, link the old entry and any prior details from one new task log. Use the mapped ID, title and UUID, date the new file on creation and point to it from the index. Append future work only there. Leave closed records in place.

Keep the [design archive](design/), [store materials](app-store/) and [README media](readme/) at their original paths. Build and acceptance reports under `DerivedData/Verification/T-xxx/` are local and may be absent from another checkout. Verify local evidence before linking it and summarize results in Git.
