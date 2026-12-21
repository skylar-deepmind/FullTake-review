# FullTake 功能验收表

按[自主验收流程](task-workflow.md#自主验收)选场景。预期来自[应用设计定稿](../AGENTS.md#设计参照)、[产品意图](intent.md)、[决策记录](decisions.md)和下列后续任务。选择用例时一并看入口、实际内容、保存结果及返回后的状态。设计定稿更新时同步受影响的验收项。

表中的用例名可在 [FullTakeUITests](../FullTakeUITests/FullTakeUITests.swift) 或 [FullTakeTests](../FullTakeTests/MealTests.swift) 中找到。专项列记录常规用例之外还需核对的部分。历史报告用于定位样本和复测步骤。

## 记录、补记与本机数据

| 场景与预期结果 | 现有自动断言与专项 |
| --- | --- |
| 首次打开显示空日记和「记一餐」。有旧餐时首屏优先展示今天，保存今天第一餐后昨天仍在首屏之外。 | `testEmptyHistoryAndCameraEntry`、`testSavingFirstMealTodayKeepsYesterdayAboveTheViewport`。 |
| 打开相机后可拍摄、关闭或转入相册。相册取消回拍摄页。重拍或关闭未确认的预览保留原餐数。 | `testEmptyHistoryAndCameraEntry`、`testCaptureReviewRetakesAndSavesBothResults`。真机相机见 `testPhysicalCameraAndLiveActivity`。相机权限被拒或撤销涉及变更时，专项核对入口、反馈和仍可用的相册。 |
| Keep the viewfinder upright in the portrait UI. At shutter press, respect both landscape grips and portrait. When lowering the phone, preserve the last clear direction through small tilts, follow a deliberate quarter turn, and keep the same framing on retake. | `testCaptureDirectionFollowsGripAndHoldsWhenLowered`, `testOverheadTurnsAndRetakeKeepTheIntendedDirection`, `testFlatStartUsesCameraFallbackAndIgnoresSensorGaps` and `testCameraExifDirectionSurvivesPreviewAndStorage`. Check [physical capture](run.md#用-iphone-验收) with an asymmetric subject. |
| Retake while processing. Enable saving when ready. Start on the suggestion and allow a swipe to the full original. Persist the visible choice and preserve existing meals. | `testPhotoReviewAllowsRetakeWhileProcessing`、`testCaptureReviewRetakesAndSavesBothResults` 覆盖固定样本的界面流程，`testCompactPhotoAndOptionalMaskPersistAndDeleteTogether` 检查原图和传统装盘的存储。装盘样式的最终画面按[真机步骤](run.md#用-iphone-验收)核对。实际抠图、装盘轮廓与贴边样本见 `testPrepareIsolatesFullTakeSampleAndRejectsUnreadableData`、`testPlatedFoodUsesItsSilhouetteAndStaysInsideTheRim`、`testFoodCoverageRejectsOmittedSideAndClippedSubject` 和[餐照批测](tasks/T-022-meal-photo-processing.md#重跑照片批测)。 |
| [Paper and porcelain](decisions/2026-12-20-D-001-meal-photo-styles.md) apply to camera and library inputs. Preserve the full table and angled meals on checked-tape paper. Use a thin porcelain rim for confident centered noodle soups. Use 143% for landscape prints including 4:3, 109% for portrait prints and 118% for bowls on the home tablecloth. Leave clearance for the stitches and cat on near-square prints. | `testSoupNeedsNoodleEvidenceAndASingleCenteredMeal`, `testJournalPhotoSizesLeaveTheStitchVisible`, `testJournalFinishesPersistAfterSwitchingBackFromOriginal` and `testPaperAndPorcelainSurviveReloadAndShareWithoutChangingOriginals`. On iPhone verify real inference, full-frame originals, compact screens, grouped and archived meals, follow-up, undo and shared JPEGs. See [results and gaps](progress/2026-12-20-T-022-meal-photo-styles.md). |
| 系统相册选旧餐照后可以重选、取消、确认。确认只新增一餐，按照片的拍摄日期和时区归档并定位到该餐。缺少拍摄时间则按导入时间。 | 常规 UI 用例覆盖打开和取消，`testImportedPhotoUsesCaptureDateAndOffsetWhenAvailable`、`testImportedHEICAndPNGProduceMatchingStoredFormats`、`testLargeImportedPhotoUsesSmallerStorageDimensions` 覆盖元数据、编码和尺寸。选图、重选、实际保存和重启仍需[系统相册专项](tasks/T-023-photo-library-import.md#验证)。 |
| 早餐、午餐、晚餐按保存的拍摄时间和时区判定。重启后餐照、记录与饱腹感保留，今天由旧到新排列。 | `testMealKindBoundariesUseCaptureTimeZone`、`testHistoryPersistsCaptureInOrderAndUpdatesTheSameMeal`、`testHomeLongPressEditsOneMealAndSurvivesRelaunch`。升级保留旧版本记录走实际候选构建专项。 |
| 长按爪贴或小猫展开三档，左右滑后松手保存。长按后直接松手保持原状态。共桌可先上下选餐，只更新目标餐。历史餐也能补记。 | `testHomeLongPressEditsOneMealAndSurvivesRelaunch`、`testHomeFullnessScrubChangesAtEachStepAndKeepsTheChosenMeal`、`testAllThreeSavedCatsShareOneTableclothPosition` 覆盖首页的手势、数值和位置。变更相关路径时专项核对上下选另一餐、在历史补记后重启以及真机触感。 |
| 今天待补记可删除，补记后可分享和删除。昨天与更早的餐保留查看和补记，隐藏这两个入口。日期跨午夜后权限随日记分组刷新。 | `testOnlyCompletedMealsFromTodayOpenTheSystemShareSheet`、`testYesterdayAndEarlierMealsHaveNoShareOrDeleteActions`、`testJournalActionsFollowTheDisplayedCaptureDayAndExpireAtMidnight`。最后一项覆盖日期规则。跨午夜时已打开的预览和入口更新用专项核对。 |
| 左滑删除可撤销，恢复原餐和照片。再次删除后重启，该餐仍已删除。 | `testHomeLongPressEditsOneMealAndSurvivesRelaunch`、`testHistoryPersistsCaptureInOrderAndUpdatesTheSameMeal`、`testCompactPhotoAndOptionalMaskPersistAndDeleteTogether`。桶盖、退场和补位动效看原生关键帧。 |
| 今天已补记的餐可预览并调起系统分享，输出保留餐照，使用对应小猫、拍摄日期和餐别。 | `testOnlyCompletedMealsFromTodayOpenTheSystemShareSheet`、`testShareRequiresFullnessAndRendersCaptureDay`、`testShareClothRepeatsFourRowsWithoutDuplicatingTheSeam`。变更系统导出时专项核对实际交付文件。 |

## 历史回顾

| 场景与预期结果 | 现有自动断言与专项 |
| --- | --- |
| 今天顶部短拉回弹，过门槛进入并对齐最近历史日。连续浏览最近七个自然日。旧餐仍可通过月、年回顾。点击「回到今天」后，连续再进入时位置稳定。 | `testJournalGroupsAdjacentFullnessAndLimitsEarlierDays`、`testJournalGestureProgressAndHistoryDetent`、`testArchiveCyclesBothWaysAndOpensWeekRecords`、`testArchiveReopensAfterTappingBackToToday`。手动慢推、快滑回今天以及回跳检查见[再次下拉专项](tasks/T-048-history-reopening.md#修复与验收)。 |
| 点按和双向横滑可切换日、月、年。首次横滑确定方向，同向继续循环、反向退一档。短拖回弹，记录区左右滑保持当前视图。 | `testArchiveCyclesBothWaysAndOpensWeekRecords`、`testOrbitHandoffCyclesWithEitherFirstSwipeAndReturnsAfterShortDrag`、`testOrbitHandoffsMoveAllBodiesWithTheGestureAndReshapeTheTrackInPlace`、`testOrbitReleaseContinuesFromTheScrubbedFrameOrReturnsToTheSource`。跟手交接效果看[原生实装证据](tasks/T-044-orbit-handoffs.md#原生实装与验收)。 |
| 点按或横滑循环切回地球，恢复首次下拉的时间线及对齐位置，月份卡片退出。月视图点月份进入周记录，点日期打开所选日。双指捏合和张开逐级切换。 | `testReturningToEarthRestoresPulledHistoryTimeline`、`testArchiveCyclesBothWaysAndOpensWeekRecords`、`testArchivePinchesBetweenScales`。现有用例对周记录下钻检查餐记录出现，对双指手势检查部分档位。改动下钻时补核对所选日期、入口及返回目标。 [日视图专项](tasks/T-050-history-day-timeline.md) |
| 英文月、年图例额外下移 7 pt，天体原位，简繁中文保留原坐标，切回日视图后内容恢复原位置。 | `testEnglishHistoryLegendHasSevenPointsOfExtraSpacing`，小屏和新系统的验收见[英文图例任务](tasks/T-051-english-legend-spacing.md)。 |

## 设置、系统交互与界面

| 场景与预期结果 | 现有自动断言与专项 |
| --- | --- |
| 首页猫头进入设置，「完成」回原日记位置。外观、语言和触感开关重启后保留。简、繁、英的日记、隐私政策、帮助和更新日志随语言变化。 | `testAppLanguageLocalizesJournalAndOfflinePrivacy`、`testSettingsPreferencesPersistAndSupportFollowsLanguage`。日记滚动位置和猫头过渡按[设置专项](tasks/T-040-native-settings.md#验证)核对。 |
| 个性化锁定和已解锁态显示相应操作。购买或恢复后可用。预置图标切换后主屏幕与设置缩略图一致。 | `testPersonalizationLockedAndUnlockedControls`、`testStoreKitPurchasePersistsWholeStyleSetAndResetsIt`。实际恢复、失败反馈及备用图标使用本地 StoreKit 或[真机专项](tasks/T-040-native-settings.md#2026-12-04-iphone-试用)。 |
| 复制提示词成功有反馈。从相册或文件选择透明三联 PNG，明暗底预览后整组应用。不合格素材保留原样式。重启读回三档，恢复默认后去掉自定义样式。 | `testPersonalizationLockedAndUnlockedControls`、`testSatietySheetUsesOneScaleAndKeepsAllThreeStatesInOrder`、`testSatietySheetRejectsInvalidFilesAndMissingOrCrossingPanels`、`testStoreKitPurchasePersistsWholeStyleSetAndResetsIt`。系统选择器、明暗预览和应用后的日记与分享图按[设置专项](tasks/T-040-native-settings.md#验证)核对。 |
| 实拍时点击对焦，滑动调曝光，重拍恢复默认值。拍照并保存后，支持设备上的灵动岛可展开、双向换档、确认后收起并回写同一餐。 | `testPhysicalCameraTapFocusAndDragExposure`、`testPhysicalCameraAndLiveActivity` 需合适的 iPhone。`testIslandRespondsInBothDirectionsAndRejectsUnconfirmedSave` 也可在可测试灵动岛的 iOS 26 模拟器上运行。旧活动数据与循环轨道见 `testCarouselKeepsAnUnwrappedPositionAndLoadsOldActivities`。 |
| Expand a new meal immediately after returning Home. The first selection must stay visible without a second long press. Save directly or after a change. Verify the same meal once and preserve the confirmation animation. | `testIslandKeepsFirstSelectionOpenUntilSave`, `testIslandDirectSaveKeepsMealPhotoInPlace` and the delayed rapid taps in `testIslandRespondsInBothDirectionsAndRejectsUnconfirmedSave`. Check the [first refresh](prototypes/2026-12-20-EXP-003-first-island-update.md) on a Dynamic Island simulator and a separately signed phone trial. |
| In the expanded Dynamic Island and Notification Center, tap the center cat to save. Keep the header, photo and selected cat in place while the checkmark appears. Dismiss once and update the same meal. | `testIslandRespondsInBothDirectionsAndRejectsUnconfirmedSave` and `testNotificationCenterKeepsMealPhotoInPlaceOnSave` check the header, photo position, confirmation, dismissal and journal entry. Inspect [recorded frames](tasks/T-032-live-activity-response.md#save-confirmation) for transient movement or dimming before dismissal. |
| 受影响的画面在目标手机上文字完整、控件可点、内容对齐。设计中要求跟手或避免闪回的过程，观察开始、过渡和稳定后的画面。 | 针对改动选择小屏、长文案语言、明暗外观或大字号。可量测的位置、尺寸和可点击性用断言。裁切、遮挡、图片和瞬间残影用固定样本的原生截图或录屏关键帧和已验收画面对照。 |

## 选择环境与记录结果

- 常规模拟器回归跑共享 `FullTake` scheme。UI 用例使用隔离日记和固定样本。按改动加空日记、历史记录、重启或失败路径等具有代表性的起始状态。
- 改动手势或布局时优先补小屏及较新运行时。改动相机、系统选择器、购买、灵动岛或签名升级时，按对应行选择能验证该行为的设备和样本。核对最低版本兼容性时记录实际可用的运行时。
- 在任务记录写下用例、设备与系统、源码和构建配置、结果与证据。分别记录自动断言、截图或录屏核对、设备条件跳过以及待补场景。测试命令见[构建与运行](run.md#从命令行验证)。
