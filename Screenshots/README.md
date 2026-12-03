这里保存 iPhone 17 系列（iOS 27）模拟器的真实截图。

- `nextbeat-import-actions.png`：iPhone 17 导入页，提供“粘贴并预览”和“粘贴并应用”；JSON 编辑区固定高度、可内部滚动。
- `nextbeat-widget-refined-light.png`：最新版浅色超大组件，每天约 10 项，任务开始和结束时间上下排列。
- `nextbeat-widget-refined-dark.png`：同一版深色组件。
- `nextbeat-widget-refined-large-text.png`：系统辅助功能大字体下的深色组件。此时优先保持时间可读，网格显示部分事项和剩余数量。
- `nextbeat-footer-title-setting.png`：App 设置页中可编辑的底部栏标题、文字及清空按钮。
- `nextbeat-home-current.png`：App 首页当前事项、提醒与下一项。
- `nextbeat-timetable-*.png`：早期课表排版迭代截图，保留作设计对照。

2026-10-29 中英文切换版本（iPhone 17 Pro Max，iOS 27）：

- `nextbeat-english-settings.png`：语言开关和英文设置；已有自定义文字保留原文。
- `nextbeat-english-import.png`：英文导入页与两种粘贴操作。
- `nextbeat-english-home.png`：英文首页；任务标题和提示语不会自动翻译。
- `nextbeat-english-editor-validation.png`：英文编辑页，校验错误包含日期和任务序号。

2026-12-03 Sprint 3–4（iPhone 17，iOS 27，英文测试日程）：

- `nextbeat-completion-progress.png`：周视图中的完成按钮、每日进度及三种筛选。
- `nextbeat-completed-filter.png`：只显示已完成事项。
- `nextbeat-all-completed.png`：手动完成当天全部任务后的首页。
- `nextbeat-empty-todo.png`：没有待完成事项时的提示。
- `nextbeat-widget-completed.png`：真实主屏幕课表，周四的 Project work 带完成勾号。
- `nextbeat-widget-reopened.png`：在 App 中撤销完成后，WidgetKit 更新并移除勾号。

- `nextbeat-accessibility-dark.png`：深色模式和辅助功能大字体，长标题、横排时间及完成标记。
- `nextbeat-accessibility-filter.png`：大字体下使用菜单筛选已完成事项。
- `nextbeat-accessibility-header.png`：大字体下纵向排列的周视图操作。

本次截图来自 XCUITest 附件；测试使用独立模拟器。详细结果与复现步骤见 [Sprint 3–4 验证记录](../docs/SPRINT_3_4_VALIDATION.md)。

2026-12-03 代码审查后续改进（英文模拟器截图）：

- `nextbeat-current-week-example.png`：按当前周生成示例，并显示所用时区。
- `nextbeat-delete-confirmation.png`：删除前显示任务、日期与时间，支持取消。
- `nextbeat-export-error.png`：通过测试故障注入验证导出错误，复制和分享已禁用；没有损坏已保存的计划。
- `nextbeat-today-editor.png`：从 Today 中的任务直接进入编辑页。

实现说明、测试结果及可用于 Report 2 的英文说明见 [Review follow-up](../docs/REVIEW_IMPROVEMENTS.md)。真机安装与启动截图仅保存在本地测试目录，未上传个人设备画面。
