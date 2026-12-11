# YouTube Scheduler Engine

A local dashboard for scanning a folder of videos on your PC, preparing YouTube metadata,
and (in later phases) uploading and scheduling them on your channel through the
official YouTube Data API v3.

> **Current state: complete (Phases 1–7).** Video management, scheduling, Google sign-in,
> resumable YouTube uploads, the background engine, editing videos already on YouTube, and
> one-click/autostart packaging all work. Uploads, scheduled uploads and edits have been
> verified against a real channel. See [ARCHITECTURE.md](ARCHITECTURE.md).
> Phase 8 adds a Home page and the File Renamer.

## Home page and File Renamer (Phase 8)

The app now opens on **Home**, with two cards: **Video Scheduler** (the existing app, starting at
its Dashboard) and **File Renamer**. The sidebar links to all of them.

File Renamer:

1. **Add files**: *Choose files…* (Windows multi-select dialog), *Add a folder…* (all videos in it),
   or drag files in from File Explorer. Each row shows name, type and size. Drag rows or use the
   arrows to set the order; *Sort by name* sorts 1, 2, 10 naturally.
2. **Numbering and output**: pick the start number (default 1) and the folder to save to.
   *Save renamed copies* (default) never touches the originals. *Rename the original files* moves
   them and needs an explicit tick.
3. **Preview**: new names appear next to each file (`1.mp4`, `2.mkv`…; extensions are kept).
   If a name is already used in the output folder, that file gets `3 (2).mp4` instead; nothing is
   ever overwritten.
4. **Rename & Save Files** writes them. **Add to Scheduler** renames anything not yet saved and adds
   the files to the scheduler library as **Ready to schedule with no date**. It reports how many
   were imported, already in the scheduler (same path, or the same video under another name) or
   failed. Nothing is uploaded or scheduled: open the Queue and give each one its own date
   (7:30 PM IST, locked). The daily queue and *Schedule selected* skip videos without a date.

Tip: *Choose files…* / *Add a folder…* are best for big files. Files dragged into the browser are
streamed to the output folder as copies.

## Publishing rules: one video per date, always 7:30 PM IST

- **Locked time:** every video publishes at **7:30 PM (IST)**. There are no time controls anywhere;
  the editor shows "7:30 PM (IST) — LOCKED". The backend ignores any time sent to it, so the editor,
  Set dates, the calendar, reordering, YouTube rescheduling and the daily queue all use 19:30 Asia/Kolkata.
- **Unique dates:** only one video can have a given publishing date, in any status (Ready to schedule,
  Failed, Scheduled, …). Picking a taken date shows *"This date is already assigned to another video.
  Please select a different date."* and nothing is saved.
  - Checked in the browser as you type.
  - Checked again by the backend.
  - Guaranteed by a **unique index** in the database, so it holds after restarts too.
- **No automatic dates:** dates come only from you, through the editor, the calendar, or *Set dates*
  (start date plus every N days). Folder autopilot imports videos and applies templates, but never assigns a date.
- **Existing videos:** on first start, saved times were moved to 7:30 PM IST on the same date.
  Videos already scheduled on YouTube are updated there too, with `videos.update`.
  If two existing videos shared a date, one keeps it and the others are marked **Needs review**
  with the conflicting title. Nothing is deleted or overwritten.

## Save first, schedule later

Scheduling happens in two separate steps, so nothing reaches YouTube by accident.

**Step 1: Save.** Open a video in the Library and fill in:
- Title, description, tags and custom thumbnail.
- **Publishing date & time**, with a timezone (default Asia/Kolkata).

Click **Save**. Everything is stored in SQLite and the video becomes **Ready to schedule**.
Saving **never** uploads. *Set dates* in the library toolbar does the same for several videos at once.

**Step 2: Schedule selected.** In the **Library** or **Queue**:
1. Tick the videos you want; *Select all* is available. The bar shows how many are selected.
2. Click **Schedule selected (N)**. Only the ticked videos are processed.
3. Each video is checked first: publish time at least 10 minutes ahead, metadata valid, and file present and unchanged.
4. Valid videos are uploaded as private, with their own saved title, description, tags, thumbnail and publish time.
5. The results panel shows live progress, then *Scheduled*, *Failed* (with the reason), *Skipped* or *Not ready* for each video.
6. *Retry failed* resends the failed ones; an interrupted upload continues where it stopped.

