import XCTest

final class FullTakeUITests: XCTestCase {
    @MainActor
    func testAppLanguageLocalizesJournalAndOfflinePrivacy() {
        continueAfterFailure = false
        let languages = [
            ("en", "Log a Meal", "Privacy Policy", "Meal photos and records", "Breakfast, Pending"),
            ("zh-Hans", "记一餐", "隐私政策", "餐照和用餐记录", "早餐，待补记"),
            ("zh-Hant", "記一餐", "隱私權政策", "餐點照片和用餐記錄", "早餐，待補記"),
        ]
        for (language, record, privacy, heading, breakfast) in languages {
            let app = launch(seed: true, language: language)
            let recordButton = app.buttons["record-meal"]
            XCTAssertTrue(recordButton.waitForExistence(timeout: 5))
            XCTAssertEqual(recordButton.label, record)
            XCTAssertEqual(row(app, "breakfast").label, breakfast)
            app.buttons["open-settings"].tap()
            let privacyRow = app.buttons["settings-privacy"]
            XCTAssertTrue(privacyRow.waitForExistence(timeout: 5))
            XCTAssertEqual(privacyRow.label, privacy)
            privacyRow.tap()
            XCTAssertEqual(app.staticTexts["settings-title"].label, privacy)
            XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", heading)).firstMatch.exists)
            screenshot("Privacy-\(language)")
            app.terminate()
        }
    }

