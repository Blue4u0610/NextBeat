import SwiftUI

enum NextBeatPalette {
    static let accent = Color("BrandAccent")
}

private enum NextBeatTab: Hashable { case today, week, importPlan, settings }

struct ContentView: View {
    @Environment(\.nextBeatLanguage) private var language
    @EnvironmentObject private var model: NextBeatModel
    @State private var tab: NextBeatTab = .today

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { HomeView() }
                .tabItem { Label(language.text("今日", "Today"), systemImage: "sun.max") }
                .tag(NextBeatTab.today)
            NavigationStack { WeekView() }
                .tabItem { Label(language.text("周计划", "Week"), systemImage: "calendar") }
                .tag(NextBeatTab.week)
            NavigationStack { ImportView() }
                .tabItem { Label(language.text("导入", "Import"), systemImage: "square.and.arrow.down") }
                .tag(NextBeatTab.importPlan)
            NavigationStack { ReflectionSettingsView() }
                .tabItem { Label(language.text("设置", "Settings"), systemImage: "gearshape") }
                .tag(NextBeatTab.settings)
        }
        .tint(NextBeatPalette.accent)
        .overlay(alignment: .top) {
            if let issue = model.storageIssue ?? model.reflectionIssue ?? model.languageIssue {
                Text(language.text("共享存储错误：", "Shared storage error: ") + issue.localizedDescription(in: language))
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(.red)
                    .accessibilityAddTraits(.isStaticText)
            }
        }
    }
}

