import Foundation

enum PreviewFixtures {
    /// Live import examples use calendar days in the chosen zone. Fixed fixtures
    /// below remain unchanged so previews and regression tests are reproducible.
    static func exampleWeek(at now: Date = .now, timezone: TimeZone, language: AppLanguage) throws -> WeekPlan {
        let calendar = PlanValidator.calendar(for: timezone)
        let today = calendar.startOfDay(for: now)
        let offset = (calendar.component(.weekday, from: today) + 5) % 7
        guard let monday = calendar.date(byAdding: .day, value: -offset, to: today) else {
            throw PlanIssue(message: "无法生成本周示例，请稍后重试。", english: "Could not create this week’s example. Please try again.")
        }
        let days = try (0..<7).map { index -> PlanDay in
            guard let date = calendar.date(byAdding: .day, value: index, to: monday) else {
                throw PlanIssue(message: "无法生成示例日期。", english: "Could not create the example dates.")
            }
            return PlanDay(date: PlanValidator.dateString(date, calendar: calendar), items: [
                ScheduleItem(start: "08:30", end: "09:00", title: language.text("晨间阅读", "Morning reading"), tip: language.text("记下一条值得回顾的想法", "Keep one idea to return to")),
                ScheduleItem(start: "10:00", end: "11:30", title: language.text("专注时间", "Focus time"), tip: language.text("选一件重要的事，专心完成", "Choose one important task and give it your attention")),
                ScheduleItem(start: "18:00", end: "18:30", title: language.text("散步与回顾", "Walk and reflect"), tip: language.text("放松一下，想想今天的收获", "Take a break and reflect on your day"))
            ])
        }
        let plan = WeekPlan(weekStart: days[0].date, timezone: timezone.identifier, days: days)
        try PlanValidator.validate(plan)
        return plan
    }

    static let week: WeekPlan = {
        let dates = (5...11).map { String(format: "2026-10-%02d", $0) }
        return WeekPlan(weekStart: dates[0], timezone: "America/New_York", days: dates.enumerated().map { index, date in
            let items: [ScheduleItem]
            switch index {
            case 0:
                items = [
                    ScheduleItem(start: "09:00", end: "10:30", title: "金融学习", tip: "结合今天开盘看"),
                    ScheduleItem(start: "11:00", end: "12:00", title: "梳理本周投资研究笔记与待验证的假设", tip: "先整理关键数字，再写三句结论"),
                    ScheduleItem(start: "14:00", end: "15:00", title: "散步", tip: "让眼睛休息一下")
                ]
            case 1:
                items = [ScheduleItem(start: "08:30", end: "09:15", title: "晨间阅读", tip: "记录一个值得追问的问题")]
            default:
                items = []
            }
            return PlanDay(date: date, items: items)
        })
    }()

    static let denseWeek: WeekPlan = {
        let dates = (5...11).map { String(format: "2026-10-%02d", $0) }
        let slots: [(String, String)] = [
            ("06:30", "07:00"), ("07:15", "08:00"), ("08:15", "09:00"),
            ("09:30", "10:15"), ("10:30", "11:15"), ("11:30", "12:00"),
            ("13:00", "14:00"), ("14:30", "15:30"), ("17:00", "18:00"),
            ("19:30", "20:30")
        ]
        let titles = ["晨间准备", "早餐与整理", "阅读", "专注工作", "沟通", "午间复盘",
                      "项目推进", "散步休息", "梳理这一周的研究思路和待验证的假设", "晚间回顾"]
        return WeekPlan(weekStart: dates[0], timezone: "America/New_York",
                        days: dates.enumerated().map { dayIndex, date in
                            let items = slots.enumerated().map { index, slot in
                                ScheduleItem(start: slot.0, end: slot.1,
                                             title: dayIndex == 6 && index == 3 ? "留给自己的时间" : titles[index],
                                             tip: index == 3 ? "先做最重要的一件事" : "保持节奏")
                            }
                            return PlanDay(date: date, items: items)
                        })
    }()

    static let englishWeek: WeekPlan = {
        var plan = week
        plan.days[0].items = [
            ScheduleItem(start: "09:00", end: "10:30", title: "Financial research", tip: "Connect today’s market opening to your notes"),
            ScheduleItem(start: "11:00", end: "12:00", title: "Review this week’s research notes and assumptions", tip: "Start with key numbers, then write three conclusions"),
            ScheduleItem(start: "14:00", end: "15:00", title: "Walk", tip: "Give your eyes a break")
        ]
        plan.days[1].items = [ScheduleItem(start: "08:30", end: "09:15", title: "Reading", tip: "Write down one question to explore")]
        return plan
    }()

    static let englishDenseWeek: WeekPlan = {
        var plan = denseWeek
        let titles = ["Wake up", "Breakfast", "Read", "Focus", "Connect", "Review",
                      "Build", "Walk", "Research notes and assumptions", "Wind down"]
        for day in plan.days.indices {
            for item in plan.days[day].items.indices {
                plan.days[day].items[item].title = titles[item]
                plan.days[day].items[item].tip = item == 3 ? "Start with what matters most" : "Keep your rhythm"
            }
        }
        return plan
    }()

    static let partlyCompletedWeek: WeekPlan = {
        var plan = englishWeek
        plan.days[0].items[0].isCompleted = true
        return plan
    }()

    static let completedWeek: WeekPlan = {
        var plan = englishWeek
        for index in plan.days[0].items.indices { plan.days[0].items[index].isCompleted = true }
        return plan
    }()

    static func time(_ hour: Int, _ minute: Int, day: Int = 5) -> Date {
        let calendar = PlanValidator.calendar(for: TimeZone(identifier: "America/New_York")!)
        return calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 10, day: day, hour: hour, minute: minute))!
    }
}
