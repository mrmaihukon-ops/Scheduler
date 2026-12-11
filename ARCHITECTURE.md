# YouTube Scheduler Engine — Architecture

## 1. Shape of the system

```
┌──────────────────────────── Your Windows PC ────────────────────────────┐
│                                                                          │
│  Browser (http://localhost:5173)          FastAPI backend (127.0.0.1:8000)│
│  ┌──────────────────────────┐   /api/*    ┌───────────────────────────┐  │
│  │ React + Tailwind SPA     │ ──────────▶ │ REST API (routers)        │  │
│  │ - Dashboard / Library    │             │ Services                  │  │
│  │ - Calendar / Queue       │ ◀────────── │  - scanner + ffprobe      │  │
│  │ - Channel / Settings     │   JSON      │  - youtube client  (P2/P3)│  │
│  └──────────────────────────┘             │  - upload worker   (P3)   │  │
│        no secrets here                    │  - APScheduler     (P4)   │  │
│                                           └────────────┬──────────────┘  │
│                                                        │                 │
│        Local video folders  ◀── read directly ─────────┤                 │
│                                                        ▼                 │
│                              backend/data/  scheduler.db (SQLite, WAL)   │
│                                             token.enc   (encrypted, P2)  │
│                                             thumbnails/ (P4)             │
└────────────────────────────────────────────────────────┬─────────────────┘
                                                         │ HTTPS (OAuth 2.0)
                                                         ▼
                                           Google OAuth + YouTube Data API v3
```

### Why the backend reads the folder (not the browser)

A browser folder picker only hands JavaScript `File` blobs. Uploading those would mean
pushing every multi‑GB video through the browser into the backend first, and the upload
would die the moment the tab closes. Because the backend runs on the same PC, it reads
the files straight from disk instead. This is what makes **resumable uploads**,
**retries** and **scheduling after a restart** possible. The UI provides a path box and
a native Windows "Browse…" dialog (opened by the backend via `tkinter`).

### How "scheduling" maps onto YouTube

YouTube's own scheduling is: upload the video as `privacyStatus=private` with
`status.publishAt=<RFC 3339 time>`; YouTube flips it public at that time. The engine
therefore has two time concepts per video:

| Field          | Meaning                                                                |
|----------------|------------------------------------------------------------------------|
| `publish_at`   | When the video goes live on YouTube (sent as `status.publishAt`)        |
| `upload_at`    | When the local engine starts the upload (default: ASAP / N hours before) |

APScheduler fires the upload jobs; YouTube handles the actual go‑live. A video only
becomes `scheduled` after the API has returned a real video ID — never before.

## 2. Tech stack

| Layer        | Choice                                                          |
|--------------|-----------------------------------------------------------------|
| Frontend     | React 19, Vite, Tailwind CSS v4, React Router, TanStack Query, lucide icons |
| Backend      | Python 3.11+, FastAPI, Uvicorn, Pydantic v2, SQLAlchemy 2.0      |
| Database     | SQLite (WAL mode) in `backend/data/scheduler.db`                 |
| Scheduler    | APScheduler 3.x with `SQLAlchemyJobStore` on the same DB (P4)    |
| Media probe  | `ffprobe` (FFmpeg) for duration / resolution / codec             |
| YouTube      | `google-api-python-client`, `MediaFileUpload(resumable=True)` (P3)|
| Auth         | `google-auth-oauthlib` installed‑app flow, loopback redirect (P2)|
| Secrets      | `client_secret.json` stays in `backend/secrets/`; refresh token encrypted with Fernet, key in Windows DPAPI‑protected file / env (P2) |

## 3. Data model

`scan_folders` — a folder the user has added (path, recursive flag, last scan time).

`videos` — one row per local file:

* file: `file_path`, `path_key` (normalised, unique), `file_name`, `folder_path`,
  `size_bytes`, `file_mtime`, `duration_seconds`, `width`, `height`, `video_codec`,
  `is_missing`
* metadata: `title`, `description`, `tags` (JSON), `category_id`, `visibility`,
  `made_for_kids`, `default_language`
* thumbnail: `thumbnail_path` (file name), `thumbnail_width`, `thumbnail_height`,
  `thumbnail_size_bytes`, `thumbnail_updated_at`
* scheduling: `publish_at` (UTC), `upload_at` (UTC)
* upload state: `status`, `youtube_video_id`, `upload_session_uri`, `bytes_uploaded`,
  `retry_count`, `last_error`, `last_error_kind`
