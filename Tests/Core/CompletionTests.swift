import Foundation
import XCTest
@testable import NextBeatCore

final class CompletionTests: XCTestCase {
    private var directory: URL!
    private var repository: PlanRepository!
    private let week = "2026-10-05"
    private let day = "2026-10-05"

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        repository = PlanRepository(fileURL: directory.appendingPathComponent("plans-v1.json"))
    }

    override func tearDownWithError() throws { try FileManager.default.removeItem(at: directory) }

    private func seed() throws -> WeekPlan { try repository.replace(PreviewFixtures.englishWeek)[0] }
    private func bytes() throws -> Data { try Data(contentsOf: repository.fileURL) }
    private func complete(_ id: String) throws {
        _ = try repository.setCompleted(week: week, day: day, id: id, completed: true)
    }

    func testLegacyReadIsStableAndFirstWriteBacksUpOriginal() throws {
        let planObject = try JSONSerialization.jsonObject(with: Data(PlanValidator.export(PreviewFixtures.englishWeek).utf8))
        let original = try JSONSerialization.data(withJSONObject: ["version": 1, "plans": [planObject]])
        try original.write(to: repository.fileURL)
        let first = try repository.load()
        let widget = PlanRepository(fileURL: repository.fileURL)
        XCTAssertEqual(first, try widget.load())
        XCTAssertEqual(try bytes(), original, "Reading old data must not rewrite it")
        let id = first[0].days[0].items[0].id
        try complete(id)
        let saved = try widget.load()[0]
        XCTAssertEqual(saved.days[0].items[0].id, id)
        XCTAssertTrue(saved.days[0].items[0].isCompleted)
        XCTAssertEqual(try Data(contentsOf: repository.fileURL.appendingPathExtension("before-completion.backup")), original)
        XCTAssertEqual(try JSONDecoder().decode(PlanArchive.self, from: bytes()).version, 2)
    }

    func testCompletionReopensPersistsAndIsVisibleToIndependentReader() throws {
        let plan = try seed()
        let id = plan.days[0].items[0].id
        try complete(id)
        let widget = PlanRepository(fileURL: repository.fileURL)
        XCTAssertTrue(try widget.load()[0].days[0].items[0].isCompleted)
        XCTAssertFalse(try widget.load()[0].days[0].items[1].isCompleted)
        _ = try repository.setCompleted(week: week, day: day, id: id, completed: false)
        XCTAssertEqual(try widget.load(), [plan])
    }

    func testEditAndReorderPreserveIdentityAndCompletion() throws {
        let plan = try seed()
        let original = plan.days[0].items[0]
        try complete(original.id)
        let edited = ScheduleItem(start: "16:00", end: "17:00", title: "Updated research", tip: "New reminder")
        let saved = try repository.updateItem(week: week, day: day, id: original.id, item: edited)[0]
        XCTAssertEqual(saved.days[0].items.last?.title, "Updated research")
        XCTAssertEqual(saved.days[0].items.last?.id, original.id)
        XCTAssertEqual(saved.days[0].items.last?.isCompleted, true)
        XCTAssertFalse(saved.days[0].items[0].isCompleted)
        XCTAssertEqual(saved.days[0].items[0].id, plan.days[0].items[1].id)
    }

    func testInsertionAndDeletionDoNotMoveCompletionToAnotherTask() throws {
        let plan = try seed()
        let id = plan.days[0].items[0].id
        try complete(id)
        let new = ScheduleItem(start: "07:00", end: "08:00", title: "New task", tip: "", isCompleted: true)
        let added = try repository.updateItem(week: week, day: day, id: nil, item: new)[0]
        XCTAssertFalse(added.days[0].items[0].isCompleted)
        XCTAssertEqual(added.days[0].items[1].id, id)
        XCTAssertTrue(added.days[0].items[1].isCompleted)
        let deleted = try repository.deleteItem(week: week, day: day, id: id)[0]
        XCTAssertFalse(deleted.days[0].items.contains { $0.id == id })
        XCTAssertTrue(deleted.days[0].items.allSatisfy { !$0.isCompleted })
        let original = try bytes()
        XCTAssertThrowsError(try repository.setCompleted(week: week, day: day, id: id, completed: true))
        XCTAssertThrowsError(try repository.updateItem(week: week, day: day, id: id, item: new))
        XCTAssertEqual(try bytes(), original)
    }

    func testOverlappingEditAndInvalidImportPreserveArchiveBytes() throws {
        let plan = try seed()
        let id = plan.days[0].items[0].id
        try complete(id)
        let original = try bytes()
        let invalid = ScheduleItem(start: "11:30", end: "12:30", title: "Overlapping", tip: "")
        XCTAssertThrowsError(try repository.updateItem(week: week, day: day, id: id, item: invalid))
        var badWeek = plan
        badWeek.days[6].items = [ScheduleItem(start: "23:00", end: "00:30", title: "Invalid last day", tip: "")]
        XCTAssertThrowsError(try repository.replace(badWeek))
        XCTAssertEqual(try bytes(), original)
    }

    func testReimportKeepsExactMatchesAndTipChangesOnly() throws {
        let plan = try seed()
        let id = plan.days[0].items[0].id
        try complete(id)
        var incoming = try PlanValidator.decode(PlanValidator.export(plan))
        incoming.days[0].items[0].tip = "A revised reminder"
        incoming.days[0].items.removeLast()
        incoming.days[0].items.insert(ScheduleItem(start: "07:00", end: "08:00", title: "New task", tip: ""), at: 0)
        let saved = try repository.replace(incoming)[0]
        XCTAssertEqual(saved.days[0].items[1].id, id)
        XCTAssertTrue(saved.days[0].items[1].isCompleted)
        XCTAssertEqual(saved.days[0].items[1].tip, "A revised reminder")
        XCTAssertFalse(saved.days[0].items[0].isCompleted)
        XCTAssertFalse(saved.days[0].items.contains { $0.id == plan.days[0].items[2].id })
    }

    func testChangedTitleTimeDateOrTimezoneStartsFresh() throws {
        for field in ["title", "start", "end", "date", "timezone"] {
            let plan = try seed()
            let id = plan.days[0].items[0].id
            try complete(id)
            var imported = plan
            switch field {
            case "title": imported.days[0].items[0].title = "Renamed"
            case "start": imported.days[0].items[0].start = "09:15"
            case "end": imported.days[0].items[0].end = "10:15"
            case "date": imported.days[2].items = [imported.days[0].items.removeFirst()]
            default: imported.timezone = "Europe/London"
            }
            let saved = try repository.replace(imported)[0]
            XCTAssertFalse(saved.days.flatMap(\.items).contains { $0.id == id }, field)
            XCTAssertTrue(saved.days.flatMap(\.items).allSatisfy { !$0.isCompleted }, field)
        }
    }

    func testOtherWeeksKeepIdentityAndCompletion() throws {
        let plan = try seed()
        try complete(plan.days[0].items[0].id)
        let first = try repository.load()[0]
        var second = PreviewFixtures.englishWeek
        second.weekStart = "2026-10-12"
        for offset in second.days.indices { second.days[offset].date = String(format: "2026-10-%02d", 12 + offset) }
        _ = try repository.replace(second)
        XCTAssertEqual(try repository.load()[0], first)
    }

    func testExternalJSONCannotOverrideLocalCompletionOrIdentity() throws {
        let plan = try seed()
        try complete(plan.days[0].items[0].id)
        var payload = plan
        payload.days[0].items[0].isCompleted = false
        payload.days[0].items[1].isCompleted = true
        payload.days[0].items[1].id = payload.days[0].items[0].id
        let incoming = try PlanValidator.decode(String(decoding: JSONEncoder().encode(payload), as: UTF8.self))
        XCTAssertTrue(incoming.days.flatMap(\.items).allSatisfy { !$0.isCompleted })
        let result = try repository.replace(incoming)[0]
        XCTAssertTrue(result.days[0].items[0].isCompleted)
        XCTAssertFalse(result.days[0].items[1].isCompleted)
        XCTAssertEqual(result.days[0].items[0].id, plan.days[0].items[0].id)
    }

    func testExportRetainsOriginalSevenDaySchemaAndAllTasks() throws {
        let plan = try seed()
        try complete(plan.days[0].items[0].id)
        let json = try PlanValidator.export(repository.load()[0])
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        XCTAssertEqual(Set(root.keys), ["week_start", "timezone", "days"])
        let days = try XCTUnwrap(root["days"] as? [[String: Any]])
        XCTAssertEqual(days.count, 7)
        let items = try XCTUnwrap(days[0]["items"] as? [[String: Any]])
        XCTAssertEqual(items.count, 3)
        XCTAssertEqual(Set(items[0].keys), ["start", "end", "title", "tip"])
        XCTAssertEqual(try PlanValidator.export(PlanValidator.decode(json)), json)
    }

    func testClockAndCompletionAreIndependentIncludingEndOfDay() throws {
        var plan = PreviewFixtures.englishWeek
        let ended = PlanEngine.snapshot(for: plan, at: PreviewFixtures.time(18, 0))
        XCTAssertEqual(ended.phase, .done)
        XCTAssertEqual(ended.remainingCount, 3)
        plan.days[0].items[0].isCompleted = true
        let current = PlanEngine.snapshot(for: plan, at: PreviewFixtures.time(9, 30))
        XCTAssertEqual(current.phase, .current)
        XCTAssertEqual(current.current?.item.isCompleted, true)
        XCTAssertEqual(current.completedCount, 1)
        let transitions = PlanEngine.timelineDates(in: [plan], from: PreviewFixtures.time(8, 0), through: PreviewFixtures.time(23, 59))
        for index in plan.days[0].items.indices { plan.days[0].items[index].isCompleted = true }
        XCTAssertEqual(PlanEngine.timelineDates(in: [plan], from: PreviewFixtures.time(8, 0), through: PreviewFixtures.time(23, 59)), transitions)
        XCTAssertEqual(PlanEngine.snapshot(for: plan, at: PreviewFixtures.time(9, 30)).phase, .completed)
        XCTAssertEqual(PlanEngine.snapshot(for: plan, at: PreviewFixtures.time(18, 0)).remainingCount, 0)
        XCTAssertEqual(PlanEngine.snapshot(for: plan, at: PreviewFixtures.time(18, 0, day: 7)).phase, .emptyDay)
        XCTAssertEqual(PlanEngine.snapshot(in: [], at: .now).phase, .noPlan)
        plan.days[0].items = [ScheduleItem(start: "23:00", end: "24:00", title: "Night", tip: "")]
        let midnight = ISO8601DateFormatter().date(from: "2026-10-06T04:00:00Z")!
        XCTAssertEqual(PlanEngine.snapshot(for: plan, at: midnight.addingTimeInterval(-1)).phase, .current)
        XCTAssertNil(PlanEngine.snapshot(for: plan, at: midnight).current)
    }

    func testFiltersUseCompletionNotScheduledEndAndHandleEmptyDays() {
        let tasks = PreviewFixtures.partlyCompletedWeek.days[0].items
        XCTAssertEqual(tasks.filter(TaskFilter.all.includes).count, 3)
        XCTAssertEqual(tasks.filter(TaskFilter.todo.includes).map(\.title), Array(tasks.dropFirst()).map(\.title))
        XCTAssertEqual(tasks.filter(TaskFilter.completed.includes).map(\.id), [tasks[0].id])
        XCTAssertTrue([ScheduleItem]().filter(TaskFilter.completed.includes).isEmpty)
    }

    func testCorruptFutureOrDuplicateIdentityArchiveCannotBeOverwritten() throws {
        let plan = try seed()
        var duplicate = plan
        duplicate.days[0].items[1].id = duplicate.days[0].items[0].id
        var future = PlanArchive(plans: [plan])
        future.version = 99
        for bad in [Data("invalid JSON".utf8), try JSONEncoder().encode(future), try JSONEncoder().encode(PlanArchive(plans: [duplicate]))] {
            try bad.write(to: repository.fileURL)
            XCTAssertThrowsError(try repository.load())
            XCTAssertThrowsError(try repository.replace(plan))
            XCTAssertEqual(try bytes(), bad)
        }
    }

    func testMissingIdentityInVersionTwoFailsRatherThanResettingProgress() throws {
        let object = try JSONSerialization.jsonObject(with: Data(PlanValidator.export(PreviewFixtures.englishWeek).utf8))
        let bad = try JSONSerialization.data(withJSONObject: ["version": 2, "plans": [object]])
        try bad.write(to: repository.fileURL)
        XCTAssertThrowsError(try repository.load())
        XCTAssertThrowsError(try repository.replace(PreviewFixtures.week))
        XCTAssertEqual(try bytes(), bad)
    }
}