A video is marked **Scheduled** only after YouTube's reply confirms the saved publish time.

- **Never uploaded twice:** videos already on YouTube or currently uploading are skipped, and a double click can't start a second upload.
- **Unselected videos are never touched.** A saved time that has passed shows a *Date passed* warning instead of failing on its own.
- **Quota and network:** if the daily quota runs out, uploads pause until midnight Pacific. Network drops are retried with backoff.
- **Hands-off mode:** Settings → Automation can upload videos as soon as they're Ready to schedule. It's **off** by default.

**Statuses:**
| Status | Meaning |
|---|---|
| Draft / Ready | In the library; no publish date saved yet |
| **Ready to schedule** | Date and time saved; nothing on YouTube yet |
| Uploading | Being uploaded after *Schedule selected* |
| **Scheduled** | On YouTube as private; YouTube confirmed the publish time |
| On YouTube | Uploaded, with no pending publish time (check its visibility) |
| **Failed** | See the reason; use *Retry* |

## Automatic daily queue

For channels that hit YouTube's daily upload or scheduling limit. Find it at the top of the
**Dashboard** (compact version on **Queue**). It's **off** until you click *Turn on*.

**What happens each day**, at or after the preferred time (default 10:00 Asia/Kolkata):
1. Finished uploads are recorded: *Scheduled*, *Failed*, or *YouTube daily limit*.
2. If today's limit (default **1 video**) is used up, or YouTube reported its daily limit today,
   nothing more happens until tomorrow.
3. Otherwise the next video is picked, **always in this order**:
   1. **Failed** videos, oldest failure first (a retry).
   2. **Ready to schedule** videos, earliest saved publish time first (a new upload).
4. The video is uploaded through the normal path, as private with **its own saved** title,
   description, tags, thumbnail and publish time. The queue never edits anything and never makes up dates.

**Rules:**
- **Publish time passed:** the video goes to **Needs review** and is never uploaded.
  This doesn't use the day's slot; the next video is tried instead. To fix it, set a new date and Save.
- **Already uploaded:** skipped. A failed video that still has a YouTube ID is never uploaded again,
  unless YouTube reported the video deleted.
- **One attempt per video per day:** a retry that fails again stays *Failed* with the newest error,
  and waits for another day.
- **YouTube refused the video's data** (title, publish time, …): it's retried only after you edit and Save it,
  so quota isn't spent on a request that will fail again.
- **Quota or daily-limit error:** processing stops for the day and resumes the next day.
  The upload pause is stored in the database, so a restart can't trigger new attempts.
  The engine's older auto-retry no longer retries limit errors at all.
- **App off at the preferred time:** the queue catches up when the app starts.
  Every attempt is saved in `daily_runs`, so restarts never cause duplicates or extra uploads.
- **Process now:** runs today's step immediately, under the same rules and the same daily limit.
- **Pause / Resume:** stops the queue temporarily. **Off** disables it.

While the daily queue is on, *hands-off mode* and the engine's auto-retry are inactive, so the
daily limit can't be exceeded. Manual *Schedule selected* still works and isn't counted against
the queue's daily limit, but it does use YouTube's real limit.

## Day-to-day use (Phase 6)

```powershell
powershell -ExecutionPolicy Bypass -File .\start.ps1
```
This builds the UI if needed, starts the backend in the background with no window, and opens
`http://127.0.0.1:8000`. Running it again just opens the browser. Logs go to `backend\data\logs\backend.log`.

```powershell
powershell -ExecutionPolicy Bypass -File .\stop.ps1
```

**Start with Windows** (recommended, so uploads and folder autopilot run on their own):
```powershell
powershell -ExecutionPolicy Bypass -File .\autostart.ps1
```
Turn it off again with `.\autostart.ps1 -Remove`.
`start-dev.ps1` is still there for development, with hot reload on port 5173.

### Editing videos that are already on YouTube

- **Metadata:** editing title, description, tags, category, language, visibility or made-for-kids
  in the video editor sends the change with `videos.update` (50 quota units per save).
  If YouTube refuses, nothing is changed in the app either.
- **Publish time:** moving a scheduled video (editor, Queue, or dragging it on the Calendar) changes
  `publishAt` on YouTube. An uploaded **private** video can also be scheduled this way.
  YouTube doesn't allow scheduling videos that are, or have been, public or unlisted.