* `created_at`, `updated_at` (UTC; displayed in Asia/Kolkata)

`metadata_templates` — named presets (Phase 2). Each field is nullable; `NULL` = unchanged.

Later phases add `upload_attempts` (history log) and `channel_account`.

### Video status lifecycle

```
draft ──▶ ready ──▶ queued ──▶ uploading ──▶ scheduled ──▶ published
  ▲         │          │           │   │
  └─────────┴──────────┴─▶ cancelled   └──▶ failed ──(retry)──▶ queued
```

`scheduled` / `published` are only set from a real YouTube API response.

## 4. Error handling strategy (P3+)

| Failure                          | Handling                                                  |
|----------------------------------|-----------------------------------------------------------|
| Network drop mid‑upload          | Keep resumable session URI in DB, resume from last byte   |
| HTTP 500/502/503/504             | Exponential backoff with jitter, up to N attempts         |
| `quotaExceeded` / `uploadLimitExceeded` | Mark `failed` with kind `quota`, pause queue until quota reset (midnight Pacific) |
| 401 / revoked token              | Mark channel disconnected, pause queue, prompt reconnect  |
| File missing / changed           | Mark `failed` kind `file`, no auto‑retry                  |
| App restart                      | Jobs reload from job store; `uploading` rows resume        |

## 5. Phases

| Phase | Scope | Status |
|-------|-------|--------|
| **1** | Project skeleton, SQLite models, folder scanning + ffprobe, video library UI, metadata editor, dashboard stats, Windows scripts, tests | **Done** |
| **2** | Video management: grid/list, search + sort, multi‑select, bulk edit (tags, description, fields, individual titles), metadata templates, default language, custom thumbnails with YouTube validation, preview frames, save indicators, additive DB migration | **Done** |
| **3** | Calendar (month/week/day, drag‑and‑drop), per‑video schedule with timezone, bulk scheduling with preview, scheduling queue with reorder/edit/remove | **Done** |
| **4** | Google OAuth 2.0 (PKCE, loopback), DPAPI‑encrypted token, channel page; upload worker thread with resumable `videos.insert` (`publishAt`), `thumbnails.set`, progress, retry/backoff, resume after restart, quota/auth pause, cancel | **Done** |
| **5** | Background engine (APScheduler): auto‑upload (ASAP or N h before publish), auto‑retry (network backoff, quota/auth resume), overdue detection, folder autopilot (template + next free slot), YouTube status sync, UI‑editable settings + activity log | **Done** |
| **8** | Home page (default route `/`; scheduler dashboard moved to `/dashboard`) and File Renamer (`/renamer`, `app/services/renamer.py`, `app/api/renamer.py`): sequential names with kept extensions, no‑overwrite writes (`.partial` + exclusive finalise), copy by default / move only when chosen, import into the same `videos` table as undated Ready to schedule with path + fingerprint duplicate checks | **Done** |

## 9. Phase 5 engine notes

* `services/engine.py` uses APScheduler's `BackgroundScheduler` with three interval jobs.
  The jobs are stateless ticks: all state is in SQLite, so no job store is needed and
  nothing is lost on restart.
  * `tick` (60 s): flags overdue items, auto-retries, starts uploads.
  * `folders` (N min): autopilot.
  * `sync` (15 min): `videos.list` status for scheduled videos past their publish time, 1 quota unit per 50 videos.
* Engine options live in the `app_settings` table (`EngineSettings`). Autopilot rules are columns on `scan_folders`.
* Autopilot only picks up videos created after it was enabled (`auto_since`) whose `file_mtime`
  is at least 2 minutes old. Slots are on the folder's rhythm (time of day + interval), after its
  last active slot, skipping minutes already taken by any video.
* Each job takes a non-blocking lock, so a manual *Run now* never overlaps a timer run.

## 8. Phase 4 upload notes

* `services/uploader.py` runs one daemon thread fed by an in‑memory queue. It's rebuilt at
  startup from rows with `status='uploading'`, so interrupted uploads resume.
* Each upload is a real resumable `videos.insert` from google-api-python-client.
  `upload_session_uri` is saved as soon as YouTube issues it, and `bytes_uploaded` about every 0.5 s.
  To resume, the request gets the saved URI and is put into its error state, so the library
  asks YouTube for the committed byte range (`Content-Range: bytes */size`) and continues from there.
