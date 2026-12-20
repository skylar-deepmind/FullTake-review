---
id: EXP-002
title: Does the Dynamic Island timeout reproduce the save jump?
type: experiment
status: Completed
created: 2026-12-20
updated: 2026-12-20
owner: FullTake maintainer
related: [T-059, T-032]
task: T-059
---

# Does the Dynamic Island timeout reproduce the save jump?

## Question and controls

The [T-032 save defect](../tasks/T-032-live-activity-response.md#save-confirmation) moved the photo up 76 pixels inside the expanded island when the header disappeared. Both [T-059 timeouts](../progress/2026-12-20-T-059-xcode-27-2.md#ios-272-simulator-regression) preceded the first save. Check for missing header, visible blinking or vertical movement above 1 pt before system dismissal. A compact transition with the new selection on reopening would instead point to presentation timing.

Used a separate copy of `baae0d1`, Xcode 27.2 Debug, iPhone 16 Pro simulators and isolated fixture meals. Only the external UI test harness varied. The widget and intent sources match `6522e13`. Compared direct save, seven seconds idle then save, normal selection and a three-second test delay. Limited the run to 12 cases or 14 minutes. Compared system events, UI test results and captured frames. Kept the scratch workspace local outside Git.

## Observations

- On iOS 27.2 two ordinary right taps took 3 and 5 ms inside the shift intent. SpringBoard switched to compact 104 and 106 ms after receiving the updates. This measures the interval after delivery, excluding input handling and intent startup. The expected expanded button disappeared before the tests could read it. Leaving the island alone for seven seconds did not close it.
- Both direct saves and the idle-then-save case on 27.2 sampled an already shrinking photo when checking the title. Across the three settled portions of the recordings (54, 65 and 58 frames), the photo edge stayed at y=257 px and the selected cat at y=222 px. The title remained visible until the entire island contracted. In two sequences the side cats briefly disappeared and reappeared at collapse. Variable frame spacing limits conclusions about flashes. An earlier successful 27.2 run retained the expanded layout through the checkmark and saved once.
- Two 27.2 delayed cases stopped at camera setup before reaching the island. After a preparatory launch, a separate recovery case reproduced the eight-second timeout. The island switched to compact 147 ms after the update. Reopening without any second selection showed “Just right”. Tapping the center displayed the checkmark and the journal contained exactly one matching entry. In 95 consecutive captured frames from the settled selection through the checkmark, the photo stayed at y=257 px and the selected cat at y=223 px. The title remained visible.
- All four iOS 26.3.1 controls passed on the same model, including right, left and right again before saving. The delayed selection needed no reopening. The header and photo center were unchanged at confirmation.

## Interpretation

Supported for these runs. Early contraction on the 27.2 simulator explains the missing expanded button. The old save jump was not observed. Keep the original assertion to detect early contraction. A recovery check can separately verify selection persistence. The experiment cannot distinguish simulator behavior from a device OS or SDK interaction. The [earlier iPhone check](../tasks/T-032-live-activity-response.md#save-confirmation) used a different build. Recheck both ordinary taps and save confirmation on isolated hardware before changing the layout. The [runtime signature issue](../progress/2026-12-20-T-059-xcode-27-2.md#ios-272-simulator-regression) remains independent pending evidence of a connection.
