<p align="center">
  <img src="App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="88" alt="NextBeat icon">
</p>

<h1 align="center">NextBeat</h1>

<p align="center">A weekly planner for iPhone, with your schedule on the Home Screen.</p>

<p align="center"><strong>English</strong> · <a href="README.zh-CN.md">简体中文</a></p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#using-nextbeat">User guide</a> ·
  <a href="docs/PLAN_FORMAT.md">JSON format</a>
</p>

NextBeat turns a seven-day plan into a timetable you can check throughout the day. Import a week of tasks, adjust them in the app, and see the current task, its time range, a short note, and what comes next from a Home Screen widget.

Plans and widget settings stay on your device. No account or server is required. You can prepare a plan yourself or use an external assistant such as Muse to produce the JSON; NextBeat does not call AI services.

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

### Import a week in one step

Choose **Paste & Preview** to review the week before saving, or **Paste & Apply** to save it immediately after validation. Both check the full plan for missing days, invalid times, overlapping tasks, and empty titles. An invalid import leaves the saved plan unchanged.

Importing the same week replaces that entire week. Plans for other weeks remain available.

### Edit, export, and keep a backup

Browse any saved week by day. Add or remove tasks, change their titles and notes, and adjust start and end times. Export a week as JSON to save a copy or import it again later.

### Make the widget your own

Add a short reflection above the timetable and a question or reminder below it. The two sections can be hidden independently, and the bottom section's heading is editable. The app supports dark mode and larger system text; compact widget cells truncate long titles to preserve the layout.

**Interface language:** the app currently uses Simplified Chinese. This English README documents the same app; an English app interface is not yet included.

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

1. **Prepare a week.** Start with the [example JSON](Examples/week-2026-10-05.json) or the [format guide](docs/PLAN_FORMAT.md). Use the intended Monday date and plan time zone. The bundled example is dated October 5–11, 2026; change all seven dates to use it for another week.
2. **Import it.** Copy the JSON, open **导入** (Import), and choose **粘贴并预览** (Paste & Preview) or **粘贴并应用** (Paste & Apply). Preview requires **确认保存这一周** (Confirm Save). Apply replaces the same week immediately after validation.
3. **Adjust the schedule.** Open **周计划** (Weekly Plan), select a week and day, and tap a task to edit it. Use **添加事项** to add a task or the trash button to delete one.
4. **Personalize the widget.** Open **设置** (Settings), edit the top reflection or bottom heading and text, then tap **保存并更新小组件** (Save & Update Widget).
5. **Back up a week.** In Weekly Plan, choose **导出 JSON** (Export JSON), then copy or share it to Files. Export each week you want to keep. Widget reflection settings are not included in a week export.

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
