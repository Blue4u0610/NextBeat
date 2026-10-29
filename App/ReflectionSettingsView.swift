import SwiftUI

struct ReflectionSettingsView: View {
    @Environment(\.nextBeatLanguage) private var language
    @EnvironmentObject private var model: NextBeatModel
    @State private var draft = ReflectionSettings.defaultValue
    @State private var error: Error?
    @State private var hasSaved = false
    @State private var hasInitialized = false

    var body: some View {
        Form {
            Section {
                Picker(language.text("界面语言", "App language"), selection: Binding(
                    get: { model.language },
                    set: { selected in
                        do { try model.setLanguage(selected) }
                        catch { self.error = error }
                    }
                )) {
                    ForEach(AppLanguage.allCases) { option in
                        Text(option.nativeName).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("language-picker")
            } header: {
                Text("语言 / Language")
            } footer: {
                Text(language.text("立即应用于 App 和小组件。任务和自定义文字保持原样。",
                                   "Applies to the app and widgets. Your tasks and custom text stay as written."))
            }

            Section {
                Toggle(language.text("显示顶部自省语", "Show opening thought"), isOn: $draft.isEnabled)
                    .tint(NextBeatPalette.accent)
                TextField(language.text("写一句此刻想对自己说的话", "A thought to start with"), text: $draft.text, axis: .vertical)
                    .lineLimit(2...4)
                    .textInputAutocapitalization(.never)
                    .accessibilityLabel(language.text("顶部自省语内容", "Opening thought"))
                Text(language.text("显示在纵向超大组件顶部。关闭后会保留文字。", "Appears at the top of the extra-large portrait widget. Turning it off keeps your text."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text(language.text("组件顶部", "Widget · opening"))
            }

            Section {
                Toggle(language.text("显示底部自省语", "Show closing thought"), isOn: $draft.footerEnabled)
                    .tint(NextBeatPalette.accent)
                HStack {
                    Text(language.text("栏标题", "Heading"))
                    TextField(language.text("输入标题", "Enter a heading"), text: $draft.footerTitle)
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.never)
                        .submitLabel(.done)
                        .accessibilityLabel(language.text("底部栏标题", "Closing heading"))
                    if !draft.footerTitle.isEmpty {
                        Button {
                            draft.footerTitle = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(language.text("清空底部栏标题", "Clear closing heading"))
                    }
                }
                TextField(language.text("写一句留给自己的问题", "A question to come back to"), text: $draft.footerText, axis: .vertical)
                    .lineLimit(2...4)
                    .textInputAutocapitalization(.never)
                    .accessibilityLabel(language.text("底部自省语内容", "Closing thought"))
                Text(language.text("标题最多 8 字；这一栏显示在任务提醒下方，可单独关闭。", "Up to 8 characters in the heading. This section sits below the task reminder and can be turned off separately."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text(language.text("组件底部", "Widget · closing"))
            }

            Section {
                Button {
                    save()
                } label: {
                    Text(language.text("保存并更新小组件", "Save & refresh widget"))
                        .frame(maxWidth: .infinity)
                        .fontWeight(.semibold)
                }
                .disabled(draft == model.reflectionSettings)

                if hasSaved && draft == model.reflectionSettings {
                    Label(language.text("已保存。小组件会按系统调度刷新。", "Saved. iOS controls when the widget refreshes."), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(NextBeatPalette.accent)
                        .font(.footnote)
                }
                if let error {
                    Text(error.localizedDescription(in: language))
                        .foregroundStyle(.red)
                        .font(.footnote)
                }
            }
        }
        .navigationTitle(language.text("设置", "Settings"))
        .onAppear {
            if !hasInitialized {
                draft = model.reflectionSettings
                hasInitialized = true
            }
        }
        .onChange(of: draft) { _, _ in
            error = nil
        }
    }

    private func save() {
        do {
            try model.saveReflectionSettings(draft)
            draft = model.reflectionSettings
            hasSaved = true
        } catch {
            self.error = error
        }
    }
}

#Preview("组件文字设置") {
    NavigationStack { ReflectionSettingsView() }
        .environmentObject(NextBeatModel(previewPlans: [PreviewFixtures.week]))
}

#Preview("English · settings") {
    NavigationStack { ReflectionSettingsView() }
        .environmentObject(NextBeatModel(previewPlans: [], previewLanguage: .english))
        .environment(\.nextBeatLanguage, .english)
}
