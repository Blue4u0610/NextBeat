# Review follow-up: usability and error handling

Implemented on 3 December 2026, following the completion and filtering work in `9c2f1ab`.

## Scope and acceptance criteria

The changes below correspond to five improvement candidates in the team's Sprint 3–4 review plan. Task completion and filtering were delivered in the previous increment and are not counted again here.

| Review ID | Delivered change | Acceptance criteria |
| --- | --- | --- |
| I2 | Current-week examples | Use example generates Monday through Sunday in the selected plan's time zone, or the device's zone when no plan exists. The zone is shown in the import screen. The full plan can be previewed and saved. Fixed preview fixtures remain unchanged. |
| I3 | Delete confirmation | The dialog identifies the task, date, and times. Cancel leaves the task and its completion unchanged. Confirm deletes only the captured task ID. |
| I6 | Empty-day copy | The Today card uses everyday language in Chinese and English instead of describing the JSON `items` array. |
| I9 | Export error handling | A failed export displays its validation error. Copy and Share are disabled. A successful export can still be copied and imported as valid JSON. |
| I10 | Edit from Today | Tapping the task body opens the existing editor. Completion remains a separate control. Saving updates Today and Week, preserves completion and identity, persists across relaunch, and requests a widget reload. |

## Implementation decisions

- Example dates use calendar-day arithmetic rather than adding 24-hour intervals. Tests cover a week crossing New Year, different time zones selecting different weeks at the same instant, and both daylight-saving transitions in New York.
- The example contains three non-overlapping tasks per day, with Chinese or English content. Filling it into the editor does not save or replace a week; the existing preview/save flow still applies.
- Deletion captures the week, date, and stable task ID when the dialog opens. It does not depend on a row index that could change after filtering or editing.
- Today reuses `TaskEditorView` and the existing validated repository update operation. It does not add a second persistence path.
- Export keeps success and failure separate using `Result`. The error message never becomes exportable content. A Debug-only test flag deliberately invalidates an in-memory copy to test the error screen; it does not alter stored data and is excluded from the Release build.

## Test changes

Two core tests were added for live-example date generation. Three UI tests were added for current-week example import, editing from Today, and export failure/success. The existing delete test was extended to check both cancellation and confirmation.

The targeted UI run also rechecks language persistence, paste-and-apply validation, and completion/filtering on Today. Tests use generated fixture schedules on a disposable simulator, separate from the connected iPhone's data.

## Report wording

> Following the initial completion and filtering increment, the team addressed five usability and error-handling items identified during review. The import screen now generates examples for the current week, task deletion requires confirmation, and tasks can be edited directly from Today. Empty-day messages were rewritten for users, while export errors now prevent invalid content from being copied or shared. The changes reuse the existing validation and persistence layers. Verification covers calendar and time-zone boundaries, deletion cancellation, completion preservation after editing, and both successful and failed export flows.

Use this paragraph with the verification results and screenshots below.


## Verification environment

- Xcode 27.2; iPhone 17 simulator running iOS 27.0.
- Physical deployment: iPhone 17 Pro Max running iOS 27.3, connected by cable.
- App and embedded widget were built in Release with the existing bundle identifiers and development team. Both signed entitlements and provisioning profiles include the same App Group. Code-signature verification succeeded.
- The new build was installed over the existing app. The first launch was blocked by iOS developer trust; after the user verified the developer on the phone, launch succeeded. A captured screen confirmed the app's normal home screen, with no shared-storage error banner.
- The development profiles expire on 10 December 2026. This installation still uses personal development signing.

The physical-device check verifies installation and launch. The automated feature flows run on the disposable simulator. The phone's schedules were not replaced with test fixtures.

Local evidence is in `TestResults/review-improvements-2026-12-03/` (excluded from Git), including the build log, installation result, verified launch result, device screenshot, core logs, and UI result bundle. Public screenshots use English simulator fixtures.

## Results

| Check | Result | Evidence |
| --- | --- | --- |
| Core XCTest suite | 32 passed, 0 failures; includes 2 new example-generation tests | `core-tests.log` |
| Standalone harness | 26 checks passed | `core-harness.log` |
| Targeted app UI suite | 7 passed, 0 failures; 3 new tests, 1 extended test, 3 existing regressions | `Targeted.xcresult`, `ui-tests.log` |
| App and widget | Debug simulator test build and signed Release device build succeeded | `ui-tests.log`, `device-build.log` |
| iPhone deployment | Installed successfully and launched after user verification | `device-install.json`, `device-launch-verified.json`, `device-launch.png` |

The targeted UI tests are:

- `testCurrentWeekExampleCanBePreviewedAndApplied`
- `testEditingAndDeletingCompletedTaskKeepsOtherTasksCorrect`
- `testExportFailureDisablesActionsAndValidCopyCanBeImported`
- `testLanguageSwitchPersistsAndPreservesPlans`
- `testPasteApplyPersistsAndRejectsInvalidReplacement`
- `testTodayEditingPreservesCompletionAndPersists`
- `testTodayFocusCompletionAndFilter`

The deletion and Today-editing tests were repeated successfully with clearer English fixture titles for the final screenshots (`Screenshots.xcresult`). These are reruns of the same tests, not additional test cases.

English screenshots:

- [Current-week example](../Screenshots/nextbeat-current-week-example.png)
- [Delete confirmation](../Screenshots/nextbeat-delete-confirmation.png)
- [Export error and disabled actions](../Screenshots/nextbeat-export-error.png)
- [Editor opened from Today](../Screenshots/nextbeat-today-editor.png)

These checks add to the [earlier Sprint 3–4 validation](SPRINT_3_4_VALIDATION.md). They do not repeat its complete Home Screen widget or accessibility suites; the widget implementation is unchanged in this increment.
