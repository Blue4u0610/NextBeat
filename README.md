<p align="center">
  <img src="App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="88" alt="NextBeat icon">
</p>

<h1 align="center">NextBeat</h1>

<p align="center">A weekly planner for iPhone, with your schedule on the Home Screen.</p>

<p align="center"><strong>English</strong> · <a href="README.zh-CN.md">简体中文</a></p>

<p align="center">
  <a href="#installation"><img src="https://img.shields.io/badge/iOS-17%2B-39434D?style=flat-square" alt="iOS 17+"></a>
  <a href="App"><img src="https://img.shields.io/badge/UI-SwiftUI-C45136?style=flat-square&amp;logo=swift&amp;logoColor=white" alt="Built with SwiftUI"></a>
  <a href="#features"><img src="https://img.shields.io/badge/Widgets-WidgetKit-586C60?style=flat-square" alt="WidgetKit widgets"></a>
  <a href="#features"><img src="https://img.shields.io/badge/Storage-On%20device-536879?style=flat-square" alt="On-device storage"></a>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#using-nextbeat">User guide</a> ·
  <a href="docs/PLAN_FORMAT.md">JSON format</a>
</p>

NextBeat is inspired by the familiar school timetable: a week laid out in one place, with a clear view of what to do and when. It pairs that format with AI-assisted planning. Your AI agent arranges time around your goals, commitments, and routines; you review the plan and import it into NextBeat to follow it from your Home Screen.

The seven-day timetable shows the week at a glance, while a separate panel highlights the task to focus on, its start and end times, and a short reminder. When plans change, edit them in the app or ask your AI agent to rework the schedule and import the updated JSON.

Plans and widget settings stay on your device. No NextBeat account or server is required. Conversations with your AI agent take place in the external tool you choose; NextBeat does not call AI services or send your plans to them.

<p align="center">
  <img src="Screenshots/nextbeat-widget-task-dividers.png" width="280" alt="NextBeat weekly timetable widget in light mode">
  &nbsp;
  <img src="Screenshots/nextbeat-widget-task-dividers-dark.png" width="280" alt="NextBeat weekly timetable widget in dark mode">
</p>

<p align="center"><sub>Portrait extra-large widget on iOS 27 · Light and dark appearance</sub></p>

## Features

### A timetable for the whole week

The portrait extra-large widget places Monday through Sunday in seven columns. Each task shows its start time, end time, and title. The current day and active task are highlighted; during a gap, the next task takes priority. A separate panel below the timetable gives that task more room, including its note.

Small and medium widgets focus on the current and next tasks. The standard large widget provides a weekly summary. If the timetable cannot fit every item, a `+N` indicator shows how many remain; the full schedule is available in the app.

### The right task at the right time

The Today screen distinguishes an active task, a gap before the next task, an empty day, the end of the day's schedule, and a week with no plan. Times follow the plan's specified time zone, even when the phone is set to another zone.

Widgets prepare updates for task boundaries and day changes. iOS controls when those updates appear, so a widget may briefly lag behind the schedule.

### Track what you finish

Tap the circle beside a task in Today or Week to mark it complete; tap again to reopen it. A daily progress bar and **All / To do / Completed** filters make it easy to review what remains. Completed tasks carry a checkmark in the widget.

Completion is recorded by you. Reaching a task’s end time does not complete it. **Schedule ended** means the scheduled day has finished; **All done for today** means every task has been checked off. The widget’s current and next tasks still follow scheduled times.

### Import a week in one step

Choose **Paste & Preview** to review the week before saving, or **Paste & Apply** to save it immediately after validation. Both check the full plan for missing days, invalid times, overlapping tasks, and empty titles. An invalid import leaves the saved plan unchanged.

**Use example** fills in a seven-day plan for the current week. It uses the selected plan’s time zone, or the phone’s time zone if no plan exists; the zone is shown beside the editor. Review the example before saving it over an existing week.

Importing the same week replaces that entire week. Plans for other weeks remain available. An unchanged task keeps its completion status when its date, time zone, title, and start/end times match. Changing only a reminder keeps the status; other changes create a new, incomplete task. Editing a task inside the app keeps its status.

### Edit, export, and keep a backup

Browse any saved week by day. Add or remove tasks, change their titles and notes, and adjust start and end times. Export a week as JSON to save a copy or import it again later. Exports contain the schedule, not local completion history; restoring on a new installation starts tasks as incomplete.

Tap a task in **Today** to edit it directly. The circle remains a separate completion control. Deleting a task requires confirmation, and a failed export shows its error with Copy and Share disabled.

### Make the widget your own

Add a short reflection above the timetable and a question or reminder below it. The two sections can be hidden independently, and the bottom section's heading is editable. The app supports dark mode and larger system text; compact widget cells truncate long titles to preserve the layout.