- **Cancel publishing:** the video stays on YouTube as private and won't go public.
- **New custom thumbnail:** sent with `thumbnails.set`. Removing a custom thumbnail has to be done
  in Studio, because the API can't do it.
- **Bulk edit and templates:** these skip videos already on YouTube; edit those one at a time.
- **Status labels:** *Scheduled on YouTube* means waiting for its publish time.
  *On YouTube* means uploaded; check the visibility icon to see whether it's private, unlisted or public.

## Automation (Phase 5)

Keep the backend running (`start-dev.ps1`, or the backend window alone after `npm run build`).
The engine checks every minute.

- **Automatic uploads** (Settings → Automation):
  - By default a video is uploaded as soon as it's scheduled. YouTube holds it as private and
    publishes it at the scheduled time, **even if this PC is off then**.
  - Or choose "only shortly before the publish time" and set the number of hours.
- **Automatic retry:**
  - Network failures retry with growing gaps (10 min, 20 min, … up to 6 h), up to the retry limit.
  - Quota failures resume after midnight Pacific.
  - Sign-in failures resume after you reconnect.
- **Missed times:** a queued video whose publish time passes before its upload starts is flagged for rescheduling.
- **Folder autopilot** (Library → ⚡ on a folder chip): pick a template, a publish time,
  a frequency and a timezone.
  - The folder is rescanned every few minutes (set in Settings).
  - New files are imported once they've stopped changing for 2 minutes, so half-copied files are skipped.
  - The template is applied and each file gets the next free slot after the folder's last
    scheduled video, in file-name order. Then they upload automatically.
  - Files already in the folder are left alone unless you tick "Also schedule draft videos already in this folder".
- **Status sync:** every 15 minutes, scheduled videos past their publish time are checked on YouTube.
  They become *published*, or *failed* if the video was deleted on YouTube.
- **Run now** (Settings) runs the folder scan and the upload check immediately.
  *Recent activity* shows what the engine did.

## What Phase 3 adds

- **Calendar** (sidebar → Calendar): month, week and day views; Today and previous/next buttons.
  - Each scheduled video appears at its publish time, with its title.
  - Drag a video to another day (keeps its time) or another hour slot (week and day views).
  - Drag from the *Not scheduled* list onto the calendar to schedule it.
- **Schedule one video:** use *Schedule* in the editor or on the calendar, or *Edit* in the queue.
  Pick a date, time and timezone (default Asia/Kolkata). You can save, edit or cancel it.
- **Bulk schedule:** select videos in the library → *Schedule*.
  - Choose a start date, time, timezone and frequency (daily, every 2 days, weekly, or every N days or hours).
  - Reorder the list, *Preview* the plan, then save. Nothing is saved if any slot has a problem.
- **Queue** (sidebar → Queue): every scheduled video in publish order, with thumbnail, file name,
  date, time, countdown and status.
  - Move a video earlier or later; it swaps publish slots with its neighbour.
  - Edit or remove a video from the queue.
  - Videos whose publish time has passed are highlighted.
- **Rules:** at least 10 minutes and at most 2 years ahead. Two videos can't share the same minute.
  Times skipped by a daylight-saving change are rejected.

## What Phase 2 adds

- **Library views:** grid or list (your choice is remembered). Search by title, file name or tag.
  Sort by file name, title, date added, last edited, size, duration, format or status.
- **Preview images:** each card shows a frame grabbed from the real video, or your custom thumbnail.
- **Multi-select:** tick boxes, Shift-click for a range, Ctrl-click, *Select all*, and Esc to clear.
  When videos are selected, a toolbar appears with *Bulk edit*, *Apply template*, *Mark ready* and *Draft*.
- **Bulk edit:**
  - Tags: add to, replace or remove from existing tags.
  - Description: append, prepend or replace.
  - Also category, visibility, made for kids, default language and status.
  - Titles: edit each one individually, or fill them from a pattern such as `Ep {n}: {title}`.
  - Bulk changes are **all-or-nothing**. If one video would break a YouTube limit, nothing is
    saved and the failing videos are listed.
