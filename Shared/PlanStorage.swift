import Foundation

struct PlanArchive: Codable {
    var version = 2
    var plans: [WeekPlan] = []
}

struct PlanRepository {
    let fileURL: URL

    static func appGroup(bundle: Bundle = .main, fileManager: FileManager = .default) throws -> PlanRepository {
        guard let groupID = bundle.object(forInfoDictionaryKey: "NextBeatAppGroup") as? String,
              groupID.hasPrefix("group."), !groupID.contains("$(") else {
            throw PlanIssue(message: "App Group ID 未配置。请检查 App 与 Widget 的 NextBeatAppGroup 和 entitlements。", english: "App Group ID is not configured. Check NextBeatAppGroup and entitlements in both the app and widget.")
        }
        guard let container = fileManager.containerURL(forSecurityApplicationGroupIdentifier: groupID) else {
            throw PlanIssue(message: "无法访问 App Group“\(groupID)”。请检查两个 target 的 Team、App Groups 能力、签名和 Group ID。", english: "Cannot access App Group “\(groupID)”. Check the Team, App Groups capability, signing, and Group ID for both targets.")
        }
        return PlanRepository(fileURL: container.appendingPathComponent("plans-v1.json"))
    }

    func load() throws -> [WeekPlan] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        let archive: PlanArchive
        do {
            struct Header: Decodable { let version: Int }
            let version = try JSONDecoder().decode(Header.self, from: data).version
            guard version == 1 || version == 2 else {
                throw PlanIssue(message: "共享计划文件版本 \(version) 暂不支持。", english: "Shared plan file version \(version) is not supported.")
            }
            let decoder = JSONDecoder()
            decoder.userInfo[.requiresTaskIdentity] = version == 2
            archive = try decoder.decode(PlanArchive.self, from: data)
        } catch let issue as PlanIssue { throw issue }
        catch {
            throw PlanIssue(message: "共享计划文件无法读取：\(error.localizedDescription)。请先备份文件，不要覆盖。", english: "Cannot read the shared plan file: \(error.localizedDescription). Back up the file before making changes.")
        }
        var plans = archive.plans
        if archive.version == 1 {
            // Read-only migration: app and widget derive the same identity before the
            // first save. A widget read must never rewrite a user's archive.
            for week in plans.indices {
                for day in plans[week].days.indices {
                    for item in plans[week].days[day].items.indices {
                        let task = plans[week].days[day].items[item]
                        let identity = [plans[week].weekStart, plans[week].timezone,
                                        plans[week].days[day].date, task.start, task.end, task.title]
                        plans[week].days[day].items[item].id = "legacy:" + (try JSONEncoder().encode(identity)).base64EncodedString()
                        plans[week].days[day].items[item].isCompleted = false
                    }
                }
            }
        }
        try validateArchive(plans)
        return plans.sorted { $0.weekStart < $1.weekStart }
    }

    /// A validated import replaces one week. Only an exact date/time/title match
    /// in the same time zone inherits local identity and completion; tips may change.
    func replace(_ proposed: WeekPlan) throws -> [WeekPlan] {
        try PlanValidator.validate(proposed)
        var plans = try load()
        let previous = plans.first { $0.weekStart == proposed.weekStart && $0.timezone == proposed.timezone }
        var replacement = proposed
        for day in replacement.days.indices {
            let oldItems = previous?.days.first { $0.date == replacement.days[day].date }?.items ?? []
            for index in replacement.days[day].items.indices {
                let item = replacement.days[day].items[index]
                let match = oldItems.first { $0.start == item.start && $0.end == item.end && $0.title == item.title }
                replacement.days[day].items[index].id = match?.id ?? UUID().uuidString
                replacement.days[day].items[index].isCompleted = match?.isCompleted ?? false
            }
        }
        plans.removeAll { $0.weekStart == proposed.weekStart }
        plans.append(replacement)
        return try persist(plans)
    }

    func setCompleted(week: String, day: String, id: String, completed: Bool) throws -> [WeekPlan] {
        try changeDay(week: week, day: day) { items in
            guard let index = items.firstIndex(where: { $0.id == id }) else { throw missingTask(day) }
            items[index].isCompleted = completed
        }
    }

    func updateItem(week: String, day: String, id: String?, item: ScheduleItem) throws -> [WeekPlan] {
        try changeDay(week: week, day: day) { items in
            var updated = item
            if let id {
                guard let index = items.firstIndex(where: { $0.id == id }) else { throw missingTask(day) }
                updated.id = id
                updated.isCompleted = items[index].isCompleted
                items[index] = updated
            } else {
                updated.id = UUID().uuidString
                updated.isCompleted = false
                items.append(updated)
            }
            items.sort { $0.start < $1.start }
        }
    }

    func deleteItem(week: String, day: String, id: String) throws -> [WeekPlan] {
        try changeDay(week: week, day: day) { items in
            guard let index = items.firstIndex(where: { $0.id == id }) else { throw missingTask(day) }
            items.remove(at: index)
        }
    }

    private func changeDay(week: String, day: String, change: (inout [ScheduleItem]) throws -> Void) throws -> [WeekPlan] {
        var plans = try load()
        guard let weekIndex = plans.firstIndex(where: { $0.weekStart == week }),
              let dayIndex = plans[weekIndex].days.firstIndex(where: { $0.date == day }) else { throw missingTask(day) }
        try change(&plans[weekIndex].days[dayIndex].items)
        return try persist(plans)
    }

    private func missingTask(_ day: String) -> PlanIssue {
        PlanIssue(message: "\(day)：找不到这项任务。请关闭编辑页后重试。", english: "\(day): this task no longer exists. Close the editor and try again.")
    }

    private func validateArchive(_ plans: [WeekPlan]) throws {
        var weeks = Set<String>()
        for plan in plans {
            try PlanValidator.validate(plan)
            guard weeks.insert(plan.weekStart).inserted else {
                throw PlanIssue(message: "共享计划文件含重复周 \(plan.weekStart)。", english: "The shared plan file contains a duplicate week: \(plan.weekStart).")
            }
            var identifiers = Set<String>()
            for day in plan.days {
                for item in day.items {
                    guard !item.id.isEmpty, identifiers.insert(item.id).inserted else {
                        throw PlanIssue(message: "\(day.date)“\(item.title)”的任务标识重复或缺失，未修改计划。", english: "\(day.date), “\(item.title)”: duplicate or missing task identity. Plans were not changed.")
                    }
                }
            }
        }
    }

    private func persist(_ proposed: [WeekPlan]) throws -> [WeekPlan] {
        let plans = proposed.sorted { $0.weekStart < $1.weekStart }
        try validateArchive(plans)
        let data = try JSONEncoder().encode(PlanArchive(plans: plans))
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            let original = try Data(contentsOf: fileURL)
            struct Header: Decodable { let version: Int }
            if try JSONDecoder().decode(Header.self, from: original).version == 1 {
                let backup = fileURL.appendingPathExtension("before-completion.backup")
                if !FileManager.default.fileExists(atPath: backup.path) {
                    try original.write(to: backup, options: .atomic)
                }
            }
        }
        try data.write(to: fileURL, options: .atomic)
        let verified = try load()
        guard verified == plans else { throw PlanIssue(message: "共享计划保存后校验失败。", english: "The saved shared plan could not be verified.") }
        return verified
    }
}