struct HomeView: View {
    @Environment(\.nextBeatLanguage) private var language
    @EnvironmentObject private var model: NextBeatModel
    var now: Date? = nil
    @State private var filter: TaskFilter = .all
    @State private var actionError: Error?
    @State private var editor: EditorRoute?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let snapshot = PlanEngine.snapshot(in: model.plans, at: now ?? context.date)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(language.text("今天，按自己的节奏", "Find your rhythm"))
                            .font(.title.bold())
                        Text(snapshot.today.map { "\($0) · \(snapshot.timezone ?? "")" } ?? language.text("当前没有可用的本周计划", "No plan for this week yet"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    DayStatusCard(snapshot: snapshot) { task in
                        guard let plan = PlanEngine.activePlan(in: model.plans, at: now ?? context.date) else { return }
                        setCompleted(task.item, plan: plan, day: task.day)
                    }

                    if snapshot.phase == .noPlan {
                        Text(language.text("在“导入”页粘贴你的 AI Agent 生成的七天 JSON，验证后保存。", "Paste the seven-day JSON from your AI agent in Import, then review and save it."))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)
                    } else if let plan = PlanEngine.activePlan(in: model.plans, at: now ?? context.date),
                              let day = plan.days.first(where: { $0.date == snapshot.today }) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(language.text("今日课表", "Today’s schedule"))
                                .font(.headline)
                            TaskProgressView(items: day.items)
                            TaskFilterControl(selection: $filter)
                            let visibleItems = day.items.filter { filter.includes($0) }
                            if visibleItems.isEmpty { TaskListEmptyView(items: day.items, filter: filter) }
                            ForEach(visibleItems) { item in
                                HStack(alignment: .center, spacing: 4) {
                                    CompletionButton(item: item) { setCompleted(item, plan: plan, day: day.date) }
                                    Button {
                                        editor = EditorRoute(week: plan.weekStart, day: day.date, itemID: item.id, item: item)
                                    } label: {
                                        TaskRow(item: item,
                                            isCurrent: snapshot.current?.item.id == item.id,
                                            isPast: ClockTime(item.end, allowsDayEnd: true).map { end in
                                                let calendar = PlanValidator.calendar(for: TimeZone(identifier: plan.timezone)!)
                                                let dayStart = PlanValidator.parseDate(day.date, calendar: calendar)!
                                                return (PlanValidator.makeDate(day: dayStart, time: end, calendar: calendar) ?? .distantFuture) <= (now ?? context.date)
                                            } ?? false)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("today-edit-task-" + item.id)
                                    .accessibilityHint(language.text("双击编辑", "Double-tap to edit"))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(20)
                .frame(maxWidth: 650)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
        }
        .navigationTitle("NextBeat")
        .sheet(item: $editor) { route in
            TaskEditorView(item: route.item, day: route.day) { newItem in
                try model.updateItem(week: route.week, day: route.day, id: route.itemID, item: newItem)
            }
        }
        .alert(language.text("操作失败", "Couldn’t save changes"), isPresented: Binding(get: { actionError != nil }, set: { if !$0 { actionError = nil } })) {
            Button(language.text("好", "OK"), role: .cancel) { actionError = nil }
        } message: { Text(actionError?.localizedDescription(in: language) ?? "") }
    }

    private func setCompleted(_ item: ScheduleItem, plan: WeekPlan, day: String) {
        do { try model.setCompleted(week: plan.weekStart, day: day, id: item.id, completed: !item.isCompleted) }
        catch { actionError = error }
    }
}

struct DayStatusCard: View {
    @Environment(\.nextBeatLanguage) private var language
    let snapshot: DaySnapshot
    var onToggle: ((TaskOccurrence) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            switch snapshot.phase {
            case .current:
                if let current = snapshot.current {
                    Label(language.text("正在进行", "Now"), systemImage: "circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(NextBeatPalette.accent)
                    Text(current.item.title)
                        .font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    Text(language.text("\(current.item.start)–\(current.item.end) · \(current.item.end) 结束", "\(current.item.start)–\(current.item.end)"))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    if !current.item.tip.isEmpty {
                        Text(current.item.tip)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(NextBeatPalette.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
                    }
                    completionAction(current)
                    Divider()
                    if let next = snapshot.next {
                        nextLine(next)
                    } else {
                        Text(language.text("今天没有下一项", "No more tasks today"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            case .gap:
                Label(language.text("当前是日程空档", "Free time"), systemImage: "cup.and.saucer")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(NextBeatPalette.accent)
                if let next = snapshot.next {
                    Text(language.text("接下来 · \(next.item.start)", "Up next · \(next.item.start)"))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Text(next.item.title)
                        .font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    if !next.item.tip.isEmpty { Text(next.item.tip).foregroundStyle(.secondary) }
                    completionAction(next)
                }
            case .done:
                Label(language.text("今日日程已结束", "Schedule ended"), systemImage: "clock")
                    .font(.title2.bold())
                    .foregroundStyle(NextBeatPalette.accent)
                Text(language.text("还有 \(snapshot.remainingCount) 项未标记完成，可在下方继续记录。", "\(snapshot.remainingCount) tasks are still open. You can update them below."))
                    .foregroundStyle(.secondary)
            case .completed:
                Label(language.text("今日全部完成", "All done for today"), systemImage: "checkmark.circle.fill")
                    .font(.title2.bold()).foregroundStyle(NextBeatPalette.accent)
                Text(language.text("已完成今天全部 \(snapshot.totalCount) 项任务。", "You’ve completed all \(snapshot.totalCount) tasks today."))
                    .foregroundStyle(.secondary)
            case .emptyDay:
                Label(language.text("今天没有安排", "A day to yourself"), systemImage: "leaf")
                    .font(.title2.bold())
                    .foregroundStyle(NextBeatPalette.accent)
                Text(language.text("留一点空白给自己，也可以在周计划中添加事项。", "Enjoy some space in your day, or add a task in Week."))
                    .foregroundStyle(.secondary)
            case .noPlan:
                Label(language.text("本周还没有计划", "No plan this week"), systemImage: "calendar.badge.plus")
                    .font(.title2.bold())
                    .foregroundStyle(NextBeatPalette.accent)
                Text(language.text("导入一份完整的七天计划后，桌面小组件也会显示。", "Import a full seven-day plan to see it here and on your Home Screen."))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
    }

    @ViewBuilder
    private func completionAction(_ task: TaskOccurrence) -> some View {
        if let onToggle {
            Button { onToggle(task) } label: {
                Label(language.text(task.item.isCompleted ? "已完成 · 撤销" : "标记完成", task.item.isCompleted ? "Completed · Undo" : "Mark complete"),
                      systemImage: task.item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("focus-completion-" + task.item.id)
        }
    }

    private func nextLine(_ next: TaskOccurrence) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(language.text("下一项", "Up next"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(next.item.start)
                .font(.subheadline.monospacedDigit().weight(.semibold))
            Text((next.item.isCompleted ? "✓ " : "") + next.item.title)
                .font(.subheadline)
                .lineLimit(2)
        }
    }
}

struct TaskRow: View {
    @Environment(\.nextBeatLanguage) private var language
    @Environment(\.dynamicTypeSize) private var textSize
    let item: ScheduleItem
    var isCurrent = false
    var isPast = false

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) { startTime; endTime }.fixedSize()
                        VStack(alignment: .leading, spacing: 3) { startTime; endTime }
                    }
                    .font(.caption.monospacedDigit())
                    details
                }
            } else {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) { startTime; endTime }
                        .font(.subheadline.monospacedDigit())
                        .frame(width: 48, alignment: .leading)
                    Rectangle()
                        .fill(isCurrent ? NextBeatPalette.accent : Color.gray.opacity(0.35))
                        .frame(width: 3)
                    details
                }
            }
        }
        .foregroundStyle(item.isCompleted || isPast ? Color.secondary : Color.primary)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isCurrent ? NextBeatPalette.accent.opacity(0.10) : Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 15))
        .accessibilityElement(children: .combine)
        .accessibilityValue(item.isCompleted ? language.text("已完成", "Completed") : language.text("待完成", "To do"))
    }

    private var startTime: some View { Text(item.start).accessibilityLabel(language.text("开始 \(item.start)", "Start \(item.start)")) }
    private var endTime: some View { Text(item.end).foregroundStyle(.secondary).accessibilityLabel(language.text("结束 \(item.end)", "End \(item.end)")) }

    private var details: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.title)
                    .font(.body.weight(isCurrent ? .semibold : .regular))
                    .fixedSize(horizontal: false, vertical: true)
                if item.isCompleted { Image(systemName: "checkmark").font(.caption.weight(.semibold)).foregroundStyle(.secondary) }
                if isCurrent { Image(systemName: "circle.fill").font(.caption2).foregroundStyle(NextBeatPalette.accent) }
            }
            if !item.tip.isEmpty {
                Text(item.tip)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("当前任务") {
    NavigationStack { HomeView(now: PreviewFixtures.time(9, 30)) }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.week]))
}