* Error classes, stored in `last_error_kind`:
  * `network` (OSError/httplib2; retried with exponential backoff, session kept)
  * 5xx/429 (retried)
  * `quota` (pauses the worker until midnight Pacific)
  * `auth` (401; pauses the worker until reconnect)
  * `invalid` (other 4xx; no retry)
  * `file` (missing or changed since scan)
  * `schedule` (publish time already passed)
  * `thumbnail` (a warning on a successful upload)
* A half-finished session carries the metadata it started with. Any metadata or schedule
  edit discards it, so YouTube always receives current data.
* Tests swap only the HTTP transport (`FakeHttp`). The real client library still runs the
  resumable protocol, so chunk ranges, status queries and error states are all exercised.
| **6** | Edits to uploaded videos pushed to YouTube (`videos.update`, `thumbnails.set`, reschedule and cancel `publishAt`), committed locally only if YouTube accepts; one-click `start.ps1` / `stop.ps1`, `autostart.ps1`, windowless file logging; status sync covers all scheduled videos | **Done** |
| **7** | Final testing: 74 backend tests; browser pass over all pages; real-channel checks: private upload, engine-driven scheduled upload (publishAt verified), delete detection, title edit, schedule, cancel | **Done** |

## 7. Phase 3 scheduling notes

* A schedule is `videos.publish_at` (UTC) plus `videos.schedule_timezone` (the IANA zone
  it was entered in). Scheduling sets the status to `queued`. Cancelling clears both
  fields and sets the status back to `ready`. `scheduled` still means "accepted by YouTube".
* The browser sends a local date, time and timezone. The backend converts them with
  `zoneinfo` and rejects times a DST change skips. Bulk series are spaced in local
  wall-clock time, so "daily 18:00" stays 18:00 across DST.
* Rules: at least 10 minutes and at most 2 years ahead. Two queued, uploading or
  scheduled videos can't share the same minute. A video holds one schedule (it's a column).
  Missing files and videos already on YouTube can't be (re)scheduled here.
* Endpoints: `PUT/DELETE /api/videos/{id}/schedule`, `POST /api/schedule/bulk`
  (`preview: true` returns the plan with per-video errors and saves nothing; saving is
  all-or-nothing), `POST /api/schedule/reorder` (hands the same set of slots out in a new order).

## 6. Phase 2 design notes

* **Bulk edits are all‑or‑nothing.** `POST /api/videos/bulk` and
  `POST /api/templates/{id}/apply` share `run_bulk()`: every video is changed and
  validated in one transaction; if any video fails (e.g. a title would exceed 100
  characters), the transaction is rolled back and the response lists each failing video.
* **Templates store only what they change.** A `NULL` field means "leave the video's
  value alone". Title patterns support `{title}`, `{filename}` and `{n}`.
  Descriptions can append, prepend or replace; tags can add or replace.
* **Thumbnails.** Uploaded files are checked with Pillow, not by extension. Rejected:
  anything that isn't JPG/PNG/GIF, larger than 2 MB, narrower than 640 px, or corrupt.
  Accepted with a warning: not 16:9, below 1280×720. Files are stored as
  `<data_dir>/thumbnails/<video_id>-<random>.<ext>`. The random part also versions the
  URL, so browsers can cache it forever. Replacing or removing a thumbnail deletes the old file.
* **Preview frames.** If there is no custom thumbnail, the UI shows a 480 px frame that
  ffmpeg grabs at 25% of the video (max 60 s in). It is cached in `<data_dir>/frames`,
  keyed by video id and file mtime, with at most two ffmpeg processes at once. The frame
  is a local preview only and is never uploaded.
* **Schema migration.** `migrate_add_missing_columns()` runs at startup and adds any
  model column that is missing from an older database file. It only adds columns, so
  databases from Phase 1 upgrade in place with their data intact.

### Phase 2 endpoints

| Method | Path | Purpose |
|--------|------|---------|
| POST | `/api/videos/bulk` | Bulk edit (tags add/replace/remove, description append/prepend/replace, fields, per‑video titles, status) |
| PUT / DELETE / GET | `/api/videos/{id}/thumbnail` | Upload (multipart `file`), remove, serve custom thumbnail |
| GET | `/api/videos/{id}/frame` | Auto preview frame |
| GET / POST | `/api/templates` | List / create templates |
| PUT / DELETE | `/api/templates/{id}` | Update / delete |
| POST | `/api/templates/{id}/apply` | Apply to `{ids: [...]}` |
