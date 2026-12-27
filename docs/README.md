# FullTake documentation

Start at [Next Steps](progress.md#next-steps) for current work, pending decisions and verification gaps. Use the [task index](progress.md#task-index) for current logs. The original entries retain their [supporting evidence](tasks/).

## Product and verification

- [Product intent](intent.md) describes users, the first release and success criteria. Consult [decisions](decisions.md) for current rules and superseded choices.
- Use the [first-release brief](project-prompt.md) to check original deliverables. Use [acceptance scenarios](acceptance.md) for the current app, including photo import, settings, purchases and Live Activities.
- [Build and run](run.md) covers the shared Xcode scheme, focused checks, regression, device testing and keeping local data during upgrades.
- Use the [approved design reference](../AGENTS.md#设计参照) and [alignment procedure](task-workflow.md#设计定稿与构建对齐). The [design archive](design/) holds earlier explorations and source assets.
- [Meal photo styles](decisions/2026-12-20-D-001-meal-photo-styles.md) links the approved choices to [storage compatibility](architecture/2026-12-20-ADR-001-save-photo-finish.md), [circle detection findings](prototypes/2026-12-20-EXP-001-circular-rims.md) and [verification](progress/2026-12-20-T-022-meal-photo-styles.md).
- [Dynamic Island timing](prototypes/2026-12-20-EXP-002-island-collapse.md) compares the iOS 27.2 timeout with the earlier save animation defect.
- [First Dynamic Island update](prototypes/2026-12-20-EXP-003-first-island-update.md) isolates activity refresh timing from taps, selection changes and saving.

## Delivery

- [App Store materials](app-store/) include the [listing and approved subtitles](app-store/Listing.md#下次送审的副标题), [1.2 release record](app-store/2026-12-25-REL-052-release-1-2.md), [1.1 release notes](app-store/Release-1.1.md), localized support and privacy copy, and [website assets](app-store/site/). Follow the [release checklist](task-workflow.md#版本更新日志与官网演示).
- The [public README](../README.md) uses [localized previews](readme/). Check [media and merge rules](task-workflow.md#readme-与素材) and [public review sync](task-workflow.md#同步公开评审仓库) before delivery.

## Maintaining the project

- [Task workflow](task-workflow.md) covers skill selection, handoff, verification, commits and merges.
- [Documentation rules](AGENTS.md) and the [writing guide](writing.md) cover new records, legacy files and decision history.
- Read the [project profile](profile.md) and [Git workflow](git-workflow.md) for repository boundaries, worktrees and delivery.
- The [task identity guide](task-identities.md) covers reservations and recovery. Follow [implementation plans](task-workflow.md#implementation-plans) for grouped work. Run the [staged checks](task-workflow.md#document-and-experiment-checks) before committing.
