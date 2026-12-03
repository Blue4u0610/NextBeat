import Foundation

extension CodingUserInfoKey {
    static let planJSON = CodingUserInfoKey(rawValue: "nextbeat.planJSON")!
    static let requiresTaskIdentity = CodingUserInfoKey(rawValue: "nextbeat.requiresTaskIdentity")!
}

struct ScheduleItem: Codable, Equatable, Identifiable, Sendable {
    var id: String = UUID().uuidString
    var start: String
    var end: String
    var title: String
    var tip: String
    var isCompleted = false

    enum CodingKeys: String, CodingKey { case id, start, end, title, tip, isCompleted }

    init(id: String = UUID().uuidString, start: String, end: String, title: String, tip: String, isCompleted: Bool = false) {
        self.id = id
        self.start = start
        self.end = end
        self.title = title
        self.tip = tip
        self.isCompleted = isCompleted
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        start = try values.decode(String.self, forKey: .start)
        end = try values.decode(String.self, forKey: .end)
        title = try values.decode(String.self, forKey: .title)
        tip = try values.decode(String.self, forKey: .tip)
        // AI input describes a schedule, never authorizes changing local completion records.
        if decoder.userInfo[.planJSON] as? Bool != true {
            if decoder.userInfo[.requiresTaskIdentity] as? Bool == true {
                id = try values.decode(String.self, forKey: .id)
                isCompleted = try values.decode(Bool.self, forKey: .isCompleted)
            } else {
                id = try values.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
                isCompleted = try values.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(start, forKey: .start)
        try values.encode(end, forKey: .end)
        try values.encode(title, forKey: .title)
        try values.encode(tip, forKey: .tip)
        if encoder.userInfo[.planJSON] as? Bool != true {
            try values.encode(id, forKey: .id)
            try values.encode(isCompleted, forKey: .isCompleted)
        }
    }
}

enum TaskFilter: String, CaseIterable, Identifiable {
    case all, todo, completed
    var id: String { rawValue }

    func includes(_ item: ScheduleItem) -> Bool {
        switch self {
        case .all: true
        case .todo: !item.isCompleted
        case .completed: item.isCompleted
        }
    }

    func title(in language: AppLanguage) -> String {
        switch self {
        case .all: language.text("全部", "All")
        case .todo: language.text("待完成", "To do")
        case .completed: language.text("已完成", "Completed")
        }
    }
}

struct PlanDay: Codable, Equatable, Sendable {
    var date: String
    var items: [ScheduleItem]
}

struct WeekPlan: Codable, Equatable, Sendable {
    var weekStart: String
    var timezone: String
    var days: [PlanDay]

    enum CodingKeys: String, CodingKey {
        case weekStart = "week_start"
        case timezone, days
    }
}

struct PlanIssue: LocalizedError, Equatable {
    let message: String
    let english: String
    var errorDescription: String? { message }
}

struct ClockTime: Equatable, Comparable {
    let minutes: Int

    init?(_ text: String, allowsDayEnd: Bool = false) {
        guard text.range(of: #"^[0-9]{2}:[0-9]{2}$"#, options: .regularExpression) != nil else { return nil }
        let parts = text.split(separator: ":")
        guard let hour = Int(parts[0]), let minute = Int(parts[1]) else { return nil }
        if allowsDayEnd && hour == 24 && minute == 0 {
            minutes = 1440
        } else {
            guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
            minutes = hour * 60 + minute
        }
    }

    static func < (lhs: ClockTime, rhs: ClockTime) -> Bool { lhs.minutes < rhs.minutes }
}

enum PlanValidator {
    static func decode(_ json: String) throws -> WeekPlan {
        guard let data = json.data(using: .utf8) else { throw PlanIssue(message: "JSON 不是有效的 UTF-8 文本。", english: "JSON is not valid UTF-8 text.") }
        let plan: WeekPlan
        do {
            let decoder = JSONDecoder()
            decoder.userInfo[.planJSON] = true
            plan = try decoder.decode(WeekPlan.self, from: data)
        } catch {
            throw PlanIssue(message: describeDecodingError(error, json: data, language: .chinese),
                            english: describeDecodingError(error, json: data, language: .english))
        }
        try validate(plan)
        return plan
    }

    static func validate(_ plan: WeekPlan) throws {
        guard let timezone = TimeZone(identifier: plan.timezone) else {
            throw PlanIssue(message: "timezone“\(plan.timezone)”不是有效的 IANA 时区。", english: "timezone “\(plan.timezone)” is not a valid IANA time zone.")
        }
        let calendar = calendar(for: timezone)
        guard let monday = parseDate(plan.weekStart, calendar: calendar),
              calendar.component(.weekday, from: monday) == 2 else {
            throw PlanIssue(message: "week_start 必须是格式为 YYYY-MM-DD 的周一日期。", english: "week_start must be a Monday in YYYY-MM-DD format.")
        }
        guard plan.days.count == 7 else {
            throw PlanIssue(message: "\(plan.weekStart) 这一周必须恰好包含周一至周日连续 7 个 days；当前有 \(plan.days.count) 个。", english: "The week of \(plan.weekStart) must contain exactly 7 consecutive days, Monday through Sunday; found \(plan.days.count).")
        }
        for offset in 0..<7 {
            let expectedDate = calendar.date(byAdding: .day, value: offset, to: monday)!
            let expected = dateString(expectedDate, calendar: calendar)
            let day = plan.days[offset]
            guard day.date == expected else {
                throw PlanIssue(message: "第 \(offset + 1) 天应为 \(expected)，实际为“\(day.date)”。days 必须按日期连续排列。", english: "Day \(offset + 1) must be \(expected), but is “\(day.date)”. List all days in consecutive date order.")
            }
            var previousEnd = -1
            var previousStart = -1
            for (index, item) in day.items.enumerated() {
                let label = "\(day.date) 第 \(index + 1) 项“\(item.title.isEmpty ? "未命名" : item.title)”"
                let englishLabel = "\(day.date), task \(index + 1) “\(item.title.isEmpty ? "Untitled" : item.title)”"
                guard !item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    throw PlanIssue(message: "\(label)：标题不能为空。", english: "\(englishLabel): title must not be empty.")
                }
                guard let start = ClockTime(item.start) else {
                    throw PlanIssue(message: "\(label)：start“\(item.start)”无效，应为 00:00–23:59。", english: "\(englishLabel): start “\(item.start)” is invalid. Use 00:00–23:59.")
                }
                guard let end = ClockTime(item.end, allowsDayEnd: true) else {
                    throw PlanIssue(message: "\(label)：end“\(item.end)”无效，应为 00:00–24:00，且 24:00 只能表示当天结束。", english: "\(englishLabel): end “\(item.end)” is invalid. Use 00:00–23:59, or 24:00 for the end of the day.")
                }
                guard end > start else {
                    throw PlanIssue(message: "\(label)：结束时间必须晚于开始时间；跨午夜事项请拆成两天，或用 24:00 作为当日结束。", english: "\(englishLabel): end must be later than start. Split overnight tasks across two days, or use 24:00 for the end of this day.")
                }
                guard start.minutes >= previousStart else {
                    throw PlanIssue(message: "\(label)：事项未按开始时间排序。", english: "\(englishLabel): tasks must be ordered by start time.")
                }
                guard start.minutes >= previousEnd else {
                    throw PlanIssue(message: "\(label)：与上一项重叠。", english: "\(englishLabel): overlaps the previous task.")
                }
                if isAmbiguousLocalTime(day: expectedDate, time: start, calendar: calendar) {
                    throw PlanIssue(message: "\(label)：start“\(item.start)”在当地时区 \(plan.timezone) 因夏令时回拨重复出现两次，无法确定是哪一次。", english: "\(englishLabel): start “\(item.start)” occurs twice in \(plan.timezone) when daylight saving time ends. Choose an unambiguous time.")
                }
                if isAmbiguousLocalTime(day: expectedDate, time: end, calendar: calendar) {
                    throw PlanIssue(message: "\(label)：end“\(item.end)”在当地时区 \(plan.timezone) 因夏令时回拨重复出现两次，无法确定是哪一次。", english: "\(englishLabel): end “\(item.end)” occurs twice in \(plan.timezone) when daylight saving time ends. Choose an unambiguous time.")
                }
                guard makeDate(day: expectedDate, time: start, calendar: calendar) != nil,
                      makeDate(day: expectedDate, time: end, calendar: calendar) != nil else {
                    throw PlanIssue(message: "\(label)：当地时区 \(plan.timezone) 在该日期不存在此时间（夏令时跳时）。", english: "\(englishLabel): this local time does not exist in \(plan.timezone) on this date because the clocks move forward.")
                }
                previousStart = start.minutes
                previousEnd = end.minutes
            }
        }
    }

    static func sortedForEditing(_ plan: WeekPlan) -> WeekPlan {
        var copy = plan
        for index in copy.days.indices {
            copy.days[index].items.sort {
                (ClockTime($0.start)?.minutes ?? Int.max) < (ClockTime($1.start)?.minutes ?? Int.max)
            }
        }
        return copy
    }

    static func export(_ plan: WeekPlan) throws -> String {
        try validate(plan)
        let encoder = JSONEncoder()
        encoder.userInfo[.planJSON] = true
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes, .sortedKeys]
        let data = try encoder.encode(plan)
        return String(decoding: data, as: UTF8.self)
    }

    static func calendar(for timezone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timezone
        calendar.firstWeekday = 2
        return calendar
    }

    static func parseDate(_ text: String, calendar: Calendar) -> Date? {
        guard text.range(of: #"^[0-9]{4}-[0-9]{2}-[0-9]{2}$"#, options: .regularExpression) != nil else { return nil }
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        let components = DateComponents(timeZone: calendar.timeZone, year: parts[0], month: parts[1], day: parts[2], hour: 12)
        guard let midday = calendar.date(from: components), dateString(midday, calendar: calendar) == text else { return nil }
        return calendar.startOfDay(for: midday)
    }

    static func dateString(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    static func makeDate(day: Date, time: ClockTime, calendar: Calendar) -> Date? {
        if time.minutes == 1440 { return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: day)) }
        let dateParts = calendar.dateComponents([.year, .month, .day], from: day)
        let hour = time.minutes / 60
        let minute = time.minutes % 60
        let components = DateComponents(timeZone: calendar.timeZone, year: dateParts.year, month: dateParts.month, day: dateParts.day, hour: hour, minute: minute)
        guard let result = calendar.date(from: components) else { return nil }
        let roundTrip = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: result)
        guard roundTrip.year == dateParts.year, roundTrip.month == dateParts.month,
              roundTrip.day == dateParts.day, roundTrip.hour == hour, roundTrip.minute == minute else { return nil }
        return result
    }

