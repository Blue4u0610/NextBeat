import SwiftUI
import UIKit

struct EditorRoute: Identifiable {
    let id = UUID()
    let week: String
    let day: String
    let itemID: String?
    let item: ScheduleItem?
}

struct WeekView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.nextBeatLanguage) private var language
    @EnvironmentObject private var model: NextBeatModel
    @State private var selectedDay: String?
    @State private var editor: EditorRoute?
    @State private var showingExport = false
    @State private var filter: TaskFilter = .all
    @State private var actionError: Error?
    @State private var pendingDeletion: EditorRoute?

    private var plan: WeekPlan? { model.selectedPlan }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let plan {
                    weekHeader(plan)
                    daySelector(plan)
                    if let day = plan.days.first(where: { $0.date == selectedDay }) ?? plan.days.first {
                        TimelineView(.periodic(from: .now, by: 30)) { timeline in
                            dayContent(plan: plan, day: day, now: timeline.date)
                        }
                    }
                } else {
                    ContentUnavailableView(language.text("还没有周计划", "No weekly plans yet"), systemImage: "calendar", description: Text(language.text("在“导入”页粘贴完整的七天 JSON。", "Paste a full seven-day JSON plan in Import.")))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                }
            }
            .padding(20)
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(language.text("周计划", "Week"))
        .sheet(item: $editor) { route in
            TaskEditorView(item: route.item, day: route.day) { newItem in
                try model.updateItem(week: route.week, day: route.day, id: route.itemID, item: newItem)
            }
        }
        .sheet(isPresented: $showingExport) {
            if let plan { ExportView(plan: plan) }
        }
        .alert(language.text("操作失败", "Couldn’t save changes"), isPresented: Binding(get: { actionError != nil }, set: { if !$0 { actionError = nil } })) {
            Button(language.text("好", "OK"), role: .cancel) { actionError = nil }
        } message: {
            Text(actionError?.localizedDescription(in: language) ?? "")
        }
        .alert(language.text("删除这项任务？", "Delete this task?"), isPresented: Binding(
            get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }
        ), presenting: pendingDeletion) { route in
            Button(language.text("取消", "Cancel"), role: .cancel) { pendingDeletion = nil }
            Button(language.text("删除", "Delete"), role: .destructive) {
                pendingDeletion = nil
                guard let id = route.itemID else { return }
                do { try model.deleteItem(week: route.week, day: route.day, id: id) }
                catch { actionError = error }
            }
        } message: { route in
            if let item = route.item {
                Text("\(item.title)\n\(route.day) · \(item.start)–\(item.end)\n\n" + language.text("删除后无法撤销。", "This can’t be undone."))
            }
        }
        .onAppear { selectTodayIfNeeded() }
        .onChange(of: model.selectedWeekStart) { _, _ in selectTodayIfNeeded(force: true) }
    }

    private func weekHeader(_ plan: WeekPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(language.text("\(plan.weekStart) 开始的一周", "Week of \(plan.weekStart)"))
                .font(.title2.bold())
            Text(plan.timezone)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            let actionsLayout = textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(spacing: 12))
            actionsLayout {
                Menu {
                    ForEach(model.plans, id: \.weekStart) { week in
                        Button(week.weekStart) { model.selectedWeekStart = week.weekStart }
                    }
                } label: {
                    Label(language.text("选择周", "Choose week"), systemImage: "calendar")
                }
                Button { showingExport = true } label: {
                    Label(language.text("导出 JSON", "Export JSON"), systemImage: "square.and.arrow.up")
                }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func daySelector(_ plan: WeekPlan) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(plan.days.indices, id: \.self) { index in
                    let day = plan.days[index]
                    Button {
                        selectedDay = day.date
                    } label: {
                        VStack(spacing: 4) {
                            Text(language.weekdays[index])
                                .font(.caption)
                            Text(String(day.date.suffix(2)))
                                .font(.headline.monospacedDigit())
                        }
                        .frame(minWidth: 48)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 4)
                        .background(selectedDay == day.date ? NextBeatPalette.accent : Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(selectedDay == day.date ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private func dayContent(plan: WeekPlan, day: PlanDay, now: Date) -> some View {
        let calendar = PlanValidator.calendar(for: TimeZone(identifier: plan.timezone)!)
        let dayStart = PlanValidator.parseDate(day.date, calendar: calendar)!
        return VStack(alignment: .leading, spacing: 12) {
            let headerLayout = textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(spacing: 8))
            headerLayout {
                Text(day.date)
                    .font(.headline)
                if !textSize.isAccessibilitySize { Spacer() }
                Button {
                    editor = EditorRoute(week: plan.weekStart, day: day.date, itemID: nil, item: nil)
                } label: {
                    Label(language.text("添加事项", "Add task"), systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(NextBeatPalette.accent)
            }
            TaskProgressView(items: day.items)
            TaskFilterControl(selection: $filter)
            let visibleItems = day.items.filter { filter.includes($0) }
            if visibleItems.isEmpty { TaskListEmptyView(items: day.items, filter: filter) }
            ForEach(visibleItems) { item in
                let start = ClockTime(item.start).flatMap { PlanValidator.makeDate(day: dayStart, time: $0, calendar: calendar) }
                let end = ClockTime(item.end, allowsDayEnd: true).flatMap { PlanValidator.makeDate(day: dayStart, time: $0, calendar: calendar) }
                HStack(spacing: 4) {
                    CompletionButton(item: item) {
                        do { try model.setCompleted(week: plan.weekStart, day: day.date, id: item.id, completed: !item.isCompleted) }
                        catch { actionError = error }
                    }
                    Button {
                        editor = EditorRoute(week: plan.weekStart, day: day.date, itemID: item.id, item: item)
                    } label: {
                        TaskRow(item: item, isCurrent: start.map { $0 <= now && now < (end ?? .distantPast) } ?? false,
                                isPast: end.map { $0 <= now } ?? false)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("edit-task-" + item.id)
                    .accessibilityHint(language.text("双击编辑", "Double-tap to edit"))
                    Button(role: .destructive) {
                        pendingDeletion = EditorRoute(week: plan.weekStart, day: day.date, itemID: item.id, item: item)
                    } label: {
                        Image(systemName: "trash").font(.footnote)
                            .frame(minWidth: 36, minHeight: 44)
                    }
                    .accessibilityLabel(language.text("删除\(item.title)", "Delete \(item.title)"))
                }
            }
            Text(language.text("轻点圆圈记录完成，轻点事项编辑。更改后会请求小组件刷新。", "Tap a circle to track completion, or a task to edit. Changes request a widget refresh."))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func selectTodayIfNeeded(force: Bool = false) {
        guard let plan else { selectedDay = nil; return }
        if !force, let selectedDay, plan.days.contains(where: { $0.date == selectedDay }) { return }
        let calendar = PlanValidator.calendar(for: TimeZone(identifier: plan.timezone)!)
        let today = PlanValidator.dateString(.now, calendar: calendar)
        selectedDay = plan.days.contains(where: { $0.date == today }) ? today : plan.days[0].date
    }
}

struct TaskEditorView: View {
    @Environment(\.nextBeatLanguage) private var language
    @Environment(\.dismiss) private var dismiss
    let day: String
    let save: (ScheduleItem) throws -> Void
    @State private var title: String
    @State private var tip: String
    @State private var start: String
    @State private var end: String
    @State private var error: Error?

    init(item: ScheduleItem?, day: String, save: @escaping (ScheduleItem) throws -> Void) {
        self.day = day
        self.save = save
        _title = State(initialValue: item?.title ?? "")
        _tip = State(initialValue: item?.tip ?? "")
        _start = State(initialValue: item?.start ?? "09:00")
        _end = State(initialValue: item?.end ?? "10:00")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(language.text("\(day) · 事项", "\(day) · Task")) {
                    TextField(language.text("标题", "Title"), text: $title, axis: .vertical)
                        .lineLimit(1...4)
                        .accessibilityLabel(language.text("标题", "Title"))
                        .accessibilityIdentifier("task-title-field")
                    TextField(language.text("一句提示（可留空）", "A short reminder (optional)"), text: $tip, axis: .vertical)
                        .lineLimit(1...4)
                        .accessibilityLabel(language.text("一句提示（可留空）", "A short reminder (optional)"))
                        .accessibilityIdentifier("task-tip-field")
                }
                Section(language.text("时间 · 所属计划时区", "Time · plan’s time zone")) {
                    TextField(language.text("开始 HH:mm", "Start HH:mm"), text: $start)
                        .keyboardType(.numbersAndPunctuation)
                    TextField(language.text("结束 HH:mm", "End HH:mm"), text: $end)
                        .keyboardType(.numbersAndPunctuation)
                    Text(language.text("结束可填 24:00，表示次日 00:00；其他跨午夜事项需要拆成两天。", "Use 24:00 for the end of the day. Split other overnight tasks across two days."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let error {
                    Section { Text(error.localizedDescription(in: language)).foregroundStyle(.red) }
                }
                Section {
                    Button(language.text("保存事项", "Save task"), action: commit)
                        .frame(maxWidth: .infinity)
                        .fontWeight(.semibold)
                }
            }
            .navigationTitle(language.text("编辑事项", "Edit task"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("取消", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("保存", "Save"), action: commit)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func commit() {
        do {
            try save(ScheduleItem(start: start, end: end, title: title, tip: tip))
            dismiss()
        } catch {
            self.error = error
        }
    }
}

struct ExportView: View {
    @Environment(\.nextBeatLanguage) private var language
    @Environment(\.dismiss) private var dismiss
    let plan: WeekPlan
    private let result: Result<String, Error>

    init(plan: WeekPlan) {
        self.plan = plan
        var exportPlan = plan
        #if DEBUG
        // Exercise export failure without damaging the saved plan in UI tests.
        if ProcessInfo.processInfo.environment["NEXTBEAT_UI_TEST_EXPORT_FAILURE"] == "1" {
            exportPlan.days = []
        }
        #endif
        result = Result { try PlanValidator.export(exportPlan) }
    }

    private var json: String? { try? result.get() }

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(language.text("导出包含计划内容，不包含本机完成记录。重新导入同一周时，仍会保留匹配任务的完成状态。", "Exports contain the schedule, not local completion history. Re-importing on this device preserves matching tasks’ completion."))
                    .font(.footnote).foregroundStyle(.secondary).padding()
                switch result {
                case .success(let json):
                    Text(json)
                        .font(.footnote.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .accessibilityIdentifier("export-json")
                case .failure(let error):
                    ContentUnavailableView {
                        Label(language.text("无法导出计划", "Couldn’t export plan"), systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(error.localizedDescription(in: language))
                    }
                    .accessibilityIdentifier("export-error")
                }
            }
            .navigationTitle(language.text("导出 \(plan.weekStart)", "Export \(plan.weekStart)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button(language.text("关闭", "Close")) { dismiss() } }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button(language.text("复制", "Copy")) {
                        if let json { UIPasteboard.general.string = json }
                    }
                    .disabled(json == nil)
                    .accessibilityIdentifier("export-copy")
                    ShareLink(item: json ?? "") { Image(systemName: "square.and.arrow.up") }
                        .disabled(json == nil)
                        .accessibilityLabel(language.text("分享", "Share"))
                        .accessibilityIdentifier("export-share")
                }
            }
        }
    }
}

#Preview("周视图") {
    NavigationStack { WeekView() }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.week]))
}

#Preview("English · week") {
    NavigationStack { WeekView() }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.englishWeek]))
        .environment(\.nextBeatLanguage, .english)
}
