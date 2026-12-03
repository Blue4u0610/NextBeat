# Weekly plan JSON

[Back to NextBeat](../README.md) · English · [简体中文](PLAN_FORMAT.zh-CN.md)

NextBeat imports one complete week at a time. Paste plain JSON into the Import tab, without Markdown code fences or explanatory text. If you use your AI agent to prepare a plan, give it this format and the time zone you want to use. For the full workflow, from discussing a schedule to importing it, see the [user guide](../README.md#using-nextbeat).

## Example

This is a complete, valid week with one task on Monday. The other six days are intentionally empty. For a different week, change `week_start` and all seven `date` values together.

```json
{
  "week_start": "2026-10-05",
  "timezone": "America/New_York",
  "days": [
    {
      "date": "2026-10-05",
      "items": [
        {
          "start": "09:00",
          "end": "10:30",
          "title": "Study session",
          "tip": "Write down three key points."
        }
      ]
    },
    { "date": "2026-10-06", "items": [] },
    { "date": "2026-10-07", "items": [] },
    { "date": "2026-10-08", "items": [] },
    { "date": "2026-10-09", "items": [] },
    { "date": "2026-10-10", "items": [] },
    { "date": "2026-10-11", "items": [] }
  ]
}
```

A [longer example](../Examples/week-2026-10-05.json) includes several tasks and a task ending at midnight. Both examples use historical dates; they will not appear as the current week unless the current date falls within that week in the specified time zone.

## Fields

All fields below are required.

| Field | Type | Meaning |
| --- | --- | --- |
| `week_start` | String | Monday of the week, in `YYYY-MM-DD` format |
| `timezone` | String | IANA time zone, such as `America/New_York`, `Europe/London`, or `Asia/Shanghai` |
| `days` | Array | Exactly seven days, ordered from Monday through Sunday |
| `days[].date` | String | The day's date, in `YYYY-MM-DD` format |
| `days[].items` | Array | Tasks in ascending start-time order; use `[]` for an empty day |
| `start` | String | Task start, from `00:00` through `23:59` |
| `end` | String | Task end, from `00:00` through `23:59`, or `24:00` for the end of that day |
| `title` | String | Task title; cannot be empty or whitespace only |
| `tip` | String | A short note shown with the task; may be `""` |

## Dates and times

- Dates must be consecutive and begin on `week_start`. Do not omit empty days.
- Times use the 24-hour clock with two digits each for hours and minutes: `09:00`, not `9:00`.
- A task must end after it starts. Tasks may have gaps between them or touch at a boundary, such as `09:00–10:00` followed by `10:00–11:00`, but they cannot overlap.
- `24:00` is valid only as an end time. A task from `23:00` to `24:00` ends at the next midnight.
- Split other overnight tasks into two items on adjacent dates. For example, use `23:00–24:00` on Monday and `00:00–01:00` on Tuesday, rather than `23:00–01:00` on Monday.
- The plan's time zone governs every date and time. Local times skipped or repeated during a daylight-saving transition are rejected because the JSON does not specify which instant to use.

A task is current from its start time up to, but not including, its end time. At `10:00`, a `09:00–10:00` task has ended; an adjacent task starting at `10:00` becomes current. The widget's visible update may be delayed by iOS.

## Saving and replacement

**Paste & Preview** validates the clipboard and displays the week. Nothing is saved until you confirm. **Paste & Apply** validates the clipboard and saves immediately.

The entire week must pass validation before replacement. A plan with the same `week_start` replaces that week, including its time zone and all tasks. It does not merge individual days or items. Other saved weeks are kept. Invalid JSON, invalid schedules, and an empty clipboard leave the existing plan unchanged.

## Completion records

Completion is local to the app and is not part of this JSON format. Do not ask your AI agent to add task IDs or completion fields. Export includes all scheduled tasks regardless of the active filter, but does not export completion history.

During replacement, a task keeps its local identity and completion status only when its week, date, time zone, title, start, and end match the saved task exactly. Its `tip` may change. New or changed tasks start incomplete; omitted tasks are removed. Other weeks are unaffected. In-app editing preserves the task’s completion status, including when its time changes.

A failed validation leaves both the saved schedule and completion records unchanged. A fresh installation has no completion records to match, so restoring a schedule there starts every task incomplete.

## Fixing an import error

| Error | What to check |
| --- | --- |
| Invalid JSON | Copy only the JSON object; use straight double quotes, remove trailing commas, and omit code fences |
| Missing field or wrong type | Include every required field; `days` and `items` are arrays, and each task's values are strings |
| Incorrect week or date | Set `week_start` to Monday and include all seven dates in order |
| Invalid time or overlap | Use `HH:mm`, sort by start time, and check each task against the previous end time |
| Invalid time zone or daylight-saving time | Use an IANA zone and choose an unambiguous local time that exists on that date |

For task-level errors, the message identifies the date and item involved. Fix the source JSON and import again. You can also edit the pasted text in the app and choose **验证并预览** (Validate & Preview).

## Export and restore

Open **周计划** (Weekly Plan), select a week, and choose **导出 JSON** (Export JSON). Copy or share the output and save it somewhere you can retrieve later. To restore it, copy the saved JSON and import it using either workflow.

Exports use the same format shown here and contain one week at a time. Completion history, widget reflection text, and settings are stored separately and are not included.
