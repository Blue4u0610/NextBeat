import Foundation

/// Stored in the App Group so the app and every widget use the same language.
enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case chinese = "zh-Hans"
    case english = "en"

    var id: String { rawValue }
    var nativeName: String { self == .chinese ? "简体中文" : "English" }
    var locale: Locale { Locale(identifier: rawValue) }

    func text(_ chinese: String, _ english: String) -> String {
        self == .chinese ? chinese : english
    }

    var weekdays: [String] {
        self == .chinese
            ? ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
            : ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    }

    func month(_ number: Int) -> String {
        guard (1...12).contains(number) else { return "" }
        return text("\(number)月", ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][number - 1])
    }
}

private struct LanguageArchive: Codable {
    var version = 1
    var language: AppLanguage
}

struct LanguageRepository {
    let fileURL: URL

    static func appGroup() throws -> LanguageRepository {
        let plans = try PlanRepository.appGroup()
        return LanguageRepository(fileURL: plans.fileURL.deletingLastPathComponent()
            .appendingPathComponent("language-v1.json"))
    }

    func load() throws -> AppLanguage {
        // Keep the existing Chinese experience when upgrading an older installation.
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return .chinese }
        let archive: LanguageArchive
        do {
            archive = try JSONDecoder().decode(LanguageArchive.self, from: Data(contentsOf: fileURL))
        } catch {
            throw PlanIssue(message: "无法读取共享语言设置。请保留原文件并检查 App Group。",
                            english: "Unable to read the shared language setting. Keep the existing file and check the App Group.")
        }
        guard archive.version == 1 else {
            throw PlanIssue(message: "暂不支持此版本的语言设置。",
                            english: "This version of the language settings is not supported.")
        }
        return archive.language
    }

    @discardableResult
    func save(_ language: AppLanguage) throws -> AppLanguage {
        _ = try load()
        let data = try JSONEncoder().encode(LanguageArchive(language: language))
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
        let verified = try load()
        guard verified == language else {
            throw PlanIssue(message: "共享语言设置保存后校验失败。",
                            english: "The saved language setting could not be verified.")
        }
        return verified
    }
}

extension Error {
    func localizedDescription(in language: AppLanguage) -> String {
        if let issue = self as? PlanIssue {
            return language.text(issue.message, issue.english)
        }
        // Foundation supplies localized messages for file-system and other system errors.
        return localizedDescription
    }
}

#if canImport(SwiftUI)
import SwiftUI

private struct NextBeatLanguageKey: EnvironmentKey {
    static let defaultValue: AppLanguage = .chinese
}

extension EnvironmentValues {
    var nextBeatLanguage: AppLanguage {
        get { self[NextBeatLanguageKey.self] }
        set { self[NextBeatLanguageKey.self] = newValue }
    }
}
#endif
