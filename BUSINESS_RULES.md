# Business Rules and Scheduling Requirements

This document records the intended product rules. The next developer must verify each rule in the implementation and add tests.

## 1. Manual metadata must remain exact

The user supplies the title, description, tags and thumbnail.

- Preserve the user's exact text and selected thumbnail.
- Do not generate, rewrite, normalize, or optimize metadata using AI.
- Do not silently change metadata during scheduling, retries, renaming, or import.
- Upload the saved values to YouTube as supplied.

## 2. Unique publishing date

- Only one video may own a given calendar publishing date.
- A second video cannot be saved with a date already assigned to another video.
- Check the rule when creating or editing a video, importing files, bulk actions, and automatic processing.
- Enforce the rule on the backend/database, not only in the frontend.
- When editing a video, exclude that same video record from its duplicate-date check.
- Do not silently change dates to resolve a conflict.
- Conflicts in existing records must be reported for manual resolution.
- The owner specified this as **date-only uniqueness**. Do not add a separate rule that forbids reusing the same clock time on different dates.

The precise set of statuses included in the uniqueness check should be verified against the latest product decision. The requested behaviour was to prevent reuse of dates already assigned to other videos, including items in the queue, failed items and scheduled items, unless explicitly removed from the queue.

## 3. Locked publication time

- Every video's publication time must be exactly **7:30 PM**.
- Time zone: **Asia/Kolkata** (India Standard Time).
- Store/interpret the time with an explicit timezone-safe strategy.
- The UI must show a read-only indicator such as `7:30 PM (IST) — LOCKED`.
- Do not allow manual, bulk, or automatic overrides.
- When saving a schedule, ensure its publication time is 19:30 in Asia/Kolkata.
- Verify how the YouTube API expects the scheduled publication timestamp and convert correctly; do not assume the server's local timezone is IST.

## 4. Daily processing limit

- Default maximum: one video processing/upload attempt per calendar day.
- The background processor should work independently of the browser being open, if that is the implemented architecture.
- Provide a setting to enable/disable automatic processing and pause/resume it if those controls exist or are added.
- Persist processing history so a restart does not accidentally cause a second attempt on the same day.
- Use Asia/Kolkata as the intended business timezone for daily boundaries unless the implementation has a documented, approved alternative.

## 5. Queue priority

Every daily processing cycle must use this priority:

1. Eligible failed videos, oldest failure first.
2. If there are no eligible failed videos, the next eligible `READY TO SCHEDULE` video.

Process only one item per day by default.

If a failed retry fails again:
- Keep it in FAILED status.
- Record the latest error and attempt history.
- Do not retry it repeatedly on the same day.
- Consider it on the next eligible day according to the queue policy.

If a failed queue is empty, process a ready video.

## 6. Preserve each video's assigned publication date

Each prepared video already has its own saved publishing date.

- Never generate or auto-increment publishing dates.
- Never change a video's saved publication date during queue processing or retry.
- Use the video's saved date with the locked 7:30 PM IST time.
- If the publication date is already in the past, do not publish immediately as a fallback. Flag it for manual review.
- If YouTube rejects the requested schedule, record the reason and defer/flag according to the error; do not silently alter the date.

## 7. Avoid duplicate uploads

- Do not upload a video again if it has already been successfully uploaded and scheduled.
- Persist the YouTube video ID and processing state.
- Make processing idempotent where possible.
- Recover safely after app/backend restart.
- Prevent duplicate jobs and concurrent workers from processing the same video.

## 8. YouTube errors, quota and channel restrictions

- Distinguish YouTube API quota errors from channel-level scheduling restrictions; they are not necessarily the same limit.
- If a daily restriction or quota error is returned, stop further attempts as appropriate and defer to the next eligible day.
- Do not repeatedly hammer the API.
- Do not attempt to bypass limits using multiple accounts/channels or other evasive workarounds.
- Store useful, non-sensitive error details for the dashboard and debugging.

## 9. File Renamer and Scheduler integration

The requested File Renamer workflow:
- User selects multiple video files.
- Preview sequential names beginning at `1`, preserving each original extension (for example `1.mp4`, `2.mkv`, `3.mp4`).
- User can reorder the file list if supported.
- Rename safely without overwriting unrelated files.
- `Add to Scheduler` imports the renamed files into the existing scheduler/database.
- Initial status: `READY TO SCHEDULE`.
- Importing must not upload to YouTube immediately.
- Prevent duplicate imports of the same file.
- Existing metadata/date/time validation rules must still apply. Do not invent metadata or publication dates.

## 10. Home Page

The requested Home Page is the app's main landing page and should provide navigation to:
- Existing Video Scheduler.
- File Renamer.
- Other modules only when they actually exist.

Do not rebuild the scheduler as a second app or create a second database.
