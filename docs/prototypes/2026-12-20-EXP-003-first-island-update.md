---
id: EXP-003
title: What triggers the first Dynamic Island collapse?
type: experiment
status: Completed
created: 2026-12-20
updated: 2026-12-20
owner: FullTake maintainer
related: [T-059, EXP-002]
task: T-059
---

# What triggers the first Dynamic Island collapse?

## Question and controls

The [earlier timing study](2026-12-20-EXP-002-island-collapse.md) showed that a selection could persist after early collapse. The [iPhone trial](../progress/2026-12-20-T-059-xcode-27-2.md#iphone-ui-results-after-authorization) reproduced the symptom. Can the tap, the change of cat or the timing of the first activity refresh explain why only some expansions close?

Compared existing system traces with an isolated copy of `5a3bd3d` on an iPhone 16 Pro simulator using iOS 27.2 and Xcode 27.2 Debug. Used a separate app identifier and fixture stores. Kept the widget, save operation and confirmation checks unchanged. The external harness varied intent handling and the timing of identical activity updates. Classified timing by actual SpringBoard transitions, since a fixed delay from creation can expire before the compact island appears. Limited the study to 20 attempts or 15 minutes. Kept the workspace and raw traces outside Git.

## Presentation trace

In all eight earlier expanded-to-compact transitions (five first selections and three direct saves), SpringBoard removed `requiresLargeSizeCompact` from the presentation settings within 0–1 ms of switching from `custom` to `compact`. In both original regression failures this happened 210–214 ms after SpringBoard received the update. In the successful sequence the flag cleared before expansion and all five selections stayed open through confirmation. The compared success and failure recorded the same compact widths (35 and 52 pt) and height (36.67 pt).

In the failed trace, the widget renderer reevaluated its views on update. The only reported settings change immediately before collapse was removal of that flag. In the successful trace, the renderer delivered views in stages and the settings changed during initial loading. These are observed system events. The trace does not establish why the initial flag was set or whether the flag itself causes dismissal.

## Timing controls

Eleven of the first 12 attempts reached the island. The table counts observed transitions, including a timed update that closed the island before XCTest located its initial button. The remaining attempt timed out waiting for the camera fixture. The second batch therefore had two failed tests. A passing recovery assertion only verifies the selection after reopening.

| First action | Observed result |
| --- | --- |
| Ordinary shift with flag already cleared during initial loading | Stayed open and selected “Just right” once. |
| Right tap with no state change or update | Stayed open twice. Both intents ran. |
| Right tap with an identical update | Closed twice, 129 and 151 ms after delivery. The original selection remained on reopening. |
| Identical update while expanded without tapping | Closed twice, 134 and 109 ms after delivery. |
| Identical update before compact presentation, then ordinary shift | Closed on both shifts. Reopening showed “Just right” both times. |
| Identical update while compact, then ordinary shift | Cleared the flag before expansion and stayed open on both shifts. |

All six early contractions coincided with the settings change in the same logged millisecond. The update alone can reproduce the symptom without a tap, a new selection, a save or an animation change. An update before compact presentation did not prevent it.

## Background timing check

Used the remaining eight attempts to compare two ordinary controls with six attempts that requested one identical update after the app entered the background. The experimental copy waited 200 ms after observing background state and checked for an active, unsaved activity without a selection in progress. This was a way to vary timing, not a validated delay for shipping.

- Both controls closed on first shift. Normal speed recovered the selected cat on reopening. With a three-second update delay, the original continuous interaction test failed after the first shift.
- Four experimental attempts reached an expanded island. All four traces cleared the flag while compact. One ordinary shift stayed open. Both full sequences passed the original checks for alternating taps, double tap, premature save, confirmation and exactly one matching entry. One direct save also passed without reopening.
- In all three pairs of before and confirmation screenshots the photo covered rows 257–409 px and the title covered rows 136–171 px. The selected cat's top edge held within each pair. Still frames cannot exclude a brief change between samples.
- Two experimental attempts stopped before expansion. One direct save missed the fixture shutter and one ordinary shift followed by save had no valid compact press point. The latter followed the extra update. A connection to the update is unresolved. Neither counts as a successful interaction.

## Decision

The timing hypothesis is supported on this simulator. The first update after compact presentation can coincide with a presentation change that closes an expanded island. After that change, subsequent selections can proceed normally. This also explains why waiting before tapping may be ineffective.

Keep the original regression open and preserve the existing save animation. The earlier device trial establishes the symptom only. Before adopting any extra update, check immediate long presses and direct saves on the isolated device build. An update that arrives after expansion can itself close the island. Verify that rapid input cannot be lost, overwritten or duplicated. No change to the maintained app, device installation or distribution. Retained the isolated workspace locally for follow-up.