#Preview("当前任务 · 长标题") {
    NavigationStack { HomeView(now: PreviewFixtures.time(11, 30)) }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.week]))
        .environment(\.dynamicTypeSize, .accessibility1)
}

#Preview("空档 · 深色") {
    NavigationStack { HomeView(now: PreviewFixtures.time(10, 45)) }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.week]))
        .preferredColorScheme(.dark)
}

#Preview("全天结束") {
    NavigationStack { HomeView(now: PreviewFixtures.time(18, 0)) }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.week]))
}

#Preview("无计划 · 大字") {
    NavigationStack { HomeView(now: PreviewFixtures.time(9, 30)) }
        .environmentObject(NextBeatModel(previewPlans: []))
        .environment(\.dynamicTypeSize, .accessibility2)
}

#Preview("English · long title · dark") {
    NavigationStack { HomeView(now: PreviewFixtures.time(11, 30)) }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.englishWeek]))
        .environment(\.nextBeatLanguage, .english)
        .environment(\.locale, AppLanguage.english.locale)
        .preferredColorScheme(.dark)
        .environment(\.dynamicTypeSize, .accessibility1)
}


struct CompletionButton: View {
    @Environment(\.nextBeatLanguage) private var language
    let item: ScheduleItem
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 23, weight: .regular))
                .foregroundStyle(item.isCompleted ? NextBeatPalette.accent : Color.secondary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.isCompleted ? language.text("撤销完成：\(item.title)", "Reopen: \(item.title)") : language.text("标记完成：\(item.title)", "Complete: \(item.title)"))
        .accessibilityValue(item.isCompleted ? language.text("已完成", "Completed") : language.text("待完成", "To do"))
        .accessibilityIdentifier("completion-" + item.id)
    }
}

struct TaskProgressView: View {
    @Environment(\.nextBeatLanguage) private var language
    let items: [ScheduleItem]
    private var count: Int { items.filter(\.isCompleted).count }

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 7) {
                Text(language.text("已完成 \(count) / \(items.count)", "\(count) of \(items.count) completed"))
                    .font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                    .accessibilityIdentifier("completion-progress")
                ProgressView(value: Double(count), total: Double(items.count))
                    .tint(NextBeatPalette.accent).accessibilityHidden(true)
            }
        }
    }
}

struct TaskFilterControl: View {
    @Environment(\.nextBeatLanguage) private var language
    @Environment(\.dynamicTypeSize) private var textSize
    @Binding var selection: TaskFilter

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                picker.pickerStyle(.menu)
            } else {
                picker.pickerStyle(.segmented)
            }
        }
        .accessibilityIdentifier("task-filter")
    }

    private var picker: some View {
        Picker(language.text("任务筛选", "Task filter"), selection: $selection) {
            ForEach(TaskFilter.allCases) { filter in
                Text(filter.title(in: language)).tag(filter)
            }
        }
    }
}

struct TaskListEmptyView: View {
    @Environment(\.nextBeatLanguage) private var language
    let items: [ScheduleItem]
    let filter: TaskFilter

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: items.isEmpty ? "calendar" : filter == .todo ? "checkmark.circle" : "circle.dashed")
                .font(.subheadline.weight(.semibold))
            Text(detail).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 15))
        .accessibilityIdentifier("task-filter-empty")
    }

    private var title: String {
        if items.isEmpty { return language.text("这一天没有安排", "No tasks on this day") }
        return filter == .todo ? language.text("全部完成了", "Everything is complete") : language.text("还没有已完成的任务", "No completed tasks yet")
    }

    private var detail: String {
        if items.isEmpty { return language.text("添加一项任务，或导入更新后的周计划。", "Add a task or import an updated weekly plan.") }
        return filter == .todo ? language.text("可切换到“已完成”查看或撤销。", "Switch to Completed to review or reopen a task.") : language.text("轻点任务旁的圆圈，记录你的进度。", "Tap the circle beside a task to record your progress.")
    }
}


#Preview("Completion · English · large text") {
    NavigationStack { HomeView(now: PreviewFixtures.time(9, 30)) }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.partlyCompletedWeek]))
        .environment(\.nextBeatLanguage, .english)
        .environment(\.dynamicTypeSize, .accessibility1)
}

#Preview("All completed · dark") {
    NavigationStack { HomeView(now: PreviewFixtures.time(18, 0)) }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.completedWeek]))
        .environment(\.nextBeatLanguage, .english)
        .preferredColorScheme(.dark)
}
