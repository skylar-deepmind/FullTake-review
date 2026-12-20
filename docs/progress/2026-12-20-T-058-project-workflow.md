---
id: T-058
task_uuid: "1276e869-80d0-434d-8c36-bf23a9541291"
title: Upgrade the project workflow
type: task
plan: none
status: Completed
created: 2026-12-20
updated: 2026-12-20
owner: FullTake maintainer
related: [T-020, T-055]
---

# Upgrade the project workflow

## Scope and acceptance

Continue the [1.1 migration](../progress.md#t-058-upgrade-the-project-workflow) under its original ID. The creation date above marks the continuation file. Preserve the 55 original assignments, seven Q decisions, original anchors, localized materials, build evidence and publishing boundaries. Verify the staged workflow, identity recovery and all three homepages without changing the app.

## Execution

Local maintenance on `master`, starting at `5b774b5` in the primary checkout. No separate plan or integration branch. Keep allocator, checker and guides together on rollback. Retain the identity map and any local reservations. Restore only retired registrations from the private backup if reverting the hook transition.

## Dated work and verification

- 2026-12-20 Reviewed six local branch tips, the index and worktree. T-035, T-036 and T-037 have matching progress patches on divergent histories. T-017 through T-019 have no recorded assignments. All 29 undated details link to existing tasks. They are supporting evidence, with no separate task metadata or plans to migrate.
  Check: Compare the progress entries and Git patch IDs against the original branches. Run the offline allocator inventory and isolated tests.
  Result: Passed with 55 distinct assignments, no outstanding reservations and all four test groups passing, including 16 concurrent same-title claims across two worktrees.

- 2026-12-20 Adopted workflow 1.4.0 and the reviewed UUID map. After inspecting both project-specific commands, backed up and retired only the Codex reminder and Stop registrations. Preserved the original task script, local snapshots, legacy checker interface and Git pre-push guard. Integrated the seven sections in all three translations and extended the existing README job. The Live Activity fix since the last local remote snapshot does not change the documented journal demos.
  Check: On macOS 26.7.4 with Python 3.15.2, run `python3 scripts/check_workflow_docs.py --staged`, the legacy CLI, `python3 -I tools/check-readme.py`, the shared README audit, YAML validation, local reference checks and Git whitespace checks. Test the proposed index in an isolated checkout.
  Result: Passed with 55 unique UUIDs, 462 tracked references including 225 anchors, 500 local evidence paths and 12 GIFs totaling 2,768,968 bytes. The fixture accepted a new reservation and a schema 1 assignment, rejected a missing plan link, a bad staged UUID and missing completion evidence, and ignored an unstaged draft. Simulated PRs enforced the checkbox and current head review. Broken markers and an oversized GIF were rejected.

## Handoff

Local scope complete. No product, design or release changes. No Xcode run for this documentation and tooling change. Hosted CI and live repository visibility remain unverified. Review the outstanding publication risks in the [repository policy](../profile.md#repository-policy) before any authorized sharing.
