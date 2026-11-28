import XCTest

final class FullTakeUITests: XCTestCase {
    @MainActor
    func testHistoryFollowUpEditDeleteAndRelaunch() throws {
        continueAfterFailure = false
        let app = launch(seed: true)
        let breakfast = row(app, "breakfast")
        let lunch = row(app, "lunch")
        let dinner = row(app, "dinner")

        XCTAssertTrue(breakfast.waitForExistence(timeout: 5))
        XCTAssertTrue(breakfast.label.contains("待补记"))
        XCTAssertTrue(lunch.label.contains("刚刚好"))
        XCTAssertLessThan(breakfast.frame.minY, lunch.frame.minY)
        XCTAssertLessThan(lunch.frame.minY, dinner.frame.minY)
        screenshot("01-历史")

        breakfast.tap()
        XCTAssertTrue(app.buttons["kind-breakfast"].isSelected)
        XCTAssertFalse(app.buttons["save-meal"].isEnabled)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "fullness-")).count, 3)
        XCTAssertEqual(app.buttons["fullness-stillHungry"].label, "还饿")
        XCTAssertEqual(app.buttons["fullness-justRight"].label, "刚刚好")
        XCTAssertEqual(app.buttons["fullness-tooFull"].label, "很撑")
        screenshot("02-待补记")

        app.buttons["fullness-stillHungry"].tap()
        app.buttons["kind-dinner"].tap()
        app.buttons["save-meal"].tap()
        XCTAssertTrue(app.navigationBars["还饿"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["kind-dinner"].isSelected)

        app.buttons["fullness-tooFull"].tap()
        app.buttons["save-meal"].tap()
        XCTAssertTrue(app.navigationBars["很撑"].waitForExistence(timeout: 5))
        screenshot("03-已补记")
        app.navigationBars["很撑"].buttons.firstMatch.tap()

        lunch.tap()
        app.buttons["delete-meal"].tap()
        app.buttons["删除这餐"].tap()
        XCTAssertTrue(app.staticTexts["FullTake"].waitForExistence(timeout: 5))
        XCTAssertFalse(lunch.exists)
        app.terminate()
        app.launch()

        XCTAssertFalse(row(app, "breakfast").exists)
        XCTAssertFalse(row(app, "lunch").exists)
        let edited = app.descendants(matching: .any).matching(identifier: "meal-2026.11.28-dinner")
            .matching(NSPredicate(format: "label CONTAINS %@", "很撑")).firstMatch
        XCTAssertTrue(edited.waitForExistence(timeout: 5))
        edited.tap()
        XCTAssertTrue(app.buttons["kind-dinner"].isSelected)
        XCTAssertTrue(app.buttons["fullness-tooFull"].isSelected)
    }

    @MainActor
    func testPendingAndCompletedMealsOpenTheSystemShareSheet() {
        continueAfterFailure = false
        let app = launch(seed: true)
        row(app, "breakfast").tap()
        openShareSheet(app)
        screenshot("04-原照片系统分享")

        app.buttons["header.closeButton"].tap()
        app.navigationBars["待补记"].buttons.firstMatch.tap()
        row(app, "lunch").tap()
        openShareSheet(app)
        screenshot("05-合成图系统分享")
        app.buttons["header.closeButton"].tap()
        XCTAssertTrue(app.navigationBars["刚刚好"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEmptyHistoryAndUnavailableSimulatorCamera() {
        continueAfterFailure = false
        let app = launch(seed: false)
        let emptyDiary = app.staticTexts["empty-diary"]
        let recordButton = app.buttons["record-meal"]
        XCTAssertTrue(emptyDiary.exists)
        XCTAssertEqual(emptyDiary.label, "还没有用餐记录")
        XCTAssertFalse(app.staticTexts["FullTake"].exists)
        XCTAssertEqual(recordButton.label, "记一餐")
        screenshot("00-空日记首页")
        recordButton.tap()
        XCTAssertTrue(app.staticTexts["当前设备无法使用相机"].waitForExistence(timeout: 5))
        app.buttons["关闭相机"].tap()
        XCTAssertTrue(emptyDiary.waitForExistence(timeout: 5))
    }

    @MainActor
    private func launch(seed: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "--ui-test-store", UUID().uuidString,
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US"
        ]
        if seed { app.launchArguments.append("--ui-test-seed") }
        app.launch()
        return app
    }

    @MainActor
    private func row(_ app: XCUIApplication, _ kind: String) -> XCUIElement {
        app.descendants(matching: .any)["meal-2026.11.28-\(kind)"]
    }

    @MainActor
    private func openShareSheet(_ app: XCUIApplication) {
        app.buttons["share-meal"].tap()
        let close = app.buttons["header.closeButton"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Save to Files"].exists)
        XCTAssertTrue(app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@", "JPEG Image")
        ).firstMatch.exists)
    }

    @MainActor
    private func screenshot(_ name: String) {
        // Allow the navigation or sheet transition to settle before capturing.
        RunLoop.current.run(until: Date().addingTimeInterval(0.45))
        let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        item.name = name
        item.lifetime = .keepAlways
        add(item)
    }
}
