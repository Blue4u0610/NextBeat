# Sprint 3–4 implementation and validation

This note records software changes and verification performed on 3 December 2026.

## Delivered behavior

| Area | Behavior |
| --- | --- |
| Completion | Tasks can be completed and reopened from Today and Week. Changes persist after relaunch. |
| Task identity | Editing and sorting preserve identity and completion. Adding or deleting one item does not move another item’s status. |
| Daily review | Each day has a completion count, progress bar, and All / To do / Completed filter. Filters do not alter or export only part of the schedule. |
| End states | Schedule ended is based on time. All done for today requires every task to be manually completed. Empty days and empty filter results have separate messages. |
| Widget | Checkmarks indicate completed tasks; all-completed and schedule-ended states have distinct text. All writes request a WidgetKit reload. |
| Language and accessibility | New controls and messages support English and Simplified Chinese. Completion has a checkmark and accessibility value; it is not communicated only by color. At accessibility text sizes the filter uses a menu, task times move above the title, and week actions stack vertically. |

## Persistence and import decisions

- The shared archive is version 2. It retains the existing `plans-v1.json` file location so installed plans are found.
- Version 1 loads without rewriting data. App and widget derive identical task IDs. The first successful mutation backs up the original bytes to `plans-v1.json.before-completion.backup` before writing version 2.
- Missing IDs/completion fields in version 2, duplicate IDs, damaged files, and unknown versions are errors. They are not replaced with an empty store.
- A same-week import is fully validated before replacement. Date, time zone, title, start, and end must match to retain completion. A reminder-only change retains it. Other changed/new tasks start incomplete; omitted tasks are removed.
- In-app editing retains identity and completion even if title or times change. Deleting a task removes its record. Stale editor IDs fail without editing a different task.
- JSON exchanged with AI agents keeps the original seven-day schema. It does not include IDs or completion history. Exports include every task regardless of filter. A fresh installation cannot recover completion history from a schedule export.
- Current/next task selection remains clock-based. Completing a task does not move another scheduled task into its time slot.

## Automated checks

Core tests cover migration/backup, independent shared-file readers, reopening, sorting, adding/deleting, stale IDs, import matching, cross-week isolation, malformed archives, JSON round trips, time-zone/DST validation, 24:00, task boundaries, and timeline transitions.

UI tests exercise actual imports, edits, completion, reopening, filtering, relaunch persistence, unchanged and invalid replacement, all-completed state, language switching, and reflection settings.

Set the developer directory when the global command-line selection points to CommandLineTools:

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
swift test
sh Scripts/run-core-checks.sh
xcodebuild -project NextBeat.xcodeproj -scheme NextBeat \
  -destination 'platform=iOS Simulator,name=NextBeat Sprint QA' \
  -derivedDataPath DerivedData -parallel-testing-enabled NO \
  -skip-testing:NextBeatUITests/NextBeatUITests/testWidgetCompletionRefresh \
  -skip-testing:NextBeatUITests/NextBeatUITests/testAccessibleCompletionLayout \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES test
```

Use a separate simulator for UI tests: the suite imports fixtures and modifies that simulator’s saved weeks and settings. Simulator builds need local signing so both targets retain their App Group entitlements.

## Verification results

Environment: macOS 27.0 (26A428), Xcode 27.2 (27B52), iPhone 17 simulators running iOS 27.0.

| Check | Result | Local evidence |
| --- | --- | --- |
| App and widget builds | Debug simulator build and Release build succeeded | `build.log`, `release-build.log` |
| SwiftPM core suite | 30 tests passed, 0 failures | `core-tests.log` |
| Standalone core harness | 26 checks passed | `core-harness.log` |
| App UI regression suite | 13 tests passed, 0 failures | `UITests-Final.xcresult` |
| Home Screen widget integration | Passed: completion checkmark appears, tapping opens the app, reopening removes the checkmark | `WidgetRefresh-Final.xcresult` |
| Accessibility UI | Passed in dark appearance with accessibility-large text: long title, completion, and menu filtering | `Accessibility-Reviewed.xcresult` |

Raw build/test logs and `.xcresult` bundles are under `TestResults/sprint3-4-2026-12-03/` locally (excluded from Git). Selected English screenshots are in [Screenshots](../Screenshots/README.md).

The widget check waits for its rendered content to change; it does not treat a reload request as proof of a refresh. Updates took several seconds in this simulator. The test permits up to 60 seconds, which is a test timeout rather than a product refresh guarantee.

The general UI suite runs on `NextBeat Sprint QA`. The SpringBoard integration runs separately on `NextBeat Widget QA`; it uses a disposable Home Screen and expects the widget on the second page. SpringBoard identifies widgets differently from normal app icons, so the test locates the visible widget by its full-size frame. A large portrait widget requires the iOS version that supports that family.

```sh
xcodebuild -project NextBeat.xcodeproj -scheme NextBeat \
  -destination 'platform=iOS Simulator,name=NextBeat Widget QA' \
  -derivedDataPath DerivedData -parallel-testing-enabled NO \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES \
  -only-testing:NextBeatUITests/NextBeatUITests/testWidgetCompletionRefresh test
```


The accessibility test uses dark appearance and the `accessibility-large` content size on `NextBeat Widget QA`. It marks a long-titled task complete and applies the Completed menu filter. Restore the simulator’s appearance and text size after the check.

```sh
xcrun simctl ui "NextBeat Widget QA" appearance dark
xcrun simctl ui "NextBeat Widget QA" content_size accessibility-large
xcodebuild -project NextBeat.xcodeproj -scheme NextBeat \
  -destination 'platform=iOS Simulator,name=NextBeat Widget QA' \
  -derivedDataPath DerivedData -parallel-testing-enabled NO \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES \
  -only-testing:NextBeatUITests/NextBeatUITests/testAccessibleCompletionLayout test
xcrun simctl ui "NextBeat Widget QA" content_size large
xcrun simctl ui "NextBeat Widget QA" appearance light
```

## Limits

WidgetKit controls visible refresh timing. A reload request does not guarantee immediate redraw. The widget displays completion; completion controls live in the app. This validation does not renew an iPhone’s provisioning profile or constitute a fresh physical-device deployment.
