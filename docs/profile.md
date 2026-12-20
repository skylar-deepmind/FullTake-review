# FullTake project profile

## Repository policy

- Repository decision: Private
- Git and destination: The primary checkout uses `master`. Both directions of `origin` point to `skylar-deepmind/FullTake`, checked offline on 2026-12-20 at `5b774b5`.
- Visibility and verification source: [T-055](tasks/T-055-open-source-and-website.md#公开评审) verified private development and the separate public `FullTake-review` repository on 2026-12-10. Live visibility has not been rechecked in this migration.
- Decision evidence and date: [T-007](progress.md#t-007-建立私有-github-仓库) records the private repository request on 2026-11-28. T-055 records the decision to share sanitized history only on request.
- Revisit when: Verify destination, visibility, scope and authorization before each external action. Use the [public review procedure](task-workflow.md#同步公开评审仓库) for the separate copy.
- Publication review, refs and remaining risks: Offline review of `master` through `5b774b5` covered 209 commits and 1,170 blobs. The text match was a JavaScript revision variable. The 12 flagged filenames were website media. The scan skipped 162 binary objects. Metadata, private account references, other refs and later commits still need review before sharing. See [Git workflow](git-workflow.md).

## Runtime and verification

Reviewed locally on 2026-12-20 at `5b774b5`.

- The [Xcode project](../FullTake.xcodeproj/project.pbxproj) targets iOS 17.0. [Build 46](tasks/T-032-live-activity-response.md#build-46-design-alignment) used Xcode 26.3 and explicit version overrides for the app and Live Activity extension. The project defaults alone do not identify an accepted or released build.
- Use [Next Steps](progress.md#next-steps) for the latest delivery state and gaps. Run [app checks](run.md#从命令行验证) from the repository root for the selected [scenarios](acceptance.md). The [workflow checks](task-workflow.md#document-and-experiment-checks) require Git and Python 3.9+ with SQLite. [T-058](progress/2026-12-20-T-058-project-workflow.md) records the migration results.