    private static func isAmbiguousLocalTime(day: Date, time: ClockTime, calendar: Calendar) -> Bool {
        guard time.minutes < 1440 else { return false }
        let components = DateComponents(hour: time.minutes / 60, minute: time.minutes % 60)
        let searchStart = calendar.startOfDay(for: day).addingTimeInterval(-1)
        guard let first = calendar.nextDate(after: searchStart, matching: components,
                                            matchingPolicy: .strict, repeatedTimePolicy: .first),
              let last = calendar.nextDate(after: searchStart, matching: components,
                                           matchingPolicy: .strict, repeatedTimePolicy: .last) else {
            return false
        }
        let expected = dateString(day, calendar: calendar)
        return first != last && dateString(first, calendar: calendar) == expected
            && dateString(last, calendar: calendar) == expected
    }

    private static func describeDecodingError(_ error: Error, json: Data, language: AppLanguage) -> String {
        var path: [CodingKey] = []
        var detail = language.text("JSON 结构有误", "Invalid JSON structure")
        switch error {
        case let DecodingError.keyNotFound(key, context):
            path = context.codingPath + [key]
            detail = language.text("缺少字段", "Missing field")
        case let DecodingError.typeMismatch(_, context), let DecodingError.valueNotFound(_, context), let DecodingError.dataCorrupted(context):
            path = context.codingPath
            detail = context.debugDescription
        default:
            return language.text("JSON 语法错误：\(error.localizedDescription)", "Invalid JSON syntax: \(error.localizedDescription)")
        }
        let location = path.map { key in key.intValue.map { "[\($0)]" } ?? ".\(key.stringValue)" }.joined()
        var hint = ""
        if let root = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
           let days = root["days"] as? [[String: Any]],
           let dayIndex = path.first(where: { $0.intValue != nil })?.intValue,
           days.indices.contains(dayIndex) {
            let day = days[dayIndex]
            hint = " (\(day["date"] as? String ?? language.text("第 \(dayIndex + 1) 天", "day \(dayIndex + 1)"))"
            if let items = day["items"] as? [[String: Any]],
               let itemIndex = path.dropFirst(2).first(where: { $0.intValue != nil })?.intValue,
               items.indices.contains(itemIndex) {
                let title = items[itemIndex]["title"] as? String ?? language.text("未命名", "Untitled")
                hint += language.text(" 第 \(itemIndex + 1) 项“\(title)”", ", task \(itemIndex + 1) “\(title)”")
            }
            hint += ")"
        }
        let node = location.isEmpty ? language.text("根节点", "root") : location
        return language.text("JSON \(node)\(hint)：\(detail)。", "JSON \(node)\(hint): \(detail).")
    }
}