**Interface language:** switch between Simplified Chinese and English in **Settings → 语言 / Language**. The choice is saved locally and shared with widgets. Task titles, reminders, and custom reflection text stay as written. iOS schedules widget refreshes.

## Installation

NextBeat is currently installed from source with Xcode. There is no packaged download in this repository.

### What you need

| Requirement | Details |
| --- | --- |
| Mac | A Mac capable of running Xcode 27 or later |
| Xcode | Xcode 27 or later, with the iOS SDK installed |
| iPhone | iOS 17 or later; the portrait extra-large widget requires iOS 27 |
| Apple Account | Required for installation on an iPhone; a free Personal Team can be used, subject to Xcode's signing and capability checks |

A free Personal Team installation expires after **7 days** and must be signed and installed again. See [Apple's account limits](https://developer.apple.com/help/account/basics/about-your-developer-account). You do not need a paid membership to start.

### 1. Get Xcode and the project

1. Install [Xcode from the Mac App Store](https://apps.apple.com/app/xcode/id497799835). Open it once, accept the license, and install the requested iOS components.
2. On this repository page, choose **Code → Download ZIP**, then unzip the download. Alternatively, clone the repository:

   ```sh
   git clone https://github.com/Blue4u0610/NextBeat.git
   ```

3. Open **NextBeat.xcodeproj**. The generated project is included; XcodeGen and third-party runtime packages are not required to install the app.

To try the app without a phone, select the **NextBeat** scheme and an iPhone simulator, then press **⌘R**. Install an iOS simulator runtime from Xcode Settings if none is available. Simulator use does not require an Apple Account.

### 2. Configure signing for your iPhone

1. In **Xcode → Settings → Accounts**, sign in to your Apple Account.
2. Select the NextBeat project in the navigator. For both the **NextBeat** and **NextBeatWidget** targets, open **Signing & Capabilities**, enable **Automatically manage signing**, and select your own **Team**.
3. Set unique Bundle Identifiers for the two targets. Replace `yourname` in these examples with your own unique identifier:

   | Target | Example Bundle Identifier |
   | --- | --- |
   | NextBeat | `com.yourname.nextbeat` |
   | NextBeatWidget | `com.yourname.nextbeat.widget` |

4. Select the project, open **Build Settings → All**, search for **APP_GROUP_IDENTIFIER**, and change its value to a group you own, such as `group.com.yourname.nextbeat`.
5. In **Signing & Capabilities → App Groups**, register or select that **same group for both targets**. If the capability is missing, add it through **+ Capability → App Groups**. Resolve any signing errors before continuing.

The repository's saved signing settings belong to the original development setup. New users must choose their own team and identifiers. The App Group lets the app and widget read the same plan; a configuration error is reported in the app rather than silently using separate storage.

### 3. Install on your iPhone

1. Connect the iPhone to your Mac, unlock it, and choose **Trust This Computer** if prompted.
2. Select the iPhone as the run destination in Xcode. On the phone, enable **Settings → Privacy & Security → Developer Mode**, then restart and confirm when asked. If the option is missing, complete device pairing in Xcode first.
3. Press **⌘R** in Xcode. Allow access to the development signing key if macOS displays a Keychain prompt. Xcode installs the app and its widget together.
4. If iOS reports an untrusted developer, open **Settings → General → VPN & Device Management**, select the developer entry, and trust or verify it while connected to the internet.
5. Open NextBeat once before adding the widget.

### 4. Add the Home Screen widget

Touch and hold an empty area of the Home Screen, choose **Edit → Add Widget**, and search for **NextBeat**. Select a size and tap **Add Widget**. On iOS 27, choose the portrait extra-large size for the seven-column timetable. Tapping the widget opens NextBeat.

### Updating or renewing an installation

Export your saved weeks before changing installations. Keep the same **Team, Bundle Identifiers, and App Group** when building an update, then run it on the same phone from Xcode. Do not delete the installed app first. Changing identifiers creates a different installation or storage location and does not migrate plans automatically.

If you regenerate the project with XcodeGen, first record your signing changes in `project.yml`; regeneration overwrites changes made only in Xcode.

## Using NextBeat

### 1. Give your AI agent the sample format

Open **导入** (Import) and tap **填入示例** (Fill Example). Touch and hold inside the plan text editor, choose **Select All → Copy**, and paste the contents into your AI agent. You do not need to save the sample.

The sample demonstrates the format and is dated **October 5–11, 2026**. Tell your agent the Monday date of your intended week and the plan's time zone, such as `America/New_York`, so it can update all seven dates. You can also share the repository's [example JSON](Examples/week-2026-10-05.json) and [format guide](docs/PLAN_FORMAT.md).

### 2. Talk through your week

Start with fixed commitments, then add habits and goals. Include frequency, duration, and preferred times where possible. Leave room for commuting, meals, rest, and transitions between activities. Ask your agent to clarify anything it needs before scheduling.

For example:

> Help me plan a week using the NextBeat example I provided. First confirm the dates, time zone, and any missing details; do not generate JSON yet. I work weekdays from 9 am to 5 pm with a 30-minute commute each way. I would like three one-hour workouts, half an hour of reading every day, and half a day free on the weekend. Keep my fixed commitments, fit the other activities around them, and allow time for rest and transitions.

### 3. Review a readable timetable first

Ask for a Monday-to-Sunday draft showing **start time, end time, task, and a short note**, as a table or a list for each day. Check for conflicts, realistic durations, and enough rest, then refine it through conversation. Keep notes practical: “Warm up for 10 minutes” or “Write down one idea after reading.”

### 4. Turn the approved plan into JSON

Once the schedule looks right, ask for **plain JSON covering all seven days**, using the sample's fields, without commentary or Markdown code fences. You can add these requirements:

> Convert the approved timetable into NextBeat JSON. week_start must be the intended Monday; timezone must use the agreed IANA time zone. Include seven consecutive days, with an empty items array for days without tasks. Sort each day's tasks by time, avoid overlaps, and give every task a nonempty title. Use 00:00–23:59 for start; end may be 24:00 to mark the end of that date. Split any other overnight activity at midnight. Include title and a short tip for each task. Output only JSON.

### 5. Import the plan and check your widget

Copy the JSON and return to **导入** (Import):

- **粘贴并预览** (Paste & Preview): review the seven days, then tap **确认保存这一周** (Confirm Save). Recommended for your first import.
- **粘贴并应用** (Paste & Apply): save immediately after the complete plan passes validation. Use this for a plan you have already reviewed.

If validation fails, give your agent the error message and original JSON, and ask for a corrected, complete week. Failed validation leaves the saved plan unchanged.

After saving, check the dates in **周计划** (Weekly Plan), then return to the Home Screen. The widget shows the current week in the plan's time zone; future weeks remain saved in the app. Saving requests a widget refresh, but iOS controls when it appears, so there may be a short delay.

### 6. Tell your agent when plans change

Explain what was added, cancelled, or moved. Ask your agent to preserve fixed commitments, rearrange the remaining tasks, and describe its changes before producing JSON. If you have edited the plan in the app, first copy the latest version from **周计划 → 导出 JSON** (Weekly Plan → Export JSON) so the agent works from the current schedule.

> Update this latest plan: something has come up on Thursday evening, so that workout needs to move. Keep the tasks I identify as completed and other fixed commitments, find a suitable workout slot, check for conflicts, and list the changes for my review. Once I confirm, keep the original week_start and return the complete seven-day JSON, including every unchanged task.

**Importing the same week_start replaces the entire saved week.** Always import the full week, rather than only the changed tasks. Export a backup before applying an update if you want to keep the previous version.

### Everyday editing and settings

- **Track progress:** tap the circle beside a task in **Today** or **Week**. Use **All / To do / Completed** to filter the selected day. Marking complete, reopening, and editing all save locally and request a widget refresh.
- **Edit tasks:** in **周计划** (Weekly Plan), select a week and day, then tap a task. Use **添加事项** to add one or the trash button to delete it.
- **Widget text:** in **设置** (Settings), edit the top reflection or bottom heading and text, then tap **保存并更新小组件** (Save & Update Widget).
- **Backups:** in **周计划 → 导出 JSON** (Weekly Plan → Export JSON), copy or share a file to Files. Export each week separately; widget text settings and completion history are not included in week exports.

<details>
<summary>View the import screen</summary>
<br>
<img src="Screenshots/nextbeat-import-actions.png" width="320" alt="Import screen with Paste & Preview and Paste & Apply">
</details>

## Common questions

**Why does the widget say there is no plan?**

It displays the week containing the current date in the plan's time zone. A saved plan for a different week remains accessible in Weekly Plan but is not shown as the current week.

**Why hasn't the widget changed after an edit?**

Saving requests a widget refresh, but iOS decides when to perform it. If the widget stays empty or the app reports a shared-storage error, check that both targets use the same Team and App Group and that signing succeeded.

**Does NextBeat send reminders or sync with Calendar?**

Task notes appear in the app and widget. The current version does not send notification alerts, integrate with Apple Calendar, or provide cloud sync.

**Why did the app stop opening after a week?**

Free Personal Team signing lasts seven days. Reconnect the phone and run the same project from Xcode to renew the installation. Keep the existing identifiers and export backups when the app is accessible.

## Feedback

Report bugs and suggest improvements in [Issues](https://github.com/Blue4u0610/NextBeat/issues). For a display problem, include the iOS version, widget size, and a screenshot. For an import problem, include the error message and a small example with personal content removed.

## Creator

Created and maintained by **Blue**.

Contact: [bluelan0610@outlook.com](mailto:bluelan0610@outlook.com)
