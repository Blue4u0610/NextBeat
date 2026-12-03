import Foundation
import XCTest
@testable import NextBeatCore

final class LanguageTests: XCTestCase {
    func testChoicePersistsAcrossIndependentReadersAndKeepsOtherFiles() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let app = LanguageRepository(fileURL: directory.appendingPathComponent("language-v1.json"))
        let widget = LanguageRepository(fileURL: app.fileURL)
        let plans = PlanRepository(fileURL: directory.appendingPathComponent("plans-v1.json"))
        let reflection = ReflectionRepository(fileURL: directory.appendingPathComponent("reflection-v1.json"))
        _ = try plans.replace(PreviewFixtures.week)
        try reflection.save(ReflectionSettings(isEnabled: true, text: "我的文字 stays mine"))
        let planBytes = try Data(contentsOf: plans.fileURL)
        let reflectionBytes = try Data(contentsOf: reflection.fileURL)

        XCTAssertEqual(try app.load(), .chinese)
        try app.save(.english)
        XCTAssertEqual(try widget.load(), .english)
        try widget.save(.chinese)
        XCTAssertEqual(try app.load(), .chinese)
        XCTAssertEqual(try Data(contentsOf: plans.fileURL), planBytes)
        XCTAssertEqual(try Data(contentsOf: reflection.fileURL), reflectionBytes)
    }

    func testCorruptUnknownAndFutureSettingsAreNotOverwritten() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let repository = LanguageRepository(fileURL: directory.appendingPathComponent("language-v1.json"))
        for payload in ["bad JSON", #"{"version":1,"language":"xx"}"#, #"{"version":2,"language":"en"}"#] {
            let bytes = Data(payload.utf8)
            try bytes.write(to: repository.fileURL)
            XCTAssertThrowsError(try repository.load())
            XCTAssertThrowsError(try repository.save(.english))
            XCTAssertEqual(try Data(contentsOf: repository.fileURL), bytes)
        }
    }

    func testEnglishValidationKeepsDateTaskNumberAndUserTitle() throws {
        var plan = PreviewFixtures.week
        plan.days[0].items[0].title = "自己的任务"
        plan.days[0].items[0].end = "09:00"
        XCTAssertThrowsError(try PlanValidator.validate(plan)) { error in
            let english = error.localizedDescription(in: .english)
            XCTAssertTrue(english.contains("2026-10-05, task 1"))
            XCTAssertTrue(english.contains("自己的任务"))
            XCTAssertTrue(english.contains("end must be later than start"))
            XCTAssertTrue(error.localizedDescription(in: .chinese).contains("结束时间必须晚于开始时间"))
        }
    }

    func testEnglishStructuralErrorIdentifiesMissingField() throws {
        let json = try PlanValidator.export(PreviewFixtures.week)
        var root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        var days = try XCTUnwrap(root["days"] as? [[String: Any]])
        var items = try XCTUnwrap(days[0]["items"] as? [[String: Any]])
        items[0].removeValue(forKey: "end")
        days[0]["items"] = items
        root["days"] = days
        let invalid = String(decoding: try JSONSerialization.data(withJSONObject: root), as: UTF8.self)
        XCTAssertThrowsError(try PlanValidator.decode(invalid)) { error in
            let message = error.localizedDescription(in: .english)
            XCTAssertTrue(message.contains(".end"))
            XCTAssertTrue(message.contains("2026-10-05, task 1"))
            XCTAssertTrue(message.contains("Missing field"))
        }
    }

    func testEnglishExampleRoundTripAndReflectionValidation() throws {
        XCTAssertEqual(try PlanValidator.export(PlanValidator.decode(PlanValidator.export(PreviewFixtures.englishWeek))), try PlanValidator.export(PreviewFixtures.englishWeek))
        try PlanValidator.validate(PreviewFixtures.englishDenseWeek)
        XCTAssertEqual(try ReflectionSettings.englishDefault.validated(), .englishDefault)
        var settings = ReflectionSettings.englishDefault
        settings.footerTitle = ""
        XCTAssertThrowsError(try settings.validated()) { error in
            XCTAssertEqual(error.localizedDescription(in: .english), "The closing heading cannot be empty. Turn this section off to hide it.")
        }
    }
}
