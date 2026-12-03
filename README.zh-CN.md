<p align="center">
  <img src="App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="88" alt="NextBeat 图标">
</p>

<h1 align="center">NextBeat</h1>

<p align="center">iPhone 周计划工具，把一周日程放在主屏幕。</p>

<p align="center"><a href="README.md">English</a> · <strong>简体中文</strong></p>

<p align="center">
  <a href="#安装"><img src="https://img.shields.io/badge/iOS-17%2B-39434D?style=flat-square" alt="iOS 17+"></a>
  <a href="App"><img src="https://img.shields.io/badge/UI-SwiftUI-C45136?style=flat-square&amp;logo=swift&amp;logoColor=white" alt="Built with SwiftUI"></a>
  <a href="#功能"><img src="https://img.shields.io/badge/Widgets-WidgetKit-586C60?style=flat-square" alt="WidgetKit widgets"></a>
  <a href="#功能"><img src="https://img.shields.io/badge/Storage-On%20device-536879?style=flat-square" alt="On-device storage"></a>
</p>

<p align="center">
  <a href="#功能">功能</a> ·
  <a href="#安装">安装</a> ·
  <a href="#使用方法">使用方法</a> ·
  <a href="docs/PLAN_FORMAT.zh-CN.md">JSON 格式</a>
</p>

NextBeat 的灵感来自日常课表：把一周的安排放在一起，让每天要做什么、什么时候做，一眼就能看清。它将课表式浏览与 AI 辅助规划结合起来——你的 AI Agent 根据目标、固定安排和日常习惯编排时间，你确认后将计划导入 NextBeat，在主屏幕查看任务与提醒。

七天课表展示整周安排，当前任务、起止时间和提示语则单独突出显示。计划有变时，可以在 App 内调整，也可以让你的 AI Agent 重新安排，生成新的 JSON 后导入。

计划和组件设置保存在本机，无需注册 NextBeat 账号或连接服务器。与 AI Agent 的对话在你选择的外部工具中完成，NextBeat 本身不调用 AI 服务，也不会向 AI 发送计划。

<p align="center">
  <img src="Screenshots/nextbeat-widget-task-dividers.png" width="280" alt="浅色模式下的 NextBeat 七天课表组件">
  &nbsp;
  <img src="Screenshots/nextbeat-widget-task-dividers-dark.png" width="280" alt="深色模式下的 NextBeat 七天课表组件">
</p>

<p align="center"><sub>iOS 27 纵向超大组件 · 浅色与深色模式</sub></p>

## 功能

### 一屏查看七天安排

纵向超大组件以周一到周日为七列，每项展示开始时间、结束时间和标题。当天与正在进行的任务会突出显示；日程空档时，重点转向下一项任务。课表下方单独展示该任务的时间、标题和提示语，便于快速阅读。

小号和中号组件侧重当前任务与下一项，普通大号提供一周摘要。事项超出可见空间时，课表以 `+N` 标出剩余数量；完整计划始终可以在 App 中查看。

### 随时间切换关注的任务

首页分别展示正在进行、等待下一项、当天无安排、当天日程已结束和本周无计划等状态。所有时刻按计划中指定的时区解释，不会因为手机时区不同而改变含义。

小组件会为任务起止和日期切换准备更新。实际刷新时间由 iOS 决定，显示可能短暂滞后。

### 记录实际完成进度

在「今日」或「周计划」轻点任务旁的圆圈标记完成，再点一次即可撤销。每日进度条和**全部 / 待完成 / 已完成**筛选方便查看剩余事项，小组件会用勾号标出已完成任务。

完成状态由你记录，不会在任务到点时自动勾选。「今日日程已结束」表示当天安排的时间已过；「今日全部完成」表示你已勾选全部任务。小组件中的当前与下一项仍按日程时间切换。

### 一次导入整周计划

**粘贴并预览**用于检查内容后确认保存；**粘贴并应用**会在完整验证后直接保存。两种方式都会检查日期是否齐全、时间是否合法、事项是否重叠，以及标题是否为空。导入失败时，已保存的计划保持不变。