- **Templates** (sidebar → Templates): reusable presets. Empty fields leave a video's value unchanged.
- **Metadata editor:**
  - New *Default language* field.
  - Save indicator: *Unsaved changes* → *Saving…* → *Saved*.
  - Ctrl+S saves. *Revert* discards edits, and you're warned before closing with unsaved changes.
- **Thumbnail manager:** upload (or drag in) a JPG, PNG or GIF. You can preview, change or remove it. Rules:
  - Rejected: over 2 MB, under 640 px wide, or not a real image.
  - Accepted with a warning: not 16:9, or smaller than 1280×720.
  - Thumbnails are stored in `backend\data\thumbnails` and will be sent to YouTube when uploads arrive (Phase 4).
- **Responsive layout:** below 1024 px wide, the sidebar collapses to icons.
- **Database upgrades automatically.** If you used Phase 1, your existing database gets the
  new columns on first start. Nothing is lost.

## What Phase 1 does

- Scan any local folder (optionally with subfolders) for MP4, MOV, MKV, AVI, WEBM, WMV, FLV, MPEG, TS and more
- Read duration, resolution and codec with `ffprobe`; flag unreadable files
- Flag Shorts-eligible videos (vertical or square, ≤ 3 min)
- Rescanning picks up new files, changed files and files that went missing, without creating duplicates
- Edit title, description, tags, category, visibility and "made for kids", validated against YouTube's limits
  (title ≤ 100 chars, description ≤ 5000 bytes, tags ≤ 500 chars total, no `<` `>`)
- Move videos between **Draft** and **Ready**
- Dashboard with library size, runtime, pipeline breakdown and system health
- All data lives in SQLite (`backend\data\scheduler.db`) and survives restarts
- Default timezone: **Asia/Kolkata**

## Prerequisites (Windows)

| Tool | Version | Install |
|------|---------|---------|
| Python | 3.11 or newer | `winget install Python.Python.3.12` (tick "Add to PATH") |
| Node.js | 20 or newer | `winget install OpenJS.NodeJS.LTS` |
| FFmpeg (for ffprobe) | any recent | `winget install Gyan.FFmpeg` |

Open a **new** PowerShell window after installing, then check:

```powershell
python --version; node --version; ffprobe -version
```

> Keep the project in a short path such as `C:\Projects\yt-scheduler`. Very deep folder paths
> can exceed Windows' 260-character limit and break Python package DLLs inside `.venv`.

## Upgrading from Phase 1

Run `setup.ps1` again. It installs the two new Python packages (`python-multipart`, `pillow`).
Your library data is kept.

## Setup (one time)

From the project folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

This creates `backend\.venv`, installs the Python packages, copies `backend\.env.example`
to `backend\.env`, and runs `npm install` in `frontend`.

## Run

```powershell
powershell -ExecutionPolicy Bypass -File .\start-dev.ps1
```

Two windows open (API on `http://127.0.0.1:8000`, UI on `http://localhost:5173`) and the
browser opens the dashboard. Close both windows to stop.

To run them by hand instead:

```powershell
cd backend; .\.venv\Scripts\python.exe run.py --reload
```

```powershell
cd frontend; npm run dev
```

**Single-process mode:** run `npm run build` in `frontend` once. The backend then also serves the
UI at `http://127.0.0.1:8000`, so you only need the backend window.

## Using it

1. Open **Video Library**.
2. Paste a folder path such as `D:\Videos\To Upload`, or click **Browse…** to use the Windows folder dialog.
3. Turn on **Include subfolders** if you need them, then click **Scan folder**.
4. Click a video card to edit its metadata. Click **Save & mark ready** when it's done.
5. After adding or removing files, click the ↻ icon on the folder chip to rescan.

Removing a folder or video only removes it from the library. **Files on disk are never deleted.**

## Configuration (`backend\.env`)

| Key | Default | Purpose |
|-----|---------|---------|
| `YTS_TIMEZONE` | `Asia/Kolkata` | Display and scheduling timezone |
| `YTS_DATA_DIR` | `./data` | SQLite DB location (and tokens/thumbnails later) |
| `YTS_FFPROBE_PATH` | *(PATH lookup)* | Full path to `ffprobe.exe` if it isn't on PATH |
| `YTS_CORS_ORIGINS` | `localhost:5173` | Allowed UI origins |
| `YTS_GOOGLE_CLIENT_SECRETS_FILE` | `./secrets/client_secret.json` | OAuth client (Phase 2) |

