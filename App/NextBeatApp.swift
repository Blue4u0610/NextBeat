import SwiftUI
import WidgetKit

@main
struct NextBeatApp: App {
    @StateObject private var model = NextBeatModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .environment(\.nextBeatLanguage, model.language)
                .environment(\.locale, model.language.locale)
        }
    }
}

@MainActor
final class NextBeatModel: ObservableObject {
    @Published private(set) var plans: [WeekPlan] = []
    @Published private(set) var reflectionSettings = ReflectionSettings.defaultValue
    @Published var selectedWeekStart: String?
    @Published private(set) var language: AppLanguage = .chinese
    @Published var languageIssue: Error?
    @Published var storageIssue: Error?
    @Published var reflectionIssue: Error?

    private let repository: PlanRepository?
    private var reflectionRepository: ReflectionRepository?
    private var languageRepository: LanguageRepository?

    init(previewPlans: [WeekPlan]? = nil, previewLanguage: AppLanguage = .chinese) {
        if let previewPlans {
            repository = nil
            language = previewLanguage
            plans = previewPlans
            selectedWeekStart = previewPlans.last?.weekStart
            return
        }
        do {
            try Self.verifyWidgetConfiguration()
            do {
                let languageStore = try LanguageRepository.appGroup()
                languageRepository = languageStore
                language = try languageStore.load()
            } catch {
                languageIssue = error
            }
            let store = try PlanRepository.appGroup()
            let loaded = try store.load()
            repository = store
            plans = loaded
            selectedWeekStart = PlanEngine.activePlan(in: plans, at: .now)?.weekStart ?? plans.last?.weekStart
            do {
                let settingsStore = try ReflectionRepository.appGroup()
                reflectionRepository = settingsStore
                reflectionSettings = try settingsStore.load()
            } catch {
                reflectionIssue = error
            }
        } catch {
            repository = nil
            storageIssue = error
        }
    }

    private static func verifyWidgetConfiguration() throws {
        guard let appGroup = Bundle.main.object(forInfoDictionaryKey: "NextBeatAppGroup") as? String,
              let plugIns = Bundle.main.builtInPlugInsURL,
              let widgetBundle = Bundle(url: plugIns.appendingPathComponent("NextBeatWidget.appex")),
              let widgetGroup = widgetBundle.object(forInfoDictionaryKey: "NextBeatAppGroup") as? String,
              appGroup == widgetGroup else {
            throw PlanIssue(message: "App 与 Widget 的 App Group 配置不一致，或 Widget 未嵌入 App。请检查两个 target 的 NextBeatAppGroup、entitlements 和嵌入设置。", english: "The app and widget App Groups do not match, or the widget is not embedded. Check NextBeatAppGroup, entitlements, and embedding for both targets.")
        }
    }

    private static var unavailableStorage: PlanIssue {
        PlanIssue(message: "共享存储不可用。请检查 App Group 配置。",
                  english: "Shared storage is unavailable. Check the App Group configuration.")
    }

    func setLanguage(_ proposed: AppLanguage) throws {
        guard let languageRepository else {
            throw languageIssue ?? storageIssue ?? Self.unavailableStorage
        }
        do {
            // Publish only after both app and widget can read the persisted choice.
            language = try languageRepository.save(proposed)
            languageIssue = nil
            WidgetCenter.shared.reloadTimelines(ofKind: "NextBeatWidget")
        } catch {
            languageIssue = error
            throw error
        }
    }

    var selectedPlan: WeekPlan? {
        plans.first { $0.weekStart == selectedWeekStart } ?? plans.last
    }

    func save(_ plan: WeekPlan) throws {
        guard let repository else {
            throw storageIssue ?? Self.unavailableStorage
        }
        let updated = try repository.replace(plan)
        plans = updated
        selectedWeekStart = plan.weekStart
        storageIssue = nil
        WidgetCenter.shared.reloadTimelines(ofKind: "NextBeatWidget")
    }

    func saveReflectionSettings(_ proposed: ReflectionSettings) throws {
        guard let reflectionRepository else {
            throw reflectionIssue ?? storageIssue ?? Self.unavailableStorage
        }
        reflectionSettings = try reflectionRepository.save(proposed)
        reflectionIssue = nil
        WidgetCenter.shared.reloadTimelines(ofKind: "NextBeatWidget")
    }

    func updateItem(week: String, day: String, index: Int?, item: ScheduleItem) throws {
        guard var plan = plans.first(where: { $0.weekStart == week }),
              let dayIndex = plan.days.firstIndex(where: { $0.date == day }) else {
            throw PlanIssue(message: "找不到 \(day) 的计划。", english: "No plan was found for \(day).")
        }
        if let index {
            guard plan.days[dayIndex].items.indices.contains(index) else { throw PlanIssue(message: "找不到这项任务。", english: "This task could not be found.") }
            plan.days[dayIndex].items[index] = item
        } else {
            plan.days[dayIndex].items.append(item)
        }
        try save(PlanValidator.sortedForEditing(plan))
    }

    func deleteItem(week: String, day: String, index: Int) throws {
        guard var plan = plans.first(where: { $0.weekStart == week }),
              let dayIndex = plan.days.firstIndex(where: { $0.date == day }),
              plan.days[dayIndex].items.indices.contains(index) else {
            throw PlanIssue(message: "找不到这项任务。", english: "This task could not be found.")
        }
        plan.days[dayIndex].items.remove(at: index)
        try save(plan)
    }
}