**填入示例**会生成当前周的七天安排，使用所选计划的时区；没有计划时使用手机时区，编辑区旁会显示具体时区。保存前请预览，避免覆盖已有周计划。

再次导入相同一周，会整周替换该周的旧计划；其他周的计划继续保留。日期、时区、标题和起止时间完全相同的任务保留完成状态；只修改提示语也会保留。其他变动按新任务处理，初始为待完成。在 App 内编辑原任务则保留完成状态。

### 随时编辑，也能导出备份

按周、按天浏览已保存的安排，添加或删除事项，修改标题、提示语与起止时间。每周计划都可以导出为 JSON，保存副本或在之后重新导入。导出包含日程，不包含本机完成记录；在新安装的 App 中恢复后，任务会从待完成开始。

在**今日**轻点任务正文即可编辑，旁边的圆圈单独用于记录完成。删除任务前会显示确认框；导出失败时会显示原因，并禁用复制和分享。

### 自定义组件文字

在课表上方放一句自省语，在底部留一个问题或提醒。两处内容可以分别隐藏，底部栏标题也可自行修改。App 支持深色模式与较大的系统字体；组件的小格会截断长标题，以保留课表的可读性。

**界面语言：** 在 **设置 → 语言 / Language** 中切换简体中文或 English。选择会保存到本机，并同步给小组件。任务标题、提示语和自定义自省语保留原文；小组件按 iOS 调度刷新。

## 安装

NextBeat 目前通过 Xcode 从源码安装，仓库暂未提供可直接安装的发行包。

### 准备条件

| 项目 | 要求 |
| --- | --- |
| Mac | 能够运行 Xcode 27 或更新版本 |
| Xcode | Xcode 27 或更新版本，已安装 iOS SDK |
| iPhone | iOS 17 或更新版本；纵向超大组件需要 iOS 27 |
| Apple 账号 | 安装到真机时需要；可以使用免费 Personal Team，以 Xcode 的签名及能力检查结果为准 |