    @MainActor
    func testSettingsPreferencesPersistAndSupportFollowsLanguage() {
        continueAfterFailure = false
        let app = launch(seed: true)
        let open = app.buttons["open-settings"]
        open.tap()
        let done = app.buttons["settings-done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertLessThan(done.frame.height, app.frame.height / 4)
        done.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        screenshot("Settings-Light")

        let appearance = app.buttons["settings-appearance"]
        XCTAssertEqual(appearance.value as? String, "跟随系统")
        appearance.tap()
        XCTAssertEqual(appearance.value as? String, "浅色")
        appearance.tap()
        XCTAssertEqual(appearance.value as? String, "深色")
        screenshot("Settings-Dark")

        let haptics = app.switches["settings-haptics"]
        XCTAssertEqual(haptics.value as? String, "1")
        haptics.tap()
        XCTAssertEqual(haptics.value as? String, "0")
        app.buttons["settings-language-en"].tap()
        XCTAssertEqual(app.staticTexts["settings-title"].label, "Settings")
        XCTAssertEqual(appearance.value as? String, "Dark")

        app.buttons["settings-release-notes"].tap()
        let currentRelease = app.staticTexts["1.2 · New Meal Photo Styles"]
        let previousRelease = app.staticTexts["1.1 · Settings and Journal Improvements"]
        let firstRelease = app.staticTexts["1.0 · First Release"]
        XCTAssertTrue(currentRelease.exists)
        XCTAssertTrue(firstRelease.exists)
        XCTAssertTrue(previousRelease.exists)
        XCTAssertLessThan(currentRelease.frame.minY, previousRelease.frame.minY)
        XCTAssertLessThan(previousRelease.frame.minY, firstRelease.frame.minY)
        screenshot("Settings-ReleaseNotes")
        app.buttons["settings-back"].tap()
        app.buttons["settings-help"].tap()
        XCTAssertTrue(app.staticTexts["How do I log a meal?"].exists)
        app.buttons["settings-back"].tap()
        done.tap()
        XCTAssertTrue(app.buttons["record-meal"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["record-meal"].label, "Log a Meal")
        XCTAssertEqual(row(app, "breakfast").label, "Breakfast, Pending")

        app.terminate()
        app.launch()
        app.buttons["open-settings"].tap()
        XCTAssertTrue(appearance.waitForExistence(timeout: 5))
        XCTAssertEqual(appearance.value as? String, "Dark")
        XCTAssertEqual(haptics.value as? String, "0")
        app.buttons["settings-language-zh-Hant"].tap()
        XCTAssertEqual(app.staticTexts["settings-title"].label, "設定")
        app.buttons["settings-release-notes"].tap()
        XCTAssertTrue(app.staticTexts["1.2 · 餐照新樣式"].exists)
        XCTAssertTrue(app.staticTexts["1.1 · 設定與日記改進"].exists)
        XCTAssertTrue(app.staticTexts["1.0 · 首個版本"].exists)
    }

    @MainActor
    func testPersonalizationLockedAndUnlockedControls() {
        let locked = launch(seed: false)
        locked.buttons["open-settings"].tap()
        locked.buttons["settings-personalization"].tap()
        XCTAssertTrue(locked.buttons["settings-unlock"].waitForExistence(timeout: 8))
        XCTAssertFalse(locked.buttons["settings-import"].isEnabled)
        XCTAssertFalse(locked.buttons["settings-icon-crayon"].isEnabled)
        screenshot("Settings-PersonalizationLocked")
        locked.terminate()

        let app = launch(seed: false, purchased: true)
        app.buttons["open-settings"].tap()
        app.buttons["settings-personalization"].tap()
        let importButton = app.buttons["settings-import"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 5))
        XCTAssertTrue(importButton.isEnabled)
        XCTAssertTrue(app.buttons["settings-icon-crayon"].isEnabled)
        screenshot("Settings-Personalization")
        app.buttons["settings-copy"].tap()
        XCTAssertEqual(app.staticTexts["settings-toast"].label, "提示词已复制")
        app.buttons["settings-reset"].tap()
        XCTAssertEqual(app.staticTexts["settings-toast"].label, "已恢复默认样式")
        importButton.tap()
        XCTAssertTrue(app.buttons["从照片选择"].exists)
        XCTAssertTrue(app.buttons["从文件选择"].exists)
    }

    @MainActor
    func testAllThreeSavedCatsShareOneTableclothPosition() {
        continueAfterFailure = false
        let app = launch(seed: true)
        let breakfast = row(app, "breakfast")
        let lunch = row(app, "lunch")
        XCTAssertTrue(breakfast.waitForExistence(timeout: 5))

        scrubFullness(app.buttons["修改饱腹感，午餐，刚刚好"], by: -48)
        XCTAssertTrue(lunch.label.contains("很撑"))

        scrubFullness(paw(app, kind: "早餐"), by: -48)
        let justRight = app.buttons["修改饱腹感，早餐，刚刚好"]
        XCTAssertTrue(justRight.waitForExistence(timeout: 5))
        let catFrame = justRight.frame
        screenshot("桌布-刚刚好")

        scrubFullness(justRight, by: 48)
        let hungry = app.buttons["修改饱腹感，早餐，还饿"]
        XCTAssertTrue(hungry.waitForExistence(timeout: 5))
        XCTAssertEqual(hungry.frame, catFrame)
        screenshot("桌布-还饿")

        scrubFullness(app.buttons["修改饱腹感，午餐，很撑"], by: 48)
        XCTAssertTrue(lunch.label.contains("刚刚好"))
        scrubFullness(hungry, by: 48)
        let tooFull = app.buttons["修改饱腹感，早餐，很撑"]
        XCTAssertTrue(tooFull.waitForExistence(timeout: 5))
        XCTAssertEqual(tooFull.frame, catFrame)
        screenshot("桌布-很撑")
    }

    @MainActor
    func testHomeLongPressEditsOneMealAndSurvivesRelaunch() {
        continueAfterFailure = false
        let app = launch(seed: true)
        let breakfast = row(app, "breakfast")
        let lunch = row(app, "lunch")
        let dinner = row(app, "dinner")
        let paw = paw(app, kind: "早餐")

        XCTAssertTrue(breakfast.waitForExistence(timeout: 5))
        XCTAssertTrue(breakfast.label.contains("待补记"))
        XCTAssertLessThan(breakfast.frame.minY, lunch.frame.minY)
        XCTAssertLessThan(lunch.frame.minY, dinner.frame.minY)
        breakfast.tap()
        paw.tap()
        paw.press(forDuration: 0.55)
        XCTAssertTrue(breakfast.label.contains("待补记"))
        XCTAssertFalse(app.navigationBars.firstMatch.exists)

        scrubFullness(paw, by: 48)
        XCTAssertTrue(breakfast.label.contains("很撑"))
        let breakfastCat = app.buttons["修改饱腹感，早餐，很撑"]
        XCTAssertTrue(breakfastCat.waitForExistence(timeout: 5))
        scrubFullness(breakfastCat, by: 48)
        XCTAssertTrue(breakfast.label.contains("刚刚好"))

        let sharedCat = app.buttons["修改饱腹感，共桌，刚刚好"]
        XCTAssertTrue(sharedCat.waitForExistence(timeout: 5))
        scrubFullness(sharedCat, by: -48)
        XCTAssertTrue(breakfast.label.contains("刚刚好"))
        XCTAssertTrue(lunch.label.contains("很撑"))
        screenshot("长按共桌猫咪滑动后仅更新午餐")

        horizontalDrag(lunch, from: 0.73, to: 0.54)
        XCTAssertTrue(app.buttons["delete-meal"].waitForExistence(timeout: 5))
        screenshot("垃圾桶半开")
        horizontalDrag(lunch, from: 0.80, to: 0.48)
        let undo = app.buttons["undo-meal-deletion"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertTrue(lunch.waitForNonExistence(timeout: 5))
        screenshot("删除收尾与撤销")
        undo.tap()
        XCTAssertTrue(lunch.waitForExistence(timeout: 5))
        XCTAssertTrue(lunch.label.contains("很撑"))
        horizontalDrag(lunch, from: 0.73, to: 0.54)
        app.buttons["delete-meal"].tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertTrue(lunch.waitForNonExistence(timeout: 5))
        app.terminate()
        app.launch()

        XCTAssertFalse(row(app, "lunch").exists)
        XCTAssertTrue(breakfast.waitForExistence(timeout: 5))
        XCTAssertTrue(breakfast.label.contains("刚刚好"))
    }

    @MainActor
    func testOnlyCompletedMealsFromTodayOpenTheSystemShareSheet() {
        continueAfterFailure = false
        let app = launch(seed: true)
        let lunch = row(app, "lunch")
        XCTAssertTrue(lunch.waitForExistence(timeout: 5))
        revealShare(app, row: lunch)
        screenshot("今天已补记-合成图预览")
        openShareSheet(app)
        screenshot("今天已补记-系统分享")
        app.buttons["header.closeButton"].tap()

        let breakfast = row(app, "breakfast")
        horizontalDrag(breakfast, from: 0.21, to: 0.71)
        XCTAssertFalse(app.buttons["preview-share"].exists)
        XCTAssertFalse(app.buttons["share-meal"].exists)
        horizontalDrag(breakfast, from: 0.74, to: 0.54)
        let delete = app.buttons["delete-meal"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        screenshot("今天待补记-仅显示删除")
        delete.tap()
        let undo = app.buttons["undo-meal-deletion"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertTrue(breakfast.waitForNonExistence(timeout: 5))
        undo.tap()
        XCTAssertTrue(breakfast.waitForExistence(timeout: 5))
        XCTAssertTrue(breakfast.label.contains("待补记"))

        scrubFullness(paw(app, kind: "早餐"), by: -48)
        XCTAssertTrue(breakfast.label.contains("刚刚好"))
        revealShare(app, row: breakfast)
        openShareSheet(app)
        app.buttons["header.closeButton"].tap()
        XCTAssertTrue(app.buttons["record-meal"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEnglishHistoryLegendHasSevenPointsOfExtraSpacing() {
        continueAfterFailure = false
        let languages = [
            ("en", "Yesterday", "Still hungry", "Stuffed", 7.0),
            ("zh-Hans", "昨天", "还饿", "很撑", 0.0),
            ("zh-Hant", "昨天", "還餓", "很撐", 0.0),
        ]
        for (language, yesterdayLabel, hungryLabel, fullLabel, offset) in languages {
            let app = launch(seed: true, archive: true, language: language)
            let timeline = app.scrollViews["meal-timeline"]
            let orbit = app.buttons["journal-orbit"]
            let legend = app.staticTexts.containing(NSPredicate(
                format: "label CONTAINS %@ AND label CONTAINS %@", hungryLabel, fullLabel
            )).firstMatch
            XCTAssertTrue(app.buttons["record-meal"].waitForExistence(timeout: 5))
            pullHistory(timeline, by: 190)
            XCTAssertTrue(app.staticTexts[yesterdayLabel].waitForExistence(timeout: 3))
            let orbitTop = orbit.frame.minY
            let dayContentTop = timeline.frame.minY
            XCTAssertFalse(legend.exists)

            for stage in ["Month", "Year"] {
                orbit.tap()
                XCTAssertTrue(legend.waitForExistence(timeout: 3))
                screenshot("Legend-\(language)-\(stage)")
                XCTAssertEqual(orbit.frame.minY, orbitTop, accuracy: 0.5)
                XCTAssertEqual(legend.frame.minY - orbitTop, 44 + offset, accuracy: 0.5)
                XCTAssertEqual(timeline.frame.minY - dayContentTop, offset == 0 ? 0 : 6, accuracy: 0.5)
            }

            orbit.tap()
            XCTAssertTrue(app.staticTexts[yesterdayLabel].waitForExistence(timeout: 3))
            XCTAssertEqual(timeline.frame.minY, dayContentTop, accuracy: 0.5)
            XCTAssertFalse(legend.exists)
            app.terminate()
        }
    }

    @MainActor
    func testArchiveCyclesBothWaysAndOpensWeekRecords() {
        continueAfterFailure = false
        let app = launch(seed: true, archive: true)
        let orbit = app.buttons["journal-orbit"]
        XCTAssertTrue(row(app, "dinner").waitForExistence(timeout: 5))
        XCTAssertFalse(orbit.exists)
        XCTAssertTrue(app.staticTexts["今天"].isHittable)
        XCTAssertFalse(app.staticTexts["昨天"].isHittable)
        let timeline = app.scrollViews["meal-timeline"]
        let todayTop = app.staticTexts["今天"].frame.minY
        pullHistory(timeline, by: 64, velocity: .fast)
        XCTAssertFalse(app.staticTexts["历史回顾"].exists)
        XCTAssertFalse(app.staticTexts["昨天"].isHittable)
        XCTAssertEqual(app.staticTexts["今天"].frame.minY, todayTop, accuracy: 2)
        pullHistory(timeline, by: 190)
        XCTAssertTrue(orbit.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["昨天"].isHittable)
        XCTAssertEqual(app.staticTexts["昨天"].frame.minY, timeline.frame.minY, accuracy: 2)
        screenshot("越过门槛松手后显示昨天")
        timeline.swipeDown()
        XCTAssertEqual(orbit.value as? String, "日视图")
        let yesterdayMeal = app.descendants(matching: .any)["meal-2026.11.27-lunch"]
        let earlierMeal = app.descendants(matching: .any)["meal-2026.11.24-lunch"]
        XCTAssertTrue(earlierMeal.waitForExistence(timeout: 5))
        XCTAssertEqual(earlierMeal.frame.minX, yesterdayMeal.frame.minX, accuracy: 2)
        XCTAssertEqual(earlierMeal.frame.width, yesterdayMeal.frame.width, accuracy: 2)
        XCTAssertEqual(earlierMeal.frame.height, yesterdayMeal.frame.height, accuracy: 2)
        screenshot("历史日视图")
        let dateSpace = timeline.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(
            dx: timeline.frame.width * 0.74, dy: earlierMeal.frame.minY - timeline.frame.minY - 24
        ))
        XCTAssertGreaterThan(dateSpace.screenPoint.y, timeline.frame.minY)
        dateSpace.press(forDuration: 0.12, thenDragTo: dateSpace.withOffset(CGVector(dx: -94, dy: 0)))
        XCTAssertEqual(orbit.value as? String, "日视图")
        orbit.swipeLeft()
        XCTAssertEqual(orbit.value as? String, "月视图")
        screenshot("历史月视图")
        let blank = app.coordinate(withNormalizedOffset: CGVector(dx: 0.74, dy: 0.76))
        blank.press(forDuration: 0.12, thenDragTo: blank.withOffset(CGVector(dx: -94, dy: 0)))
        XCTAssertEqual(orbit.value as? String, "月视图")
        blank.press(forDuration: 0.12, thenDragTo: blank.withOffset(CGVector(dx: 78, dy: 0)))
        XCTAssertEqual(orbit.value as? String, "月视图")
        orbit.swipeLeft()
        XCTAssertEqual(orbit.value as? String, "年视图")
        screenshot("历史年视图")
        orbit.swipeLeft()
        XCTAssertEqual(orbit.value as? String, "日视图")
        orbit.swipeRight()
        XCTAssertEqual(orbit.value as? String, "年视图")
        orbit.swipeRight()
        XCTAssertEqual(orbit.value as? String, "月视图")

        let month = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "archive-month-")).firstMatch
        XCTAssertTrue(month.waitForExistence(timeout: 5))
        month.tap()
        XCTAssertTrue(app.buttons["archive-back-to-months"].waitForExistence(timeout: 5))
        screenshot("月内周记录")
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "archive-day-")).firstMatch.tap()
        XCTAssertEqual(orbit.value as? String, "日视图")
        let archivedMeal = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "meal-2026.")
        ).firstMatch
        XCTAssertTrue(archivedMeal.waitForExistence(timeout: 3))
        XCTAssertFalse(month.exists)
        app.buttons["back-to-today"].tap()
        XCTAssertTrue(app.buttons["record-meal"].waitForExistence(timeout: 5))
        XCTAssertFalse(orbit.exists)
        XCTAssertEqual(app.staticTexts["今天"].frame.minY, todayTop, accuracy: 2)
    }

