---
id: T-022
task_uuid: "b93f2041-e442-4993-88c7-61de5fc87bfe"
title: 餐照抠图、装盘与本地存储
type: task
plan: none
status: Pending closeout
created: 2026-12-20
updated: 2026-12-20
owner: FullTake maintainer
related: [D-001, ADR-001, EXP-001]
---

# Meal photo styles

## Scope and acceptance

Resume the [original task](../progress.md#t-022-餐照抠图装盘与本地存储) and [previous checks](../tasks/T-022-meal-photo-processing.md). The primary checkout is on `codex/t-022-paper-bowl` from `b26676d`, targeting `master`. Initial scope excluded installation. Only the [iPhone trial](#iphone-trial) and its [orientation update](#overhead-camera-direction) are authorized for phone delivery. No merge or publication. Keep build 46 as the accepted design reference.

Follow [D-001](../decisions/2026-12-20-D-001-meal-photo-styles.md), the [storage decision](../architecture/2026-12-20-ADR-001-save-photo-finish.md) and [capture, diary and share acceptance](../acceptance.md#记录补记与本机数据). New results pair one suggested treatment with the original. Preserve retake, import timestamps, legacy records, undo, follow-up and sharing. Home scaling applies only to the new treatments. Roll back the reader and renderer together.

## Dated work and verification

- 2026-12-20 Compared the user-selected designs and ruled out [circle-only selection](../prototypes/2026-12-20-EXP-001-circular-rims.md). Implemented local scene classification with food distribution, checked tape, porcelain, review, localized labels and persistence.
  Check: The first macOS sweep treated three clustered portions on one plate as a shared table. Added a spatial spread check and repeated the same input.
  Result: The single plate regained its cutout. The [17 selected inputs](../../DerivedData/Verification/T-022/PaperBowl/Final/Selected/results.json) gave four porcelain bowls, eleven paper prints and two normal cutouts. Three less certain ramen photos used paper. Pot and shared-table coverage used separate photos because a complete hot-pot gathering was unavailable.
- 2026-12-20 Ran the [batch tool](../../tools/meal-photo-benchmark.swift) with both local models and the [batch procedure](../tasks/T-022-meal-photo-processing.md#重跑照片批测) on the T-022 working tree based on `b26676d`.
  Check: [233 development photos](../../DerivedData/Verification/T-022/PaperBowl/Final/Inputs/results.json), [100 holdout photos](../../DerivedData/Verification/T-022/PaperBowl/Final/HoldoutInputs/results.json) and [144 audit photos](../../DerivedData/Verification/T-022/PaperBowl/Final/Refinement/FinalAudit/results.json) on macOS. Selected inputs overlap these sets.
  Result: 350 paper, 123 conventional cutouts and four porcelain. These are routing counts on known samples. No independent accuracy or physical iPhone performance estimate is available.
- 2026-12-20 Tested debug builds with Xcode 26.3 using UUID-scoped stores and fixed UI fixtures. [Capture and retake](../../DerivedData/Verification/T-022/PaperBowl/Review.xcresult) passed both tests. [iPhone SE 3, iOS 18.6](../../DerivedData/Verification/T-022/PaperBowl/CompactReview.xcresult) and [iPhone 15 Pro Max, iOS 26.3.1](../../DerivedData/Verification/T-022/PaperBowl/NewSystem.xcresult) each passed three unit tests and one UI test. [Review and diary](../../DerivedData/Verification/T-022/PaperBowl/Screens.png) combine fixture previews with an isolated diary seeded from macOS routing. [Unsigned generic iPhone Release](../../DerivedData/Verification/T-022/PaperBowl/release.log) built successfully.
  Check: The [iOS 26 simulator benchmark](../../DerivedData/Verification/T-022/PaperBowl/SimulatorBatch/results.json) returned paper for all 17. Independent [Vision checks](../../DerivedData/Verification/T-022/PaperBowl/vision.log) showed failed inference context creation. A CPU-only diagnostic misclassified both controls and could not segment them.
  Result: Simulator UI checks establish presentation and persistence only. Real camera, system import and automatic routing require physical-device acceptance. Confirm on an isolated iPhone build before updating the accepted Figma page. Do not replace the installed App Store build.
- 2026-12-20 Ran the [full shared FullTake scheme](../../DerivedData/Verification/T-022/PaperBowl/Regression.xcresult) on iPhone 16 Pro, iOS 18.6, Debug. Reviewed the three README variants and updated the recording instructions. The existing GIF demonstrates the unchanged conventional plate and original toggle.
  Check: 43 passed, zero failed and three skipped. The [Dynamic Island test](../../DerivedData/Verification/T-022/PaperBowl/Island.xcresult) passed separately on iPhone 15 Pro Max, iOS 26.3.1.
  Result: Two tests still require a phone for focus, exposure, camera capture and Live Activity. Verify actual photo suggestions, including a shared hot-pot table, on a separate installation with permission. Keep the task pending until device acceptance and design alignment.

## iPhone trial

- 2026-12-20 The user requested a separate phone installation for hands-on testing. Built FullTake 试用 1.1 (47) from `9cd9193` for iPhone 15 Pro Max running iOS 27.2.1. Used an ignored source copy with trial-only app and extension IDs, display name and matching `fulltakephototrial` URL scheme for Live Activity links. The reviewed photo code and models were unchanged. Reused the simulator regression above.
  Check: [Signed Release build](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/build-auto.log), [signature validation](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/codesign.log) and [bundle checks](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/check.txt) passed for the app and extension. Verified both models and the absence of shared app groups.
  Result: [Installed](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/install.log) and [launched](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/launch.log) `com.fulltake.app.phototrial`. Confirmed the [running process](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/process.txt) matched the trial path. The App Store build 1.1 (45) retained its [original installation path](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/apps-before.json) [after installation](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/com.fulltake.app.json). No diary data was copied. User testing of real photos is pending. Camera, focus and Live Activity automation were left unrun on the personal phone. The design reference remains at build 46.

## Overhead camera direction

- 2026-12-20 The user reported that a landscape shot in build 47 appeared vertical. The photo output used a fixed 90° rotation even though [decoding respected image metadata](../../DerivedData/Verification/T-022/PaperBowl/Phone-9cd9193/direction-check.txt). Continued T-022 from `4907731` on the same branch. The user requested an in-place update of the trial only.
  Change: Keep the portrait viewfinder and focus mapping. Freeze the output direction at shutter press, before any exposure wait. Use gravity while tilted, hold the last orientation near level and integrate turns about the camera axis while overhead. Separate thresholds limit switching from small tilts. Stop sensor updates on leaving capture and preserve the last framing on retake. Only the photo orientation persists. Imports and existing records are unchanged.
  Limit: Starting with the phone already level provides no reliable gravity reference for the top of the image. Use the camera coordinator in this case and when motion is unavailable. Tilt and lower the phone to reestablish direction. See [device checks](../run.md#用-iphone-验收) and [acceptance](../acceptance.md#记录补记与本机数据). Rollback affects new captures only.
- 2026-12-20 Verified [672 synthetic motion sequences](../../DerivedData/Verification/T-022/PaperBowl/Phone-48/MovementReplay.log) with no failures. Simulated four starting directions, both rotation signs, 15–60 Hz samples and 0.2–2 second turns with small disturbances. These checks exercise the calculation with generated inputs only.
  Check: The four new direction and EXIF tests passed on Debug simulators. [iPhone SE 3, iOS 18.6](../../DerivedData/Verification/T-022/PaperBowl/RotationSE.xcresult) passed five tests including review and reload. [iPhone 15 Pro Max, iOS 26.3.1](../../DerivedData/Verification/T-022/PaperBowl/Rotation26.xcresult) passed the same five plus Dynamic Island. The [unsigned iPhone Release](../../DerivedData/Verification/T-022/PaperBowl/RotationRelease.log) and [signed trial Release](../../DerivedData/Verification/T-022/PaperBowl/Phone-48/build-auto.log) built. Checked the [app and extension signatures](../../DerivedData/Verification/T-022/PaperBowl/Phone-48/codesign.log), [IDs, models and localized motion descriptions](../../DerivedData/Verification/T-022/PaperBowl/Phone-48/check.txt). The three README variants and recording demos still show the same controls and original-photo switch.
  Result: [Full shared scheme, iPhone 16 Pro simulator on iOS 18.6](../../DerivedData/Verification/T-022/PaperBowl/RotationRegression.xcresult) passed 47 tests with zero failures and three skips. The Dynamic Island test passed in the iOS 26.3.1 run. Physical focus, exposure and the camera with Live Activity require a device and were not automated on the personal phone.
- 2026-12-20 [Updated the trial in place](../../DerivedData/Verification/T-022/PaperBowl/Phone-48/install.log) from 1.1 (47) to 1.1 (48) and [launched it](../../DerivedData/Verification/T-022/PaperBowl/Phone-48/launch.log) on the paired iPhone 15 Pro Max running iOS 27.2.1. The build uses the camera changes in this commit and the same trial-specific packaging as build 47.
  Check: [Source checksums](../../DerivedData/Verification/T-022/PaperBowl/Phone-48/build-inputs.sha256) matched before installation. The [process, installation and trial directory checks](../../DerivedData/Verification/T-022/PaperBowl/Phone-48/installed.txt) confirmed build 48 running, an empty trial Meals directory both before and after, and unchanged App Store build 45 and path.
  Result: Ready for hands-on testing. The update applies only to new captures. Physical orientation, scene recognition and design alignment remain pending. No user photos were taken or copied during installation.
