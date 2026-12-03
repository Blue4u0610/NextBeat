import XCTest

final class NextBeatUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        // Each test chooses its own language; a failed editor test must not affect the next case.
        let app = XCUIApplication()
        app.launch()
        restoreChinese(app)
        app.terminate()
    }

    func testLanguageSwitchPersistsAndPreservesPlans() {
        let app = XCUIApplication()
        launchImport(app, clipboard: importJSON(title: "我的计划 · Reading"))
        app.buttons["粘贴并应用"].tap()
        XCTAssertTrue(app.staticTexts["import-success"].waitForExistence(timeout: 10))
        app.tabBars.buttons["设置"].tap()
        let originalHeading = app.textFields["底部栏标题"].value as? String
        app.segmentedControls["language-picker"].buttons["English"].tap()
        XCTAssertTrue(app.tabBars.buttons["Today"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["Closing heading"].value as? String, originalHeading)
        recordScreen(app, name: "English settings")

        app.tabBars.buttons["Import"].tap()
        XCTAssertTrue(app.buttons["Paste & preview"].exists)
        XCTAssertTrue(app.buttons["Paste & apply"].exists)
        recordScreen(app, name: "English import")
        app.tabBars.buttons["Week"].tap()
        XCTAssertTrue(app.staticTexts["Mon"].exists)
        app.buttons["Add task"].tap()
        XCTAssertTrue(app.textFields["Start HH:mm"].waitForExistence(timeout: 5))
        app.buttons["Save task"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "title must not be empty")).firstMatch.waitForExistence(timeout: 5))
        recordScreen(app, name: "English editor validation")
        app.buttons["Cancel"].tap()
        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts["我的计划 · Reading"].firstMatch.exists)
        recordScreen(app, name: "English home")
        app.terminate()
        app.launchEnvironment = [:]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Settings"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["我的计划 · Reading"].firstMatch.exists)

        app.terminate()
        app.launchEnvironment["NEXTBEAT_UI_TEST_CLIPBOARD"] = importJSON(title: "invalid", end: "00:00")
        app.launch()
        app.tabBars.buttons["Import"].tap()
        app.buttons["Paste & apply"].tap()
        let error = app.staticTexts["import-error"]
        XCTAssertTrue(error.waitForExistence(timeout: 5))
        XCTAssertTrue(error.label.contains("end must be later than start"))
        app.tabBars.buttons["Settings"].tap()
        app.segmentedControls["language-picker"].buttons["简体中文"].tap()
        XCTAssertTrue(app.tabBars.buttons["今日"].waitForExistence(timeout: 5))
        app.tabBars.buttons["导入"].tap()
        XCTAssertTrue(app.staticTexts["import-error"].label.contains("结束时间必须晚于开始时间"))
        app.terminate()
        app.launchEnvironment = [:]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["设置"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["我的计划 · Reading"].firstMatch.exists)
    }

    func testCompletionFiltersPersistAndCanBeReopened() {
        let app = XCUIApplication()
        launchEnglishTasks(app)
        defer { restoreChinese(app) }
        app.tabBars.buttons["Week"].tap()
        let first = completion(app, title: "Morning reading")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        let taskID = first.identifier
        first.tap()
        XCTAssertEqual(app.buttons[taskID].value as? String, "Completed")
        XCTAssertTrue(app.staticTexts["1 of 3 completed"].exists)
        recordScreen(app, name: "Sprint 3 · English completion and progress")

        app.segmentedControls["task-filter"].buttons["To do"].tap()
        XCTAssertFalse(app.buttons[taskID].exists)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "completion-")).count, 2)
        app.segmentedControls["task-filter"].buttons["Completed"].tap()
        XCTAssertTrue(app.buttons[taskID].exists)
        recordScreen(app, name: "Sprint 4 · English completed filter")
        app.terminate()
        app.launchEnvironment = [:]
        app.launch()
        app.tabBars.buttons["Week"].tap()
        XCTAssertEqual(app.buttons[taskID].value as? String, "Completed")
        app.segmentedControls["task-filter"].buttons["Completed"].tap()
        app.buttons[taskID].tap()
        XCTAssertTrue(app.otherElements["task-filter-empty"].exists || app.staticTexts["No completed tasks yet"].exists)
        app.segmentedControls["task-filter"].buttons["All"].tap()
        XCTAssertEqual(app.buttons[taskID].value as? String, "To do")
        XCTAssertTrue(app.staticTexts["0 of 3 completed"].exists)
    }

    func testCompletionSurvivesReimportAndFailedReplacement() {
        let app = XCUIApplication()
        launchEnglishTasks(app)
        defer { restoreChinese(app) }
        app.tabBars.buttons["Week"].tap()
        let first = completion(app, title: "Morning reading")
        let id = first.identifier
        first.tap()
        for invalid in [false, true] {
            app.terminate()
            app.launchEnvironment = ["NEXTBEAT_UI_TEST_CLIPBOARD": completionJSON(tip: "Revised reminder", invalid: invalid)]
            app.launch()
            app.tabBars.buttons["Import"].tap()
            app.buttons["Paste & apply"].tap()
            XCTAssertTrue(app.staticTexts[invalid ? "import-error" : "import-success"].waitForExistence(timeout: 5))
            app.tabBars.buttons["Week"].tap()
            XCTAssertEqual(app.buttons[id].value as? String, "Completed")
        }
        app.terminate()
        app.launchEnvironment = ["NEXTBEAT_UI_TEST_CLIPBOARD": completionJSON(firstTitle: "A different task")]
        app.launch()
        app.tabBars.buttons["Import"].tap()
        app.buttons["Paste & apply"].tap()
        XCTAssertTrue(app.staticTexts["import-success"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Week"].tap()
        XCTAssertFalse(app.buttons[id].exists)
        XCTAssertEqual(completion(app, title: "A different task").value as? String, "To do")
    }

    func testEditingAndDeletingCompletedTaskKeepsOtherTasksCorrect() {
        let app = XCUIApplication()
        launchEnglishTasks(app)
        defer { restoreChinese(app) }
        app.tabBars.buttons["Week"].tap()
        let button = completion(app, title: "Morning reading")
        let completionID = button.identifier
        button.tap()
        let id = String(completionID.dropFirst("completion-".count))
        app.buttons["edit-task-" + id].tap()
        let title = app.textFields["task-title-field"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        title.tap()
        title.typeText("Updated: ")
        app.buttons["Save"].tap()
        XCTAssertEqual(app.buttons[completionID].value as? String, "Completed")
        app.segmentedControls["task-filter"].buttons["Completed"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Delete ")).firstMatch.tap()
        let deletion = app.alerts["Delete this task?"]
        XCTAssertTrue(deletion.waitForExistence(timeout: 5))
        XCTAssertTrue(deletion.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Morning reading")).firstMatch.exists)
        recordScreen(app, name: "Review improvements · Delete confirmation")
        deletion.buttons["Cancel"].tap()
        XCTAssertEqual(app.buttons[completionID].value as? String, "Completed")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Delete ")).firstMatch.tap()
        deletion.buttons["Delete"].tap()
        XCTAssertFalse(app.buttons[completionID].exists)
        app.segmentedControls["task-filter"].buttons["All"].tap()
        XCTAssertEqual(completion(app, title: "Project work").value as? String, "To do")
        XCTAssertTrue(app.staticTexts["0 of 2 completed"].exists)
        app.terminate()
        app.launchEnvironment = [:]
        app.launch()
        app.tabBars.buttons["Week"].tap()
        XCTAssertFalse(app.buttons[completionID].exists)
        XCTAssertTrue(app.staticTexts["0 of 2 completed"].exists)
    }

    func testCurrentWeekExampleCanBePreviewedAndApplied() throws {
        let app = XCUIApplication()
        launchEnglishTasks(app)
        defer { restoreChinese(app) }
        app.tabBars.buttons["Import"].tap()
        app.buttons["Use example"].tap()
        let text = try XCTUnwrap(app.textViews["Weekly plan JSON"].value as? String)
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
        XCTAssertEqual(payload["week_start"] as? String, weekStart())
        XCTAssertEqual(payload["timezone"] as? String, "America/New_York")
        XCTAssertEqual((payload["days"] as? [Any])?.count, 7)
        XCTAssertFalse(text.contains("2026-10-05"))
        recordScreen(app, name: "Review improvements · Current week example")
        app.buttons["Validate & preview"].tap()
        XCTAssertTrue(app.staticTexts["Preview · \(weekStart())"].waitForExistence(timeout: 5))
        let save = app.buttons["Save this week"]
        for _ in 0..<15 where !save.isHittable { app.swipeUp() }
        save.tap()
        XCTAssertTrue(app.staticTexts["import-success"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "today-edit-task-", "Focus time")).firstMatch.exists)
        XCTAssertFalse(app.staticTexts["No plan for this week yet"].exists)
    }

    func testTodayEditingPreservesCompletionAndPersists() {
        let app = XCUIApplication()
        launchEnglishTasks(app)
        defer { restoreChinese(app) }
        app.tabBars.buttons["Today"].tap()
        let task = completion(app, title: "Morning reading")
        for _ in 0..<8 where !task.isHittable { app.swipeUp() }
        let completionID = task.identifier
        task.tap()
        let id = String(completionID.dropFirst("completion-".count))
        app.buttons["today-edit-task-" + id].tap()
        let title = app.textFields["task-title-field"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        title.tap()
        title.typeText("Updated: ")
        recordScreen(app, name: "Review improvements · Edit from Today")
        app.buttons["Save"].tap()
        XCTAssertEqual(app.buttons[completionID].value as? String, "Completed")
        XCTAssertTrue(app.buttons["today-edit-task-" + id].label.contains("Updated:"))
        app.tabBars.buttons["Week"].tap()
        XCTAssertTrue(app.buttons["edit-task-" + id].label.contains("Updated:"))
        XCTAssertEqual(app.buttons[completionID].value as? String, "Completed")
        app.terminate()
        app.launchEnvironment = [:]
        app.launch()
        let edited = app.buttons["today-edit-task-" + id]
        XCTAssertTrue(edited.waitForExistence(timeout: 5))
        XCTAssertTrue(edited.label.contains("Updated:"))
        XCTAssertEqual(app.buttons[completionID].value as? String, "Completed")
    }

    func testExportFailureDisablesActionsAndValidCopyCanBeImported() {
        let app = XCUIApplication()
        app.launchEnvironment["NEXTBEAT_UI_TEST_EXPORT_FAILURE"] = "1"
        launchEnglishTasks(app)
        defer { restoreChinese(app) }
        app.tabBars.buttons["Week"].tap()
        app.buttons["Export JSON"].tap()
        XCTAssertTrue(app.staticTexts["Couldn’t export plan"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["export-copy"].isEnabled)
        XCTAssertFalse(app.buttons["export-share"].isEnabled)
        XCTAssertFalse(app.staticTexts["export-json"].exists)
        recordScreen(app, name: "Review improvements · Export error protection")
        app.buttons["Close"].tap()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "completion-")).count, 3)
        app.terminate()
        app.launchEnvironment = [:]
        app.launch()
        app.tabBars.buttons["Week"].tap()
        app.buttons["Export JSON"].tap()
        XCTAssertTrue(app.staticTexts["export-json"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["export-copy"].isEnabled)
        XCTAssertTrue(app.buttons["export-share"].isEnabled)
        app.buttons["export-copy"].tap()
        app.buttons["Close"].tap()
        app.tabBars.buttons["Import"].tap()
        app.buttons["Paste & preview"].tap()
        XCTAssertTrue(app.staticTexts["Preview · \(weekStart())"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["import-error"].exists)
    }

    func testAllCompletedHasDistinctStatusAndEmptyTodoFilter() {
        let app = XCUIApplication()
        launchEnglishTasks(app)
        defer { restoreChinese(app) }
        app.tabBars.buttons["Week"].tap()
        for title in ["Morning reading", "Project work", "Evening review"] {
            let button = completion(app, title: title)
            for _ in 0..<5 where !button.isHittable { app.swipeUp() }
            button.tap()
        }
        app.swipeDown()
        app.segmentedControls["task-filter"].buttons["To do"].tap()
        XCTAssertTrue(app.staticTexts["Everything is complete"].waitForExistence(timeout: 5))
        recordScreen(app, name: "Sprint 4 · Empty to-do filter")
        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts["All done for today"].waitForExistence(timeout: 5))
        recordScreen(app, name: "Sprint 4 · All done today")
        app.tabBars.buttons["Week"].tap()
        app.segmentedControls["task-filter"].buttons["All"].tap()
        completion(app, title: "Morning reading").tap()
        app.tabBars.buttons["Today"].tap()
        XCTAssertFalse(app.staticTexts["All done for today"].exists)
    }

    func testTodayFocusCompletionAndFilter() {
        let app = XCUIApplication()
        launchEnglishTasks(app)
        defer { restoreChinese(app) }
        app.tabBars.buttons["Today"].tap()
        let focus = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "focus-completion-")).firstMatch
        XCTAssertTrue(focus.waitForExistence(timeout: 5))
        focus.tap()
        let filter = app.segmentedControls["task-filter"]
        for _ in 0..<5 where !filter.isHittable { app.swipeUp() }
        XCTAssertTrue(app.staticTexts["1 of 3 completed"].exists)
        filter.buttons["Completed"].tap()
        let completed = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "completion-"))
        XCTAssertEqual(completed.count, 1)
        let item = completed.firstMatch
        for _ in 0..<5 where !item.isHittable { app.swipeUp() }
        item.tap()
        XCTAssertTrue(app.staticTexts["No completed tasks yet"].exists)
        recordScreen(app, name: "Sprint 4 · Today completion filter")
    }

    func testAccessibleCompletionLayout() throws {
        guard ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] == "NextBeat Widget QA" else {
            throw XCTSkip("Run on Widget QA after selecting an accessibility content size with simctl.")
        }
        let app = XCUIApplication()
        let longTitle = "Read and reflect on the ideas worth carrying into next week"
        launchEnglishTasks(app, json: completionJSON(firstTitle: longTitle))
        app.tabBars.buttons["Week"].tap()
        XCTAssertFalse(app.segmentedControls["task-filter"].exists)
        let menu = app.buttons["task-filter"]
        for _ in 0..<8 where !menu.isHittable { app.swipeUp() }
        XCTAssertTrue(menu.isHittable)
        let task = completion(app, title: longTitle)
        for _ in 0..<8 where !task.isHittable { app.swipeUp() }
        task.tap()
        XCTAssertEqual(task.value as? String, "Completed")
        for _ in 0..<8 where !menu.isHittable { app.swipeDown() }
        menu.tap()
        app.buttons["Completed"].tap()
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "completion-")).count, 1)
        for _ in 0..<8 where !menu.isHittable { app.swipeUp() }
        recordScreen(app, name: "Sprint 4 · Accessibility completion filter")
        for _ in 0..<8 where !task.isHittable { app.swipeUp() }
        recordScreen(app, name: "Sprint 4 · Dark accessibility task layout")
        for _ in 0..<4 { app.swipeDown() }
        recordScreen(app, name: "Sprint 4 · Accessibility header")
    }

    // SpringBoard UI is OS-dependent; run this separately on the disposable Widget QA simulator.
    func testWidgetCompletionRefresh() throws {
        guard ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] == "NextBeat Widget QA" else {
            throw XCTSkip("Run on the disposable NextBeat Widget QA simulator.")
        }
        let app = XCUIApplication()
        launchEnglishTasks(app, json: widgetJSON())
        // Hide user-authored sample reflections for this English-only completion screenshot.
        for name in ["Show opening thought", "Show closing thought"] {
            let toggle = app.switches[name]
            for _ in 0..<4 where !toggle.isHittable { app.swipeUp() }
            if toggle.value as? String != "0" {
                toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            }
        }
        let save = app.buttons["Save & refresh widget"]
        for _ in 0..<4 where !save.isHittable { app.swipeUp() }
        if save.isEnabled { save.tap() }
        app.tabBars.buttons["Week"].tap()
        let completed = completion(app, title: "Project work")
        for _ in 0..<6 where !completed.isHittable { app.swipeUp() }
        completed.tap()
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        func showWidgetPage() {
            XCUIDevice.shared.press(.home)
            XCUIDevice.shared.press(.home)
            springboard.swipeLeft()
        }
        showWidgetPage()
        // Newer SpringBoard reports SBWidgetIcon as Other in modern accessibility,
        // even though its legacy tree prints Icon. Query both through descendants.
        func largeWidget() -> XCUIElement? {
            springboard.descendants(matching: .any).matching(identifier: "NextBeat")
                .allElementsBoundByIndex.first { $0.frame.height > 400 }
        }
        if largeWidget() == nil {
            let icon = springboard.icons.matching(identifier: "NextBeat").allElementsBoundByIndex.first { $0.frame.width > 0 && $0.frame.minX < springboard.frame.width }
            XCTAssertNotNil(icon)
            icon?.press(forDuration: 1.5)
            springboard.buttons["Extra Large Portrait widget"].tap()
            showWidgetPage()
        }
        let widget = try XCTUnwrap(largeWidget())
        XCTAssertGreaterThanOrEqual(widget.frame.minX, 0)
        XCTAssertLessThanOrEqual(widget.frame.maxX, springboard.frame.width)
        let completionMark = springboard.staticTexts.matching(identifier: "✓ Project work").firstMatch
        XCTAssertTrue(completionMark.waitForExistence(timeout: 60), "Wait for WidgetKit to render the saved completion state.")
        recordScreen(springboard, name: "Sprint 4 · English widget completed task")
        widget.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        app.tabBars.buttons["Week"].tap()
        let reopened = completion(app, title: "Project work")
        for _ in 0..<6 where !reopened.isHittable { app.swipeUp() }
        XCTAssertEqual(reopened.value as? String, "Completed")
        reopened.tap()
        XCTAssertEqual(reopened.value as? String, "To do")
        XCUIDevice.shared.press(.home)
        showWidgetPage()
        let refreshed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: completionMark)
        XCTAssertEqual(XCTWaiter.wait(for: [refreshed], timeout: 60), .completed)
        XCTAssertGreaterThanOrEqual(springboard.staticTexts.matching(identifier: "Project work").count, 7)
        recordScreen(springboard, name: "Sprint 4 · English widget reopened task")
    }

    private func widgetJSON() -> String {
        var payload = try! JSONSerialization.jsonObject(with: Data(completionJSON().utf8)) as! [String: Any]
        var days = payload["days"] as! [[String: Any]]
        let slots = [("06:30", "07:15", "Morning walk"), ("07:30", "08:15", "Reading"),
                     ("08:30", "10:00", "Deep work"), ("10:30", "11:30", "Research"),
                     ("12:00", "13:00", "Lunch & reset"), ("13:30", "15:00", "Project work"),
                     ("15:30", "17:00", "Design review"), ("17:30", "18:30", "Workout"),
                     ("20:00", "21:00", "Evening review")]
        for index in days.indices {
            days[index]["items"] = slots.map { ["start": $0.0, "end": $0.1, "title": $0.2, "tip": "Make the next step clear."] }
        }
        payload["days"] = days
        return String(decoding: try! JSONSerialization.data(withJSONObject: payload), as: UTF8.self)
    }

    private func completion(_ app: XCUIApplication, title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "completion-", title)).firstMatch
    }

    private func launchEnglishTasks(_ app: XCUIApplication, json: String? = nil) {
        // Reset this fixture through the real import UI, without deleting the store.
        launchImport(app, clipboard: importJSON(title: "Fixture reset"))
        app.buttons["粘贴并应用"].tap()
        XCTAssertTrue(app.staticTexts["import-success"].waitForExistence(timeout: 5))
        app.terminate()
        launchImport(app, clipboard: json ?? completionJSON())
        app.buttons["粘贴并应用"].tap()
        XCTAssertTrue(app.staticTexts["import-success"].waitForExistence(timeout: 5))
        app.tabBars.buttons["设置"].tap()
        app.segmentedControls["language-picker"].buttons["English"].tap()
        XCTAssertTrue(app.tabBars.buttons["Week"].waitForExistence(timeout: 5))
    }

    private func restoreChinese(_ app: XCUIApplication) {
        if app.tabBars.buttons["Settings"].exists {
            app.tabBars.buttons["Settings"].tap()
            app.segmentedControls["language-picker"].buttons["简体中文"].tap()
        }
    }

    private func completionJSON(firstTitle: String = "Morning reading", tip: String = "One chapter, one idea.", invalid: Bool = false) -> String {
        var payload = try! JSONSerialization.jsonObject(with: Data(importJSON(title: "placeholder").utf8)) as! [String: Any]
        var days = payload["days"] as! [[String: Any]]
        for index in days.indices {
            days[index]["items"] = [
                ["start": "00:00", "end": "08:00", "title": firstTitle, "tip": tip],
                ["start": "08:00", "end": "16:00", "title": "Project work", "tip": "Make the next step clear."],
                ["start": "16:00", "end": invalid && index == 6 ? "00:00" : "24:00", "title": "Evening review", "tip": "Notice what worked today."]
            ]
        }
        payload["days"] = days
        return String(decoding: try! JSONSerialization.data(withJSONObject: payload), as: UTF8.self)
    }

    private func recordScreen(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testPastePreviewRequiresConfirmation() {
        let app = XCUIApplication()
        launchImport(app, clipboard: importJSON(title: "原计划"))
        app.buttons["粘贴并应用"].tap()
        XCTAssertTrue(app.staticTexts["import-success"].waitForExistence(timeout: 10))

        app.terminate()
        launchImport(app, clipboard: importJSON(title: "预览待确认"))
        app.buttons["粘贴并预览"].tap()
        XCTAssertTrue(app.staticTexts["预览 · \(weekStart())"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["import-success"].exists)
        app.tabBars.buttons["今日"].tap()
        XCTAssertTrue(app.staticTexts["原计划"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["预览待确认"].exists)

        app.tabBars.buttons["导入"].tap()
        app.buttons["粘贴并预览"].tap()
        let save = app.buttons["确认保存这一周"]
        for _ in 0..<12 where !save.isHittable { app.swipeUp() }
        XCTAssertTrue(save.isHittable)
        save.tap()
        app.tabBars.buttons["今日"].tap()
        XCTAssertTrue(app.staticTexts["预览待确认"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["原计划"].exists)
    }

    func testPasteApplyPersistsAndRejectsInvalidReplacement() {
        let app = XCUIApplication()
        launchImport(app, clipboard: importJSON(title: "直接应用成功"))
        let layout = XCTAttachment(screenshot: app.screenshot())
        layout.name = "导入页 · 两种粘贴操作"
        layout.lifetime = .keepAlways
        add(layout)
        app.buttons["粘贴并应用"].tap()
        XCTAssertTrue(app.staticTexts["import-success"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["确认保存这一周"].exists)
        XCTAssertTrue((app.textViews["周计划 JSON"].value as? String ?? "").contains("直接应用成功"))
        app.terminate()
        app.launchEnvironment = [:]
        app.launch()
        XCTAssertTrue(app.staticTexts["直接应用成功"].firstMatch.waitForExistence(timeout: 10))

        // None of these may replace the saved week or apply the valid editor draft.
        for clipboard in [importJSON(title: "无效替换", end: "00:00"), "{broken JSON}", "  \n  "] {
            app.terminate()
            launchImport(app, clipboard: clipboard)
            app.buttons["粘贴并应用"].tap()
            XCTAssertTrue(app.staticTexts["import-error"].waitForExistence(timeout: 10))
            XCTAssertFalse(app.staticTexts["import-success"].exists)
            XCTAssertFalse(app.buttons["确认保存这一周"].exists)
            app.terminate()
            app.launchEnvironment = [:]
            app.launch()
            XCTAssertTrue(app.staticTexts["直接应用成功"].firstMatch.waitForExistence(timeout: 10))
            XCTAssertFalse(app.staticTexts["编辑区旧草稿"].exists)
            XCTAssertFalse(app.staticTexts["无效替换"].exists)
        }
    }

    private func launchImport(_ app: XCUIApplication, clipboard: String) {
        app.launchEnvironment["NEXTBEAT_UI_TEST_JSON"] = importJSON(title: "编辑区旧草稿")
        app.launchEnvironment["NEXTBEAT_UI_TEST_CLIPBOARD"] = clipboard
        app.launch()
        app.tabBars.buttons["导入"].tap()
        XCTAssertTrue(app.buttons["粘贴并应用"].waitForExistence(timeout: 10))
    }

    private func importJSON(title: String, end: String = "24:00") -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "America/New_York")!
        formatter.dateFormat = "yyyy-MM-dd"
        var calendar = formatter.calendar!
        calendar.timeZone = formatter.timeZone
        let monday = formatter.date(from: weekStart())!
        let days: [[String: Any]] = (0..<7).map { offset in
            ["date": formatter.string(from: calendar.date(byAdding: .day, value: offset, to: monday)!),
             "items": [["start": "00:00", "end": end, "title": title, "tip": "保持自己的节奏"]]]
        }
        let payload: [String: Any] = ["week_start": weekStart(), "timezone": "America/New_York", "days": days]
        return String(decoding: try! JSONSerialization.data(withJSONObject: payload, options: .prettyPrinted), as: UTF8.self)
    }

    func testFooterTitleCanBeEditedAndPersists() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["设置"].tap()
        let title = app.textFields["底部栏标题"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))

        func replaceTitle(with replacement: String) {
            app.buttons["清空底部栏标题"].tap()
            let field = app.textFields["底部栏标题"]
            field.tap()
            field.typeText(replacement + "\n")
            XCTAssertEqual(field.value as? String, replacement)
            app.buttons["保存并更新小组件"].tap()
        }

        replaceTitle(with: "片刻自问")
        app.terminate()
        app.launch()
        app.tabBars.buttons["设置"].tap()
        XCTAssertEqual(app.textFields["底部栏标题"].value as? String, "片刻自问")

        replaceTitle(with: "今日一问")
        XCTAssertEqual(app.textFields["底部栏标题"].value as? String, "今日一问")
    }

    func testFooterReflectionCanBeDisabledAndRestored() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["设置"].tap()
        let toggle = app.switches["显示底部自省语"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        if (toggle.value as? String) != "0" {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            app.buttons["保存并更新小组件"].tap()
        }
        app.terminate()
        app.launch()
        app.tabBars.buttons["设置"].tap()
        XCTAssertEqual(app.switches["显示底部自省语"].value as? String, "0")

        app.switches["显示底部自省语"]
            .coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        app.buttons["保存并更新小组件"].tap()
        XCTAssertEqual(app.switches["显示底部自省语"].value as? String, "1")
    }

    func testReflectionCanBeDisabledAndPersists() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["设置"].tap()
        let toggle = app.switches["显示顶部自省语"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        if (toggle.value as? String) != "0" {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            XCTAssertEqual(toggle.value as? String, "0", "关闭开关后，保存前应先呈现关闭状态。")
            app.buttons["保存并更新小组件"].tap()
        }
        XCTAssertEqual(toggle.value as? String, "0")

        app.terminate()
        app.launch()
        app.tabBars.buttons["设置"].tap()
        XCTAssertEqual(app.switches["显示顶部自省语"].value as? String, "0")
    }

    func testReflectionCanBeEnabledAndPersists() {
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["设置"].tap()
        let toggle = app.switches["显示顶部自省语"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        if (toggle.value as? String) != "1" {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            XCTAssertEqual(toggle.value as? String, "1", "打开开关后，保存前应先呈现开启状态。")
            app.buttons["保存并更新小组件"].tap()
        }
        XCTAssertEqual(toggle.value as? String, "1")

        app.terminate()
        app.launch()
        app.tabBars.buttons["设置"].tap()
        XCTAssertEqual(app.switches["显示顶部自省语"].value as? String, "1")
    }

    func testImportEditAndPersistence() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let clock = calendar.dateComponents([.hour, .minute], from: .now)
        if clock.hour == 23 && (clock.minute ?? 0) >= 45 {
            throw XCTSkip("跨周或跨日边界前 15 分钟不运行依赖当前事项的界面流程。")
        }
        let app = XCUIApplication()
        let (json, hasNextTask) = makeCurrentWeekJSON()
        app.launchEnvironment["NEXTBEAT_UI_TEST_JSON"] = json
        app.launch()
        app.tabBars.buttons["导入"].tap()
        let editor = app.textViews["周计划 JSON"]
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        XCTAssertTrue((editor.value as? String ?? "").contains("此刻专注"))
        app.buttons["验证并预览"].tap()
        XCTAssertTrue(app.staticTexts["预览 · \(weekStart())"].waitForExistence(timeout: 10))
        let saveWeek = app.buttons["确认保存这一周"]
        for _ in 0..<20 where !saveWeek.isHittable { app.swipeUp() }
        saveWeek.tap()

        app.tabBars.buttons["今日"].tap()
        XCTAssertTrue(app.staticTexts["正在进行"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["此刻专注"].exists)
        if hasNextTask { XCTAssertTrue(app.staticTexts["整理思路"].exists) }

        app.tabBars.buttons["周计划"].tap()
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "edit-task-", "此刻专注")).firstMatch.tap()
        let title = app.textFields.element(boundBy: 0)
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        title.tap()
        title.typeText("已调整 · ")
        app.buttons["保存事项"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "已调整 · ")).firstMatch.waitForExistence(timeout: 10))

        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "已调整 · ")).firstMatch.waitForExistence(timeout: 10))
    }

    private func makeCurrentWeekJSON() -> (String, Bool) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let today = calendar.startOfDay(for: .now)
        let weekday = calendar.component(.weekday, from: today)
        let monday = calendar.date(byAdding: .day, value: -((weekday + 5) % 7), to: today)!
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        let todayString = formatter.string(from: today)
        let currentTime = calendar.dateComponents([.hour, .minute], from: .now)
        let nowMinutes = (currentTime.hour ?? 0) * 60 + (currentTime.minute ?? 0)
        let currentStart = max(0, nowMinutes - 5)
        let currentEnd = min(1440, nowMinutes + 15)
        let nextStart = currentEnd + 5
        let hasNextTask = nextStart < 1440
        let nextEnd = min(1440, nextStart + 30)
        func clock(_ minutes: Int) -> String {
            String(format: "%02d:%02d", minutes / 60, minutes % 60)
        }
        func minuteValue(_ time: String) -> Int {
            let parts = time.split(separator: ":")
            return Int(parts[0])! * 60 + Int(parts[1])!
        }
        let slots = [
            ("06:30", "07:00"), ("07:15", "08:00"), ("08:15", "09:00"),
            ("09:30", "10:15"), ("10:30", "11:15"), ("11:30", "12:00"),
            ("13:00", "14:00"), ("14:30", "15:30"), ("17:00", "18:00"),
            ("19:30", "20:30")
        ]
        let titles = ["晨间准备", "早餐与整理", "阅读", "专注工作", "沟通", "午间复盘",
                      "项目推进", "散步休息", "梳理这一周的研究思路和待验证假设", "晚间回顾"]
        let days: [[String: Any]] = (0..<7).map { offset in
            let date = formatter.string(from: calendar.date(byAdding: .day, value: offset, to: monday)!)
            let standard: [[String: String]] = slots.enumerated().map { index, slot in
                ["start": slot.0, "end": slot.1, "title": titles[index],
                 "tip": index == 3 ? "先做最重要的一件事" : "保持节奏"]
            }
            let items: [[String: String]]
            if date == todayString {
                var special = [["start": clock(currentStart), "end": clock(currentEnd),
                                "title": "此刻专注", "tip": "先把这一件事做好"]]
                if hasNextTask {
                    special.append(["start": clock(nextStart), "end": clock(nextEnd),
                                    "title": "整理思路", "tip": "记录下一步"])
                }
                let occupiedEnd = hasNextTask ? nextEnd : currentEnd
                let chosenSlots: Set<Int> = [0, 1, 2, 3, 5, 6, 8, 9]
                let nearbyStandard = standard.enumerated().compactMap { index, item -> [String: String]? in
                    guard chosenSlots.contains(index),
                          (minuteValue(item["end"]!) <= currentStart || minuteValue(item["start"]!) >= occupiedEnd)
                    else { return nil }
                    return item
                }
                items = (special + nearbyStandard)
                    .sorted { $0["start"]! < $1["start"]! }
            } else {
                items = standard
            }
            return ["date": date, "items": items]
        }
        let payload: [String: Any] = ["week_start": formatter.string(from: monday), "timezone": "America/New_York", "days": days]
        let data = try! JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted])
        return (String(decoding: data, as: UTF8.self), hasNextTask)
    }

    private func weekStart() -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let weekday = calendar.component(.weekday, from: .now)
        let monday = calendar.date(byAdding: .day, value: -((weekday + 5) % 7), to: .now)!
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: monday)
    }
}