    @MainActor
    func testArchiveReopensAfterTappingBackToToday() {
        continueAfterFailure = false
        let app = launch(seed: true, archive: true)
        let timeline = app.scrollViews["meal-timeline"]
        let today = app.staticTexts["今天"]
        let yesterday = app.staticTexts["昨天"]
        let back = app.buttons["back-to-today"]
        let record = app.buttons["record-meal"]
        XCTAssertTrue(today.waitForExistence(timeout: 5))
        let todayTop = today.frame.minY

        for attempt in 1...4 {
            let start = timeline.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.36))
            start.press(forDuration: 0.04, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 190)),
                        withVelocity: .fast, thenHoldForDuration: 0)
            XCTAssertTrue(back.waitForExistence(timeout: 3), "Opening attempt \(attempt) closed before showing history")
            XCTAssertTrue(yesterday.isHittable, "Opening attempt \(attempt) did not bring yesterday into view")
            XCTAssertEqual(yesterday.frame.minY, timeline.frame.minY, accuracy: 2)
            if attempt == 2 {
                screenshot("第二次下拉对齐历史")
                let orbit = app.buttons["journal-orbit"]
                orbit.swipeLeft()
                XCTAssertEqual(orbit.value as? String, "月视图")
            }
            back.tap()
            XCTAssertTrue(record.waitForExistence(timeout: 3))
            XCTAssertEqual(today.frame.minY, todayTop, accuracy: 2)
            XCTAssertFalse(yesterday.isHittable)
            if attempt == 3 { screenshot("点回到今天后的起始位置") }
        }
    }

    @MainActor
    func testReturningToEarthRestoresPulledHistoryTimeline() {
        continueAfterFailure = false
        let app = launch(seed: true, archive: true)
        let timeline = app.scrollViews["meal-timeline"]
        let orbit = app.buttons["journal-orbit"]
        let yesterday = app.staticTexts["昨天"]
        let today = app.staticTexts["今天"]
        let monthCard = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "archive-month-")).firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 5))
        pullHistory(timeline, by: 190)
        XCTAssertTrue(yesterday.waitForExistence(timeout: 3))
        XCTAssertEqual(yesterday.frame.minY, timeline.frame.minY, accuracy: 2)
        let originalDayTop = yesterday.frame.minY
        screenshot("01-下拉打开日时间线")

        for useTap in [true, false] {
            for title in ["月视图", "年视图", "日视图"] {
                if useTap { orbit.tap() } else { orbit.swipeLeft() }
                XCTAssertEqual(orbit.value as? String, title)
                if title == "月视图" { XCTAssertTrue(monthCard.waitForExistence(timeout: 3)) }
            }
            XCTAssertTrue(yesterday.waitForExistence(timeout: 3))
            XCTAssertTrue(today.exists)
            XCTAssertEqual(yesterday.frame.minY, originalDayTop, accuracy: 2)
            XCTAssertFalse(monthCard.exists)
            screenshot(useTap ? "02-点按切回日时间线" : "03-横滑切回日时间线")
        }
    }

    @MainActor
    func testOrbitHandoffCyclesWithEitherFirstSwipeAndReturnsAfterShortDrag() {
        continueAfterFailure = false
        let app = launch(seed: true, archive: true)
        let timeline = app.scrollViews["meal-timeline"]
        XCTAssertTrue(app.staticTexts["今天"].waitForExistence(timeout: 5))
        let orbit = app.buttons["journal-orbit"]

        for direction: CGFloat in [1, -1] {
            pullHistory(timeline, by: 190)
            XCTAssertTrue(orbit.waitForExistence(timeout: 5))
            XCTAssertEqual(orbit.value as? String, "日视图")
            let start = orbit.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.06, thenDragTo: start.withOffset(CGVector(dx: direction * 19, dy: 0)),
                        withVelocity: .slow, thenHoldForDuration: 0.30)
            XCTAssertEqual(orbit.value as? String, "日视图")

            for title in ["月视图", "年视图", "日视图"] {
                start.press(forDuration: 0.06, thenDragTo: start.withOffset(CGVector(dx: direction * 57, dy: 0)),
                            withVelocity: .slow, thenHoldForDuration: 0.36)
                XCTAssertEqual(orbit.value as? String, title)
                screenshot("天体收放-\(direction > 0 ? "右" : "左")滑-\(title)")
            }
            for title in ["年视图", "月视图", "日视图"] {
                start.press(forDuration: 0.06, thenDragTo: start.withOffset(CGVector(dx: -direction * 57, dy: 0)),
                            withVelocity: .slow, thenHoldForDuration: 0.25)
                XCTAssertEqual(orbit.value as? String, title)
            }
            app.buttons["back-to-today"].tap()
            XCTAssertTrue(app.buttons["record-meal"].waitForExistence(timeout: 5))
            XCTAssertFalse(orbit.exists)
        }
    }

    @MainActor
    func testYesterdayAndEarlierMealsHaveNoShareOrDeleteActions() {
        continueAfterFailure = false
        let app = launch(seed: true, archive: true)
        let timeline = app.scrollViews["meal-timeline"]
        XCTAssertTrue(app.staticTexts["今天"].waitForExistence(timeout: 5))
        pullHistory(timeline, by: 190)
        let orbit = app.buttons["journal-orbit"]
        XCTAssertTrue(orbit.waitForExistence(timeout: 5))
        assertMealHasNoSwipeActions(app, meal: app.descendants(matching: .any)["meal-2026.11.27-lunch"])
        screenshot("昨天-无分享或删除")
        timeline.swipeDown()
        let meal = app.descendants(matching: .any)["meal-2026.11.24-lunch"]
        XCTAssertTrue(meal.waitForExistence(timeout: 5))
        XCTAssertTrue(meal.isHittable)
        let photo = meal.coordinate(withNormalizedOffset: CGVector(dx: 0.36, dy: 0.5))
        photo.tap()
        XCTAssertFalse(app.navigationBars.firstMatch.exists)
        photo.press(forDuration: 0.7)
        XCTAssertFalse(app.buttons["分享这餐"].exists)
        XCTAssertEqual(orbit.value as? String, "日视图")
        XCTAssertFalse(app.buttons["archive-meal-actions"].exists)
        assertMealHasNoSwipeActions(app, meal: meal)
        screenshot("更早日期-无分享或删除")

        orbit.swipeLeft()
        let months = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "archive-month-"))
        XCTAssertTrue(months.firstMatch.waitForExistence(timeout: 5))
        months.element(boundBy: months.count - 1).tap()
        let days = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "archive-day-"))
        XCTAssertTrue(days.firstMatch.waitForExistence(timeout: 5))
        days.element(boundBy: days.count - 1).tap()
        let todayLunch = row(app, "lunch")
        XCTAssertTrue(todayLunch.waitForExistence(timeout: 5))
        if todayLunch.frame.midY > timeline.frame.maxY - 12 { timeline.swipeUp() }
        XCTAssertTrue(todayLunch.isHittable)
        revealShare(app, row: todayLunch)
        app.buttons["关闭分享预览"].tap()
    }

    @MainActor
    func testArchivePinchesBetweenScales() {
        continueAfterFailure = false
        let app = launch(seed: true, archive: true)
        let orbit = app.buttons["journal-orbit"]
        let timeline = app.scrollViews["meal-timeline"]
        XCTAssertTrue(app.staticTexts["今天"].waitForExistence(timeout: 5))
        pullHistory(timeline, by: 190)
        XCTAssertTrue(orbit.waitForExistence(timeout: 5))
        timeline.pinch(withScale: 0.55, velocity: -1)
        XCTAssertEqual(orbit.value as? String, "月视图")
        timeline.pinch(withScale: 0.55, velocity: -1)
        XCTAssertEqual(orbit.value as? String, "年视图")
        timeline.pinch(withScale: 1.55, velocity: 1)
        XCTAssertEqual(orbit.value as? String, "月视图")
    }

    @MainActor
    func testEmptyHistoryAndCameraEntry() {
        continueAfterFailure = false
        let app = launch(seed: false)
        let emptyDiary = app.staticTexts["empty-diary"]
        let recordButton = app.buttons["record-meal"]
        XCTAssertTrue(emptyDiary.exists)
        XCTAssertEqual(emptyDiary.label, "还没有用餐记录")
        XCTAssertFalse(app.staticTexts["FullTake"].exists)
        XCTAssertEqual(recordButton.label, "记一餐")
        screenshot("00-空日记首页")

        app.buttons["open-settings"].tap()
        let privacyRow = app.buttons["settings-privacy"]
        XCTAssertTrue(privacyRow.waitForExistence(timeout: 5))
        privacyRow.tap()
        XCTAssertEqual(app.staticTexts["settings-title"].label, "隐私政策")
        let policy = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "餐照和用餐记录")).firstMatch
        XCTAssertTrue(policy.exists)
        app.buttons["settings-back"].tap()
        app.buttons["settings-done"].tap()
        let returned = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: recordButton)
        XCTAssertEqual(XCTWaiter.wait(for: [returned], timeout: 4), .completed)

        recordButton.tap()
        #if targetEnvironment(simulator)
        XCTAssertTrue(app.staticTexts["当前设备无法使用相机"].waitForExistence(timeout: 5))
        #else
        allowCameraIfNeeded(on: XCUIApplication(bundleIdentifier: "com.apple.springboard"))
        XCTAssertTrue(app.buttons["拍摄"].waitForExistence(timeout: 10))
        #endif
        let album = app.buttons["从相册导入"]
        XCTAssertTrue(album.isHittable)
        album.tap()
        let cancelPicker = app.buttons.matching(NSPredicate(
            format: "identifier == %@ OR label IN %@", "Cancel", ["Cancel", "取消"]
        )).firstMatch
        XCTAssertTrue(cancelPicker.waitForExistence(timeout: 8))
        cancelPicker.tap()
        XCTAssertTrue(cancelPicker.waitForNonExistence(timeout: 5))
        app.buttons["关闭相机"].tap()
        XCTAssertTrue(emptyDiary.waitForExistence(timeout: 5))
    }

    @MainActor
    func testCaptureReviewRetakesAndSavesBothResults() {
        continueAfterFailure = false
        for (fixture, heading) in [("plated", "装盘"), ("original", "手账相纸")] {
            let app = launch(seed: false, cameraFixture: fixture)
            let record = app.buttons["record-meal"]
            let shutter = app.buttons["拍摄"]
            let retake = app.buttons["重拍"]
            let confirm = enabledPhotoSaveButton(in: app)
            let pending = app.descendants(matching: .any).matching(NSPredicate(
                format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "meal-", "待补记"
            ))

            record.tap()
            XCTAssertTrue(shutter.waitForExistence(timeout: 5))
            let album = app.buttons["从相册导入"]
            XCTAssertTrue(album.isHittable)
            XCTAssertLessThan(album.frame.maxX, shutter.frame.minX)
            XCTAssertEqual(album.frame.midY, shutter.frame.midY, accuracy: 1)
            if fixture == "plated" { screenshot("快门旁的相册入口") }
            XCTAssertTrue(app.staticTexts["退一点拍，把整餐和配菜都拍进去。"].exists)
            shutter.tap()
            XCTAssertTrue(app.staticTexts[heading].waitForExistence(timeout: 8))
            XCTAssertTrue(retake.isHittable)
            XCTAssertTrue(confirm.isHittable)
            XCTAssertEqual(retake.frame.width, 52, accuracy: 1)
            XCTAssertEqual(confirm.frame.height, 52, accuracy: 1)
            XCTAssertLessThan(retake.frame.midX, confirm.frame.midX)
            screenshot("餐照确认-\(fixture)")

            retake.tap()
            XCTAssertTrue(shutter.waitForExistence(timeout: 5))
            app.buttons["关闭相机"].tap()
            XCTAssertTrue(app.staticTexts["empty-diary"].waitForExistence(timeout: 5))

            record.tap()
            XCTAssertTrue(shutter.waitForExistence(timeout: 5))
            shutter.tap()
            XCTAssertTrue(confirm.waitForExistence(timeout: 8))
            let platedPage = app.buttons["photo-page-plated"]
            let originalPage = app.buttons["photo-page-original"]
            XCTAssertTrue(app.staticTexts[heading].exists)
            let pager = app.descendants(matching: .any)["meal-photo-pager"].firstMatch
            XCTAssertTrue(pager.waitForExistence(timeout: 3))
            let start = pager.coordinate(withNormalizedOffset: CGVector(dx: 0.84, dy: 0.5))
            let end = pager.coordinate(withNormalizedOffset: CGVector(dx: 0.16, dy: 0.5))
            let suggestion = fixture == "plated" ? platedPage : app.buttons["photo-page-paper"]
            XCTAssertTrue(suggestion.isSelected)
            XCTAssertTrue(originalPage.exists)
            start.press(forDuration: 0.08, thenDragTo: end)
            XCTAssertTrue(app.staticTexts["原图"].waitForExistence(timeout: 5))
            XCTAssertTrue(originalPage.isSelected)
            screenshot("横滑选原图-\(fixture)")
            confirm.tap()
            XCTAssertTrue(pending.firstMatch.waitForExistence(timeout: 5))
            XCTAssertEqual(pending.count, 1)
            XCTAssertEqual(pending.firstMatch.value as? String, "原图")
            screenshot("首页矩形原图-\(fixture)")

            app.terminate()
            app.launch()
            XCTAssertTrue(pending.firstMatch.waitForExistence(timeout: 5))
            XCTAssertEqual(pending.count, 1)
            XCTAssertEqual(pending.firstMatch.value as? String, "原图")
            pending.firstMatch.tap()
            XCTAssertFalse(app.navigationBars.firstMatch.exists)
            pending.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.34, dy: 0.5)).press(forDuration: 0.7)
            XCTAssertFalse(app.navigationBars.firstMatch.exists)
            XCTAssertFalse(originalPage.exists)
            XCTAssertEqual(pending.firstMatch.value as? String, "原图")
            horizontalDrag(pending.firstMatch, from: 0.22, to: 0.69)
            XCTAssertFalse(app.buttons["preview-share"].exists)
            XCTAssertFalse(app.buttons["share-meal"].exists)
            horizontalDrag(pending.firstMatch, from: 0.74, to: 0.54)
            XCTAssertTrue(app.buttons["delete-meal"].waitForExistence(timeout: 5))
            app.terminate()
        }
    }

    @MainActor
    func testJournalFinishesPersistAfterSwitchingBackFromOriginal() {
        continueAfterFailure = false
        for (fixture, page, title) in [("original", "paper", "手账相纸"), ("porcelain", "porcelain", "青花碗")] {
            let app = launch(seed: false, cameraFixture: fixture)
            app.buttons["record-meal"].tap()
            let shutter = app.buttons["拍摄"]
            XCTAssertTrue(shutter.waitForExistence(timeout: 5))
            shutter.tap()
            let suggestion = app.buttons["photo-page-\(page)"]
            XCTAssertTrue(suggestion.waitForExistence(timeout: 8))
            XCTAssertTrue(suggestion.isSelected)
            app.buttons["photo-page-original"].tap()
            XCTAssertTrue(app.staticTexts["原图"].waitForExistence(timeout: 5))
            suggestion.tap()
            XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5))
            screenshot("Review-\(page)")
            enabledPhotoSaveButton(in: app).tap()
            let meal = app.descendants(matching: .any).matching(NSPredicate(
                format: "identifier BEGINSWITH %@ AND value == %@", "meal-", title
            )).firstMatch
            XCTAssertTrue(meal.waitForExistence(timeout: 5))
            app.terminate()
            app.launch()
            XCTAssertTrue(meal.waitForExistence(timeout: 5))
            screenshot("Journal-\(page)")
            app.terminate()
        }
    }

    @MainActor
    func testPhotoReviewAllowsRetakeWhileProcessing() {
        continueAfterFailure = false
        let app = launch(seed: false, cameraFixture: "plated", delayCameraReview: true)
        let shutter = app.buttons["拍摄"]
        let retake = app.buttons["重拍"]
        let confirm = app.buttons["确认保存"]
        let readyToSave = enabledPhotoSaveButton(in: app)

        app.buttons["record-meal"].tap()
        XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        shutter.tap()
        XCTAssertTrue(retake.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["正在处理餐照…"].exists)
        XCTAssertFalse(app.buttons["photo-page-plated"].exists)
        XCTAssertFalse(app.buttons["photo-page-original"].exists)
        XCTAssertFalse(confirm.isEnabled)
        screenshot("处理期间已显示餐照和重拍")
        retake.tap()

        XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        shutter.tap()
        XCTAssertTrue(retake.waitForExistence(timeout: 3))
        XCTAssertFalse(confirm.isEnabled)
        XCTAssertTrue(readyToSave.waitForExistence(timeout: 12))
        XCTAssertTrue(app.staticTexts["装盘"].exists)
        readyToSave.tap()
        XCTAssertTrue(app.buttons["record-meal"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "饭后补记，")).count, 1)
    }

    @MainActor
    func testSavingFirstMealTodayKeepsYesterdayAboveTheViewport() {
        continueAfterFailure = false
        #if targetEnvironment(simulator)
        let app = launch(seed: false, cameraFixture: "original", yesterdayOnly: true)
        #else
        let app = launch(seed: false, yesterdayOnly: true)
        #endif
        let timeline = app.scrollViews["meal-timeline"]
        let today = app.staticTexts["今天"]
        let yesterday = app.staticTexts["昨天"]
        let record = app.buttons["record-meal"]
        XCTAssertTrue(today.waitForExistence(timeout: 5))
        XCTAssertTrue(today.isHittable)
        XCTAssertFalse(yesterday.isHittable)
        let todayTop = today.frame.minY

        record.tap()
        #if !targetEnvironment(simulator)
        allowCameraIfNeeded(on: XCUIApplication(bundleIdentifier: "com.apple.springboard"))
        #endif
        let shutter = app.buttons["拍摄"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        let confirm = enabledPhotoSaveButton(in: app)
        XCTAssertTrue(confirm.waitForExistence(timeout: 20))
        confirm.tap()
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        XCTAssertTrue(today.isHittable)
        XCTAssertEqual(today.frame.minY, todayTop, accuracy: 2)
        XCTAssertFalse(yesterday.isHittable)
        let pending = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "meal-", "待补记"
        )).firstMatch
        XCTAssertTrue(pending.isHittable)
        XCTAssertLessThan(pending.frame.maxY, timeline.frame.midY)
        screenshot("拍照返回今天，昨天位于取景范围外")

        pullHistory(timeline, by: 190)
        XCTAssertTrue(yesterday.waitForExistence(timeout: 5))
        XCTAssertTrue(yesterday.isHittable)
        let push = timeline.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.62))
        let distanceToToday = today.frame.minY - timeline.frame.minY + 26
        push.press(forDuration: 0.08, thenDragTo: push.withOffset(CGVector(dx: 0, dy: -distanceToToday)),
                   withVelocity: .slow, thenHoldForDuration: 0.36)
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        XCTAssertFalse(yesterday.isHittable)
        XCTAssertEqual(today.frame.minY, todayTop, accuracy: 2)

        pullHistory(timeline, by: 190)
        XCTAssertTrue(yesterday.waitForExistence(timeout: 5))
        timeline.swipeUp(velocity: .fast)
        XCTAssertTrue(record.waitForExistence(timeout: 5))
        XCTAssertFalse(yesterday.isHittable)
        XCTAssertEqual(today.frame.minY, todayTop, accuracy: 2)

        #if !targetEnvironment(simulator)
        let capturedPaw = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "paw-")).firstMatch
        scrubFullness(capturedPaw, by: -48)
        XCTAssertTrue(pending.waitForNonExistence(timeout: 5))
        #endif
    }

    @MainActor
    func testPhysicalCameraTapFocusAndDragExposure() throws {
        #if targetEnvironment(simulator)
        throw XCTSkip("需要 iPhone 真机相机。")
        #else
        continueAfterFailure = false
        let app = launch(seed: false)
        let viewfinder = app.buttons["取景画面"]
        let exposure = app.descendants(matching: .any)["曝光补偿"]
        let shutter = app.buttons["拍摄"]
        let retake = app.buttons["重拍"]
        let confirm = enabledPhotoSaveButton(in: app)
        app.buttons["record-meal"].tap()
        allowCameraIfNeeded(on: XCUIApplication(bundleIdentifier: "com.apple.springboard"))
        XCTAssertTrue(viewfinder.waitForExistence(timeout: 10))
        XCTAssertFalse(exposure.exists)

        let firstSubject = viewfinder.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.48))
        firstSubject.tap()
        XCTAssertTrue(exposure.waitForExistence(timeout: 5))
        XCTAssertEqual(exposure.value as? String, "0.0")
        XCTAssertGreaterThan(exposure.frame.midX, firstSubject.screenPoint.x)

        func dragExposure(by distance: CGFloat) {
            let sun = exposure.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            sun.press(forDuration: 0.1, thenDragTo: sun.withOffset(CGVector(dx: 0, dy: distance)))
        }

        dragExposure(by: -145)
        XCTAssertEqual(exposure.value as? String, "3.0")
        screenshot("曝光调亮")
        dragExposure(by: 260)
        XCTAssertEqual(exposure.value as? String, "-3.0")
        screenshot("曝光调暗")

        let nextSubject = viewfinder.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.54))
        nextSubject.tap()
        XCTAssertEqual(exposure.value as? String, "-3.0")
        XCTAssertLessThan(exposure.frame.midX, nextSubject.screenPoint.x)
        firstSubject.tap()
        shutter.tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 20))
        screenshot("实拍调暗")

        retake.tap()
        XCTAssertTrue(viewfinder.waitForExistence(timeout: 10))
        XCTAssertFalse(exposure.exists)
        firstSubject.tap()
        XCTAssertTrue(exposure.waitForExistence(timeout: 5))
        XCTAssertEqual(exposure.value as? String, "0.0")
        dragExposure(by: -145)
        shutter.tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 20))
        screenshot("实拍调亮")
        #endif
    }

    @MainActor
    private func openMealIsland(delayUpdate: Bool) throws -> (XCUIApplication, XCUIApplication, XCUIElement) {
        #if targetEnvironment(simulator)
        guard #available(iOS 26.0, *) else { throw XCTSkip("需要可测试灵动岛的 iOS 模拟器。") }
        #endif
        let (app, springboard) = startMealActivity(delayIslandUpdate: delayUpdate)
        let compact = springboard.descendants(matching: .any).matching(NSPredicate(
            format: "label IN %@", ["待补记", "待補記", "Pending", "测速补记", "测速餐照"]
        )).firstMatch
        if compact.waitForExistence(timeout: 4), compact.isHittable {
            compact.press(forDuration: 0.7)
        } else {
            // The Duo cover display places the compact activity at the top right.
            let cover = springboard.frame.size == CGSize(width: 466, height: 678)
            let target = cover ? CGVector(dx: 0.898, dy: 0.072) : CGVector(dx: 0.46, dy: 0.033)
            springboard.coordinate(withNormalizedOffset: target).press(forDuration: 0.7)
        }

        let initial = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["还饿", "還餓", "Still hungry"])).firstMatch
        XCTAssertTrue(initial.waitForExistence(timeout: 8))
        return (app, springboard, initial)
    }

    @MainActor
    func testIslandKeepsFirstSelectionOpenUntilSave() throws {
        let (app, springboard, initial) = try openMealIsland(delayUpdate: false)
        let middle = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["刚刚好", "剛剛好", "Just right"])).firstMatch
        let frame = initial.frame
        springboard.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX + 78 * frame.width / 72, dy: frame.midY)).tap()
        XCTAssertTrue(middle.waitForExistence(timeout: 5))
        confirmMealActivity(middle, in: springboard)
        assertSavedMeal(in: app, fullness: "刚刚好")
    }

    @MainActor
    func testIslandDirectSaveKeepsMealPhotoInPlace() throws {
        let (app, springboard, initial) = try openMealIsland(delayUpdate: false)
        confirmMealActivity(initial, in: springboard)
        assertSavedMeal(in: app, fullness: "还饿")
    }

    @MainActor
    func testIslandRespondsInBothDirectionsAndRejectsUnconfirmedSave() throws {
        let (app, springboard, initial) = try openMealIsland(delayUpdate: true)
        let middle = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["刚刚好", "剛剛好", "Just right"])).firstMatch
        let last = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["很撑", "很撐", "Stuffed"])).firstMatch
        let frame = initial.frame
        let center = springboard.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        let pitch = 78 * frame.width / 72
        let left = center.withOffset(CGVector(dx: -pitch, dy: 0))
        let right = center.withOffset(CGVector(dx: pitch, dy: 0))

        right.tap()
        screenshot("右侧切换确认前")
        XCTAssertTrue(initial.exists)
        XCTAssertTrue(middle.waitForExistence(timeout: 8))
        screenshot("右侧单点确认后")

        left.tap()
        screenshot("左侧切换确认前")
        XCTAssertTrue(middle.exists)
        XCTAssertTrue(initial.waitForExistence(timeout: 8))
        screenshot("左侧单点确认后")

        screenshot("连点前的还饿")

        right.doubleTap()
        screenshot("右侧连点后的预览")
        center.tap()
        screenshot("右侧连点及抢先保存后的预览")
        XCTAssertTrue(middle.waitForExistence(timeout: 8))
        XCTAssertFalse(last.exists)
        screenshot("右侧一次确认")

        left.tap()
        right.tap()
        screenshot("左右连点后的预览")
        XCTAssertTrue(initial.waitForExistence(timeout: 8))
        XCTAssertFalse(middle.exists)
        screenshot("左侧一次确认")

        right.tap()
        left.tap()
        screenshot("右左连点后的预览")
        XCTAssertTrue(middle.waitForExistence(timeout: 8))
        XCTAssertFalse(initial.exists)
        confirmMealActivity(middle, in: springboard)
        assertSavedMeal(in: app, fullness: "刚刚好")
    }

    @MainActor
    func testNotificationCenterKeepsMealPhotoInPlaceOnSave() throws {
        #if targetEnvironment(simulator)
        let (app, springboard) = startMealActivity(delayIslandUpdate: false)
        let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0))
        top.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.8)))
        let initial = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["还饿", "還餓", "Still hungry"])).firstMatch
        XCTAssertTrue(initial.waitForExistence(timeout: 8))
        confirmMealActivity(initial, in: springboard)
        assertSavedMeal(in: app, fullness: "还饿")
        #else
        throw XCTSkip("Use an isolated simulator for Notification Center.")
        #endif
    }

    @MainActor
    private func startMealActivity(delayIslandUpdate: Bool) -> (XCUIApplication, XCUIApplication) {
        continueAfterFailure = false
        let app = launch(seed: false, cameraFixture: "original", delayIslandUpdate: delayIslandUpdate)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let record = app.buttons["record-meal"]
        record.tap()
        let shutter = app.buttons["拍摄"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        let confirm = enabledPhotoSaveButton(in: app)
        XCTAssertTrue(confirm.waitForExistence(timeout: 8))
        confirm.tap()
        XCTAssertTrue(record.waitForExistence(timeout: 6))
        XCUIDevice.shared.press(.home)
        #if targetEnvironment(simulator)
        // Home can leave the journal in front on the Duo cover display.
        // Opening another system app still exercises the real background transition.
        if springboard.frame.size == CGSize(width: 466, height: 678), app.state == .runningForeground {
            XCUIApplication(bundleIdentifier: "com.apple.Preferences").launch()
            XCTAssertTrue(app.wait(for: .runningBackground, timeout: 8))
        }
        #endif

        return (app, springboard)
    }

    @MainActor
    private func confirmMealActivity(_ button: XCUIElement, in springboard: XCUIApplication) {
        let photo = springboard.descendants(matching: .any).matching(NSPredicate(
            format: "label IN %@", ["餐照", "餐點照片", "Meal photo"]
        )).firstMatch
        let header = springboard.staticTexts.matching(NSPredicate(
            format: "label IN %@", ["饭后补记", "飯後補記", "Meal check-in"]
        )).firstMatch
        let receipt = springboard.descendants(matching: .any).matching(NSPredicate(
            format: "label BEGINSWITH '已补记' OR label BEGINSWITH '已補記' OR label BEGINSWITH 'Logged, '"
        )).firstMatch
        screenshot("Before confirmation")
        let before = photo.frame
        button.tap()
        // The checkmark is visible for less than a second, shorter than XCTest's usual polling interval.
        let deadline = Date().addingTimeInterval(4)
        while !receipt.exists {
            guard Date() < deadline else { return XCTFail("Missing save confirmation") }
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        let hasHeader = header.exists
        let after = photo.frame
        screenshot("Confirmation", delay: 0)
        XCTAssertTrue(hasHeader, "The header must remain visible until dismissal")
        XCTAssertEqual(before.midY, after.midY, accuracy: 1)
        XCTAssertTrue(receipt.waitForNonExistence(timeout: 6))
    }

    @MainActor
    private func assertSavedMeal(in app: XCUIApplication, fullness: String) {
        app.activate()
        let completed = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "meal-", fullness
        ))
        XCTAssertTrue(completed.firstMatch.waitForExistence(timeout: 8))
        XCTAssertEqual(completed.count, 1)
    }

    @MainActor
    func testPhysicalCameraAndLiveActivity() throws {
        #if targetEnvironment(simulator)
        throw XCTSkip("需要带灵动岛和相机的 iPhone 真机。")
        #else
        continueAfterFailure = false
        let app = launch(seed: false)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let pending = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "meal-", "待补记"
        )).firstMatch
        let shutter = app.buttons["拍摄"]

        func capture(retakeOnce: Bool = false) {
            app.buttons["record-meal"].tap()
            allowCameraIfNeeded(on: springboard)
            XCTAssertTrue(shutter.waitForExistence(timeout: 10))
            if retakeOnce {
                screenshot("真机-拍摄取景")
            }
            shutter.tap()
            let confirm = enabledPhotoSaveButton(in: app)
            XCTAssertTrue(confirm.waitForExistence(timeout: 20))
            if retakeOnce {
                screenshot("真机-餐照确认")
                app.buttons["重拍"].tap()
                XCTAssertTrue(shutter.waitForExistence(timeout: 10))
                shutter.tap()
                XCTAssertTrue(confirm.waitForExistence(timeout: 20))
            }
            confirm.tap()
            XCTAssertTrue(pending.waitForExistence(timeout: 10))
        }

        XCTAssertTrue(app.staticTexts["empty-diary"].waitForExistence(timeout: 5))
        screenshot("真机-空白首页")
        capture(retakeOnce: true)
        screenshot("真机-拍照后待补记")
        XCUIDevice.shared.press(.home)

        // SpringBoard can use a different language than the app under test.
        let status = springboard.descendants(matching: .any).matching(NSPredicate(
            format: "label IN %@", ["待补记", "待補記", "Pending", "测速补记", "测速餐照"]
        )).firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        func activityPoint() -> XCUICoordinate {
            let frame = status.frame
            XCTAssertGreaterThan(frame.width, 0)
            XCTAssertTrue((0...65).contains(frame.midY))
            return springboard.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        }
        activityPoint().press(forDuration: 0.7)

        let firstCat = islandCat(.hungry, in: springboard)
        XCTAssertTrue(firstCat.waitForExistence(timeout: 8))
        let mealPhoto = springboard.descendants(matching: .any).matching(NSPredicate(
            format: "label IN %@", ["餐照", "餐點照片", "Meal photo", "测速餐照"]
        )).firstMatch
        XCTAssertTrue(mealPhoto.waitForExistence(timeout: 5))
        let firstCatFrame = firstCat.frame
        let scale = firstCatFrame.width / 72
        let photoFrame = mealPhoto.frame
        XCTAssertEqual(photoFrame.width, 128 * scale, accuracy: 2)
        XCTAssertEqual(photoFrame.height, 64 * scale, accuracy: 2)
        XCTAssertEqual(photoFrame.maxY - firstCatFrame.midY, 28 * scale, accuracy: 2)
        XCTAssertLessThan(photoFrame.maxX, islandCat(.stuffed, side: true, in: springboard).frame.minX)
        screenshot("真机-灵动岛展开")

        func switchIsland(from current: IslandCat, to next: IslandCat, left: Bool) {
            let button = islandCat(next, side: true, in: springboard)
            XCTAssertTrue(button.waitForExistence(timeout: 8))
            let center = islandCat(current, in: springboard).frame
            // SpringBoard scales both the hit target and its spacing into screen coordinates.
            let pointsToScreen = center.width / 72
            XCTAssertEqual(button.frame.midX - center.midX, (left ? -78 : 78) * pointsToScreen, accuracy: 2)
            button.tap()
            XCTAssertTrue(islandCat(next, in: springboard).waitForExistence(timeout: 8))
        }

        switchIsland(from: .hungry, to: .stuffed, left: true)
        screenshot("真机-灵动岛右滑回绕")
        switchIsland(from: .stuffed, to: .justRight, left: true)
        switchIsland(from: .justRight, to: .hungry, left: true)
        switchIsland(from: .hungry, to: .justRight, left: false)
        switchIsland(from: .justRight, to: .stuffed, left: false)
        switchIsland(from: .stuffed, to: .hungry, left: false)
        screenshot("真机-灵动岛左滑回绕")
        switchIsland(from: .hungry, to: .justRight, left: false)
        let save = islandCat(.justRight, in: springboard)
        save.tap()
        screenshot("真机-灵动岛保存回执")
        XCTAssertTrue(springboard.wait(for: .runningForeground, timeout: 6))
        XCTAssertTrue(save.waitForNonExistence(timeout: 6))
        XCTAssertTrue(status.waitForNonExistence(timeout: 6))

        app.activate()
        let completed = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "meal-", "刚刚好"
        )).firstMatch
        XCTAssertTrue(completed.waitForExistence(timeout: 8))
        XCTAssertFalse(pending.exists)
        screenshot("真机-灵动岛补记同步")

        capture()
        XCTAssertLessThan(completed.frame.minY, pending.frame.minY)
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        activityPoint().tap()
        let selection = app.buttons["save-selected-fullness"]
        XCTAssertTrue(selection.waitForExistence(timeout: 8))
        app.navigationBars["饭后补记"].buttons.firstMatch.tap()
        let capturedPaw = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "paw-")).firstMatch
        scrubFullness(capturedPaw, by: 48)
        XCTAssertTrue(app.buttons["record-meal"].waitForExistence(timeout: 8))
        XCTAssertFalse(pending.exists)
        let veryFull = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "meal-", "很撑"
        )).firstMatch
        XCTAssertTrue(veryFull.waitForExistence(timeout: 8))
        XCTAssertLessThan(completed.frame.minY, veryFull.frame.minY)
        screenshot("真机-两餐从旧到新")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(status.waitForNonExistence(timeout: 6))
        app.activate()
        #endif
    }

    @MainActor
    private func allowCameraIfNeeded(on springboard: XCUIApplication) {
        let allow = springboard.alerts.buttons.matching(NSPredicate(
            format: "label IN %@", ["Allow", "允许"]
        )).firstMatch
        if allow.waitForExistence(timeout: 3) { allow.tap() }
    }

    @MainActor
    private func enabledPhotoSaveButton(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ AND enabled == true", "确认保存")).firstMatch
    }

    private enum IslandCat {
        case hungry, justRight, stuffed

        var titles: [String] {
            switch self {
            case .hungry: ["还饿", "還餓", "Still hungry"]
            case .justRight: ["刚刚好", "剛剛好", "Just right"]
            case .stuffed: ["很撑", "很撐", "Stuffed"]
            }
        }
    }

    @MainActor
    private func islandCat(_ cat: IslandCat, side: Bool = false, in springboard: XCUIApplication) -> XCUIElement {
        let titles = side ? zip(["切换到", "切換至", "Switch to "], cat.titles).map { $0 + $1 } : cat.titles
        return springboard.buttons.matching(NSPredicate(format: "label IN %@", titles)).firstMatch
    }

    @MainActor
    private func launch(seed: Bool, cameraFixture: String? = nil, archive: Bool = false,
                        yesterdayOnly: Bool = false, delayCameraReview: Bool = false,
                        delayIslandUpdate: Bool = false, language: String = "zh-Hans", purchased: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "--ui-test-store", UUID().uuidString,
            "-AppleLanguages", "(\(language))", "-AppleLocale", "en_US"
        ]
        if seed { app.launchArguments.append("--ui-test-seed") }
        if purchased { app.launchArguments.append("--ui-test-purchased") }
        if archive { app.launchArguments.append("--ui-test-archive") }
        if yesterdayOnly { app.launchArguments.append("--ui-test-yesterday-only") }
        if let cameraFixture { app.launchArguments += ["--ui-test-camera", cameraFixture] }
        if delayCameraReview { app.launchArguments.append("--ui-test-delay-camera-review") }
        if delayIslandUpdate { app.launchArguments.append("--ui-test-delay-island-update") }
        app.launch()
        return app
    }

    @MainActor
    private func row(_ app: XCUIApplication, _ kind: String) -> XCUIElement {
        app.descendants(matching: .any)["meal-2026.11.28-\(kind)"]
    }

    @MainActor
    private func paw(_ app: XCUIApplication, kind: String) -> XCUIElement {
        app.buttons["饭后补记，\(kind)"]
    }

    @MainActor
    private func scrubFullness(_ handle: XCUIElement, by distance: CGFloat) {
        let start = handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.55, thenDragTo: start.withOffset(CGVector(dx: distance, dy: 0)),
                    withVelocity: .slow, thenHoldForDuration: 0.35)
    }

    @MainActor
    private func pullHistory(_ timeline: XCUIElement, by distance: CGFloat, velocity: XCUIGestureVelocity = .default) {
        let start = timeline.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.48))
        start.press(forDuration: 0.08, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)),
                    withVelocity: velocity, thenHoldForDuration: 0.24)
    }

    @MainActor
    private func horizontalDrag(_ element: XCUIElement, from: CGFloat, to: CGFloat) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: from, dy: 0.5))
        let end = element.coordinate(withNormalizedOffset: CGVector(dx: to, dy: 0.5))
        start.press(forDuration: 0.12, thenDragTo: end)
    }

    @MainActor
    private func revealShare(_ app: XCUIApplication, row: XCUIElement) {
        horizontalDrag(row, from: 0.23, to: 0.43)
        XCTAssertTrue(app.buttons["preview-share"].waitForExistence(timeout: 5))
        app.buttons["preview-share"].tap()
        XCTAssertTrue(app.staticTexts["分享这餐"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func assertMealHasNoSwipeActions(_ app: XCUIApplication, meal: XCUIElement) {
        XCTAssertTrue(meal.waitForExistence(timeout: 5))
        XCTAssertTrue(meal.isHittable)
        horizontalDrag(meal, from: 0.20, to: 0.72)
        XCTAssertFalse(app.buttons["preview-share"].exists)
        XCTAssertFalse(app.buttons["share-meal"].exists)
        horizontalDrag(meal, from: 0.77, to: 0.23)
        XCTAssertFalse(app.buttons["delete-meal"].exists)
        XCTAssertFalse(app.buttons["undo-meal-deletion"].exists)
        XCTAssertTrue(meal.isHittable)
    }

    @MainActor
    private func openShareSheet(_ app: XCUIApplication) {
        app.buttons["share-meal"].tap()
        let close = app.buttons["header.closeButton"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(
            format: "label IN %@", ["Save to Files", "存储到“文件”", "存储到文件"]
        )).firstMatch.exists)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(
            format: "label IN %@", ["Save Image", "Save to Photos", "Add to Photos", "存储图像", "保存图像", "存储到照片"]
        )).firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS[c] %@ OR label CONTAINS %@", "JPEG", "FullTake-")
        ).firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    private func screenshot(_ name: String, delay: TimeInterval = 0.45) {
        // Give system transitions time to render before collecting evidence.
        RunLoop.current.run(until: Date().addingTimeInterval(delay))
        let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        item.name = name
        item.lifetime = .keepAlways
        add(item)
    }
}
