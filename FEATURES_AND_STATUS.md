# Features and Status

## Status legend

- **User-reported complete:** The user said the feature/phase was complete, but the code has not been audited here.
- **Required / requested:** The behaviour was specified, but implementation is not verified.
- **Unknown:** No reliable implementation evidence is available.
- **Verify in code:** The next developer must inspect and test it.

## Original phases

| Feature / phase | Available status | Required verification |
|---|---|---|
| Dashboard and Folder Scanner | User-reported complete | Inspect scanner, supported file types, folder permissions, duplicate detection and UI |
| Metadata Manager | User-reported complete | Confirm exact metadata persistence and no rewriting |
| Thumbnail Manager | User-reported complete | Confirm thumbnail selection, storage and upload behaviour |
| Calendar and Scheduling Queue | User-reported complete | Inspect date/time handling, queue statuses and persistence |
| Google OAuth and YouTube API | User-reported complete | Verify OAuth flow, scopes, token refresh and API calls without exposing credentials |
| Automatic Video Upload Engine | User-reported complete | Verify upload, resumability, error handling and saved YouTube IDs |
| Background Scheduling Engine | User-reported complete | Verify it runs without an open browser and survives restarts |
| Testing and Final Polish | User-reported complete | Inspect actual tests and run them; do not assume coverage |

## Later requested features and rules

| Feature / requirement | Available status | Notes |
|---|---|---|
| Automatic daily queue processor | Required / requested; implementation unknown | One processing attempt per day by default |
| Failed-video priority queue | Required / requested; implementation unknown | Retry failed items before new ready items |
| Unique publishing date | Required / requested; implementation unknown | One video per calendar date |
| Locked publishing time | Required / requested; implementation unknown | 7:30 PM Asia/Kolkata for every video |
| Home Page | Requested; implementation unknown | Main landing page and navigation |
| File Renamer | Requested; implementation unknown | Rename selected video files sequentially, preserving extensions |
| Add renamed files to Scheduler | Requested; implementation unknown | Import into existing queue; do not upload immediately |

## Mandatory source audit

Before changing anything, inspect:
1. Frontend routes/pages and navigation.
2. Backend route/controller/service modules.
3. Database models, schema, migrations and constraints.
4. Background worker/scheduler startup and shutdown.
5. YouTube upload service and OAuth token handling.
6. Tests, logs and error handling.
7. File scanning, renaming and import logic, if present.

For each feature, update this file with one of:
- Implemented and verified.
- Implemented but not yet tested.
- Partially implemented.
- Not implemented.
- Broken / needs repair.

Include evidence: relevant file paths, function/class names, tests run, and any known limitations. Do not label a feature “complete” solely because a UI button exists.