Restart the backend after changing `.env`.

## Connecting your YouTube channel (Phase 4)

1. Go to [Google Cloud Console](https://console.cloud.google.com/) and create a project.
2. Under **APIs & Services → Library**, enable **YouTube Data API v3**.
3. Under **OAuth consent screen**, choose *External*, fill in the app name and add your Google account as a **test user**.
4. Under **Credentials → Create credentials → OAuth client ID**, choose **Desktop app**, then download the JSON.
5. Save it as `backend\secrets\client_secret.json`. Restarting the backend isn't needed.
6. In the app, open **Channel** and click **Sign in with Google**. Approve all the YouTube permissions on Google's page.

The client file and tokens stay on the backend and are never sent to the browser.
The refresh token is encrypted with Windows DPAPI in `backend\data\google_token.bin`.
Only your Windows user on this PC can decrypt it. *Disconnect* revokes the token at Google and deletes it.

If Google shows `redirect_uri_mismatch`, create a **Web application** client instead and
add `http://127.0.0.1:8000/api/auth/callback` as an authorised redirect URI.

## Uploading (Phase 4)

- **Upload now:** from Queue (one video or *Upload all queued*) or from the library toolbar.
  - A scheduled video is uploaded as *private* with YouTube's `publishAt`, so YouTube publishes it at the scheduled time.
  - An unscheduled video uses its own visibility setting.
- **Resumable:** files go up in 8 MB chunks, and the session is saved after every chunk.
  After a network drop the app retries with backoff and continues from the byte YouTube already has.
  This also works after *Retry* and after an app restart; YouTube keeps a session for about a week.
- **Errors:**
  - Quota exhausted: uploads pause until midnight Pacific.
  - Expired sign-in: uploads pause until you reconnect.
  - Invalid data or a changed or missing file: the video fails with the exact reason.
  - Rejected custom thumbnail (YouTube requires a verified channel for these): the upload still succeeds and you get a warning.
- **Progress:** Queue shows a progress bar with the percentage, speed and time left, plus a link to YouTube Studio once a video is uploaded.
- Editing a video's metadata or schedule discards any half-finished upload session, so YouTube always gets the latest data.

Quota note: new projects get 10,000 API units per day. `videos.insert` has historically cost
1,600 units, which works out to about **6 uploads per day**. Check Google's current quota
calculator for today's costs. Phase 3 detects `quotaExceeded` and pauses the queue.

## Security model

- The API listens on `127.0.0.1` only. It is not reachable from your network.
- Requests with a foreign `Host` header (DNS-rebinding) or a foreign `Origin` on write requests are rejected.
- OAuth client secrets and tokens are kept server-side. From Phase 2, tokens are encrypted at rest.

## Tests

```powershell
cd backend; .\.venv\Scripts\python.exe -m pytest -q
```

The tests generate small real video files with FFmpeg. Phase 1 tests cover scanning, rescans,
missing files, recursion, metadata validation, stats, folder removal and origin blocking.
Phase 2 tests cover:
- upgrading a Phase 1 database
- default language and format
- bulk tags, descriptions and titles
- all-or-nothing bulk saves
- template create, edit, delete and apply
- every thumbnail rule, plus replacing, serving and removing thumbnails
- preview frames
- data surviving an app restart

## Project layout

```
backend/
  app/
    main.py            FastAPI app, security middleware, static UI serving
    config.py          Settings (.env, YTS_ prefix)
    database.py        SQLite engine (WAL), UTC datetime type
    models.py          ScanFolder, Video, MetadataTemplate
    schemas.py         Pydantic request/response models
    api/               library.py, videos.py (incl. bulk + thumbnails), templates.py, system.py
    services/          scanner.py, media_probe.py, metadata.py (validation + bulk apply),
                       thumbnails.py (validation, storage, preview frames), youtube_meta.py
  tests/               test_phase1.py, test_phase2.py
frontend/
  src/
    pages/             Dashboard, Library, Templates, Settings, ComingSoon
    components/        Sidebar, ScanPanel, VideoCard, VideoTable, VideoThumb, VideoEditor,
                       ThumbnailManager, BulkToolbar, BulkEditor, TagInput, Toast, ui
    lib/               api.js (TanStack Query hooks), format.js
```