免费 Personal Team 安装的 App 会在 **7 天后到期**，届时需要重新签名安装。详见 [Apple 个人账号限制](https://developer.apple.com/help/account/basics/about-your-developer-account)。首次使用不需要购买付费会员。

### 1. 安装 Xcode，下载项目

1. 从 [Mac App Store 安装 Xcode](https://apps.apple.com/app/xcode/id497799835)。首次打开时接受许可，并安装提示的 iOS 组件。
2. 在仓库页面点击 **Code → Download ZIP**，下载后解压。也可以使用 Git 克隆：

   ```sh
   git clone https://github.com/Blue4u0610/NextBeat.git
   ```

3. 打开 **NextBeat.xcodeproj**。仓库已包含可打开的项目，安装 App 无需额外安装 XcodeGen 或第三方运行时依赖。

想先在电脑上试用，可以选择 **NextBeat** scheme 和一个 iPhone 模拟器，按 **⌘R** 运行。如果没有可选模拟器，在 Xcode Settings 中下载 iOS Simulator runtime。模拟器运行不需要登录 Apple 账号。

### 2. 配置真机签名

1. 在 **Xcode → Settings → Accounts** 登录自己的 Apple 账号。
2. 在左侧选择 NextBeat 项目，分别打开 **NextBeat** 和 **NextBeatWidget** 两个 target 的 **Signing & Capabilities**。两者都勾选 **Automatically manage signing**，并选择自己的同一个 **Team**。
3. 为两个 target 设置唯一的 Bundle Identifier。以下是命名示例，请把 `yourname` 换成自己的唯一标识：

   | Target | Bundle Identifier 示例 |
   | --- | --- |
   | NextBeat | `com.yourname.nextbeat` |
   | NextBeatWidget | `com.yourname.nextbeat.widget` |

4. 选择项目，进入 **Build Settings → All**，搜索 **APP_GROUP_IDENTIFIER**，把值改为自己拥有的共享组，例如 `group.com.yourname.nextbeat`。
5. 在两个 target 的 **Signing & Capabilities → App Groups** 中注册或选中这**同一个共享组**。如果没有 App Groups，点击 **+ Capability → App Groups** 添加。确认签名错误已解决，再继续安装。

仓库保存的签名配置来自原开发环境，新用户需要设置自己的 Team 和标识。App Group 用于让 App 与小组件读取同一份计划；配置不正确时，App 会明确报告共享存储错误。

### 3. 安装到 iPhone

1. 用数据线连接 Mac 与 iPhone，解锁手机；出现提示时选择**信任此电脑**。
2. 在 Xcode 顶部选择该 iPhone 作为运行设备。在手机上打开 **设置 → 隐私与安全性 → 开发者模式**，按提示重启并确认。如果没有该选项，先在 Xcode 中完成设备配对。
3. 在 Xcode 按 **⌘R**。如果 Mac 钥匙串提示使用开发签名私钥，在本机完成授权。App 和小组件会一起安装。
4. 如果手机提示开发者未受信任，保持联网，进入 **设置 → 通用 → VPN 与设备管理**，选择对应的开发者条目并完成信任或验证。
5. 先打开一次 NextBeat，再添加桌面小组件。

### 4. 添加主屏幕小组件

长按主屏幕空白处，选择 **编辑 → 添加小组件**，搜索 **NextBeat**，选好尺寸后添加。iOS 27 可选择纵向超大号，显示七列课表。轻点小组件即可打开 NextBeat。

### 更新或续签

变更安装前，先导出需要保留的各周计划。更新时保持原有的 **Team、Bundle Identifier 和 App Group**，在 Xcode 中选择同一台手机重新运行即可，不要先删除手机上的 App。更换标识会产生不同的安装或存储位置，旧计划不会自动迁移。

如果使用 XcodeGen 重新生成项目，请先把签名修改同步到 `project.yml`；重新生成会覆盖仅在 Xcode 中修改的项目设置。

## 使用方法

### 1. 把示例格式交给你的 AI Agent

打开 App 的**导入**页，点击**填入示例**。在下方“计划内容”文本框中长按，选择**全选 → 复制**，再粘贴给你的 AI Agent。此时无需保存示例。

示例用来说明数据格式，日期为 **2026 年 10 月 5–11 日**。请告诉 AI 目标周的周一日期和计划时区，例如 `America/New_York`，让它同步更新七天日期。也可以直接提供仓库中的[示例 JSON](Examples/week-2026-10-05.json)和[格式说明](docs/PLAN_FORMAT.zh-CN.md)。

### 2. 聊聊这一周怎么过

先说明固定安排，再补充希望养成的习惯与本周目标。尽量给出频率、时长和偏好的时段；通勤、吃饭、休息和活动间的缓冲也应留出时间。信息不确定时，让 AI 先提问。

例如，你可以这样开始：

> 请按我提供的 NextBeat 示例格式帮我规划一周。先和我确认日期、时区以及缺失的信息，暂时不要生成 JSON。我工作日 9:00–17:00 上班，单程通勤 30 分钟；希望每周健身三次，每次一小时，每天阅读半小时，周末留半天自由活动。请优先保留固定安排，帮我分配其他事项，并留出休息和缓冲时间。

### 3. 先看一份易读的课表

让 AI 先按周一到周日列出**开始时间、结束时间、任务和一句提示语**，用表格或分日列表展示。检查任务是否冲突、时长是否合适、休息是否充足，再通过对话调整。提示语最好写成具体动作，例如“先热身 10 分钟”或“读完后记下一个观点”。

### 4. 确认后，再生成 JSON

安排确认后，让 AI 按示例字段输出**完整七天的纯 JSON**，不要附带说明或 Markdown 代码围栏。可以补充以下要求：

> 请把确认后的课表转换成 NextBeat JSON。week_start 必须是目标周的周一；timezone 使用确认的 IANA 时区；days 必须包含连续七天，没有安排的日期也保留，items 为空数组。每天的事项按时间排序，不得重叠，标题不能为空。start 使用 00:00–23:59，end 可用 24:00 表示当天结束；其他跨午夜事项请在午夜拆为两项。保留每项的 title 和简短 tip，只输出 JSON。

### 5. 导入并查看小组件

复制 AI 返回的 JSON，回到 App 的**导入**页：

- **粘贴并预览**：先检查七天内容，再点击**确认保存这一周**。首次导入建议使用这个方式。
- **粘贴并应用**：完整验证通过后立即保存，适合已经确认过的计划。

如果验证报错，可以把错误和原 JSON 一起交给 AI，要求修正并重新输出完整的一周。验证失败不会改动已保存的计划。

保存后打开**周计划**核对日期，再回主屏幕查看组件。组件展示计划时区下的当前周；未来周的计划会先保存在 App 中。保存会请求组件刷新，实际更新时间由 iOS 决定，可能稍有延迟。

### 6. 安排有变，把变动告诉 AI

说明新增的事项、取消的安排或需要调整的时间，让 AI 在保留固定事项的前提下重新安排，并先说明改动。若你曾在 App 内编辑过计划，先从**周计划 → 导出 JSON**复制最新版本给 AI，确保它基于当前计划修改。

> 请基于这份最新计划调整：周四晚上临时有事，原来的健身需要改期。请保留我标明已完成的事项和其他固定安排，为健身选择合适时段，检查是否冲突，并先列出改动让我确认。确认后保留原 week_start，输出包含全部七天和未修改事项的完整 JSON。

**相同 week_start 的导入会整周替换旧计划。** 更新时请导入完整的一周，不能只提交发生变化的任务。应用前可以先导出一份备份。

### 日常编辑与设置

- **记录进度：** 在**今日**或**周计划**轻点任务旁的圆圈，通过**全部 / 待完成 / 已完成**筛选当天事项。标记、撤销和编辑都会保存到本机并请求小组件刷新。
- **调整事项：** 在**周计划**中选择周和日期，轻点事项编辑；通过**添加事项**新建任务，通过垃圾桶按钮删除。
- **组件文字：** 在**设置**中修改顶部自省语、底部标题及内容，再点击**保存并更新小组件**。
- **备份计划：** 在**周计划 → 导出 JSON**中复制或分享文件，保存到“文件”等位置。各周分别导出；周计划导出不包含组件文字设置及本机完成记录。

<details>
<summary>查看导入页面</summary>
<br>
<img src="Screenshots/nextbeat-import-actions.png" width="320" alt="导入页面：粘贴并预览与粘贴并应用">
</details>

## 常见问题

**已经导入，为什么组件仍显示本周无计划？**

组件按计划时区显示当前日期所在的一周。导入其他周后，仍可在“周计划”中查看，但不会作为本周计划展示。

**修改后，小组件为什么没有立即更新？**

保存会请求组件刷新，实际执行时间由 iOS 决定。如果组件持续为空，或 App 出现共享存储错误，请检查两个 target 的 Team、App Group 是否一致，以及签名是否成功。

**有通知提醒或系统日历同步吗？**

提示语显示在 App 和小组件中。当前版本不发送通知提醒，不接入 Apple 日历，也不提供云端同步。

**为什么安装一周后打不开？**

免费 Personal Team 签名有效期为七天。重新连接手机，在 Xcode 中运行同一项目即可续签安装。保持原有标识，并在 App 可用时导出备份。

## 反馈

欢迎通过 [Issues](https://github.com/Blue4u0610/NextBeat/issues) 提交问题或建议。显示问题请附上 iOS 版本、组件尺寸和截图；导入问题请提供报错信息及去除私人内容后的最小示例。

## 创作者

由 **Blue** 创作与维护。

联系：[bluelan0610@outlook.com](mailto:bluelan0610@outlook.com)
