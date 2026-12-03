import SwiftUI
import UIKit

struct ImportView: View {
    @Environment(\.nextBeatLanguage) private var language
    @EnvironmentObject private var model: NextBeatModel
    @State private var json = ""
    @State private var candidate: WeekPlan?
    @State private var issue: Error?
    @State private var saved = false
    @FocusState private var isEditingJSON: Bool

    private enum ImportAction { case preview, apply }
    private var exampleTimezone: TimeZone {
        model.selectedPlan.flatMap { TimeZone(identifier: $0.timezone) } ?? .current
    }

    var body: some View {
        ScrollViewReader { proxy in
            importForm
                .onChange(of: candidate) { _, plan in
                    if plan != nil {
                        withAnimation { proxy.scrollTo("import-preview", anchor: .top) }
                    }
                }
                .onChange(of: saved) { _, didSave in
                    if didSave {
                        withAnimation { proxy.scrollTo("import-top", anchor: .top) }
                    }
                }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(language.text("导入计划", "Import plan"))
        #if DEBUG
        .onAppear {
            if let fixture = ProcessInfo.processInfo.environment["NEXTBEAT_UI_TEST_JSON"] {
                setJSON(fixture)
            }
            if let clipboard = ProcessInfo.processInfo.environment["NEXTBEAT_UI_TEST_CLIPBOARD"] {
                UIPasteboard.general.string = clipboard
            }
        }
        #endif
    }

    private var importForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(language.text("粘贴一周计划", "Bring your week together"))
                        .font(.title2.bold())
                    Text(language.text("复制完整的七天 JSON，先预览确认，或直接应用。", "Copy a full seven-day JSON plan. Preview it first, or apply it right away."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .id("import-top")
                VStack(alignment: .leading, spacing: 10) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 10) { pasteButtons }
                        VStack(spacing: 10) { pasteButtons }
                    }
                    .controlSize(.large)
                    .tint(NextBeatPalette.accent)
                    Text(language.text("两种方式都会完整验证并替换同一周。日期、时区、标题和起止时间一致的任务保留完成状态；其他任务重新开始。", "Both options validate and replace the week. Completion is kept when the date, time zone, title and times match; other tasks start as to do."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let issue {
                    Label(issue.localizedDescription(in: language), systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("import-error")
                }
                if saved {
                    Label(language.text("已保存；已请求桌面小组件刷新。", "Saved. Widget refresh requested."), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(NextBeatPalette.accent)
                        .accessibilityIdentifier("import-success")
                }

                HStack {
                    Text(language.text("计划内容", "Plan JSON"))
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Button(language.text("填入示例", "Use example")) {
                        do {
                            let example = try PreviewFixtures.exampleWeek(timezone: exampleTimezone, language: language)
                            setJSON(try PlanValidator.export(example))
                        } catch {
                            resetFeedback()
                            issue = error
                        }
                    }
                    .font(.subheadline)
                }
                Text(language.text("示例使用当前周 · \(exampleTimezone.identifier)", "Example: this week · \(exampleTimezone.identifier)"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: Binding(get: { json }, set: { setJSON($0) }))
                    .font(.footnote.monospaced())
                    .focused($isEditingJSON)
                    .frame(height: 250)
                    .padding(7)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 15))
                    .accessibilityLabel(language.text("周计划 JSON", "Weekly plan JSON"))

                Button {
                    processJSON(.preview)
                } label: {
                    Label(language.text("验证并预览", "Validate & preview"), systemImage: "checkmark.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(NextBeatPalette.accent)
                .disabled(json.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let candidate { preview(candidate).id("import-preview") }
            }
            .padding(20)
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var pasteButtons: some View {
        Button {
            paste(.preview)
        } label: {
            Label(language.text("粘贴并预览", "Paste & preview"), systemImage: "doc.text.magnifyingglass")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: true, vertical: false)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .accessibilityHint(language.text("读取剪贴板并验证，预览后由你确认保存", "Validate the clipboard contents and preview before saving"))

        Button {
            paste(.apply)
        } label: {
            Label(language.text("粘贴并应用", "Paste & apply"), systemImage: "checkmark.circle")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: true, vertical: false)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityHint(language.text("读取剪贴板，通过完整验证后立即保存并替换同一周的旧计划", "Validate and save the clipboard contents, replacing the same week"))
    }

    private func resetFeedback() {
        candidate = nil
        issue = nil
        saved = false
    }

    private func setJSON(_ text: String) {
        resetFeedback()
        json = text
    }

    private func paste(_ action: ImportAction) {
        isEditingJSON = false
        resetFeedback()
        guard let pasted = UIPasteboard.general.string,
              !pasted.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            issue = PlanIssue(message: "剪贴板中没有可读取的文本，未修改任何计划。请先复制完整的七天 JSON，或在输入框中长按粘贴。", english: "No readable text in the clipboard. Your plans are unchanged. Copy a full seven-day JSON plan, or touch and hold in the editor to paste.")
            return
        }
        setJSON(pasted)
        processJSON(action)
    }

    private func processJSON(_ action: ImportAction) {
        isEditingJSON = false
        resetFeedback()
        do {
            let plan = try PlanValidator.decode(json)
            switch action {
            case .preview:
                candidate = plan
            case .apply:
                try model.save(plan)
                saved = true
            }
        } catch {
            issue = error
        }
    }

    private func preview(_ plan: WeekPlan) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(language.text("预览 · \(plan.weekStart)", "Preview · \(plan.weekStart)"))
                .font(.headline)
            Text(language.text("时区：\(plan.timezone)", "Time zone: \(plan.timezone)"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if model.plans.contains(where: { $0.weekStart == plan.weekStart }) {
                Text(language.text("保存后会整周替换此周的旧计划。", "Saving replaces the entire saved plan for this week."))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.orange)
            }
            ForEach(plan.days, id: \.date) { day in
                VStack(alignment: .leading, spacing: 5) {
                    Text(language.text("\(day.date) · \(day.items.count) 项", "\(day.date) · Tasks: \(day.items.count)"))
                        .font(.subheadline.weight(.semibold))
                    ForEach(day.items.indices, id: \.self) { index in
                        let item = day.items[index]
                        Text("\(item.start)–\(item.end)  \(item.title)")
                            .font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 5)
                Divider()
            }
            Button {
                do {
                    try model.save(plan)
                    candidate = nil
                    issue = nil
                    saved = true
                } catch {
                    issue = error
                }
            } label: {
                Text(language.text("确认保存这一周", "Save this week"))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(NextBeatPalette.accent)
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}

#Preview("导入") {
    NavigationStack { ImportView() }
        .environmentObject(NextBeatModel(previewPlans: []))
}

#Preview("导入 · 深色大字") {
    NavigationStack { ImportView() }
        .environmentObject(NextBeatModel(previewPlans: []))
        .preferredColorScheme(.dark)
        .environment(\.dynamicTypeSize, .accessibility1)
}

#Preview("English · import · large text") {
    NavigationStack { ImportView() }
        .environmentObject(NextBeatModel(previewPlans: []))
        .environment(\.nextBeatLanguage, .english)
        .environment(\.dynamicTypeSize, .accessibility1)
}
