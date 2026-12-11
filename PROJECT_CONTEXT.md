# Project Context

## 1. Project identity

**Project name:** YouTube Scheduler (working name)  
**Type:** Browser-based web application, intended for local use on a Windows computer through a browser such as Chrome.  
**Primary purpose:** Manage a collection of prepared video files and upload/schedule them to a YouTube channel using user-provided metadata and publication dates.

The project is being developed with Claude Code. The owner wants to save time by automating repetitive scheduling and upload operations while retaining control over video metadata and publication dates.

## 2. Core user workflow

1. Scan or select video files from folders.
2. Add/manage each video's metadata and thumbnail.
3. Assign each video a publication date.
4. The publishing time is fixed at **7:30 PM India Standard Time (Asia/Kolkata)**.
5. Save videos into the app's queue without immediately uploading them.
6. The background processing engine handles eligible videos according to the daily queue rules.
7. The app tracks statuses, upload outcomes, errors, and YouTube video IDs.

The exact implementation of these steps must be confirmed from the repository.

## 3. Metadata ownership

The user manually supplies the exact:
- Title
- Description
- Tags
- Thumbnail

The app must preserve these values and send them to YouTube unchanged. It must not use AI to invent, rewrite, optimize, or silently modify the metadata.

## 4. Intended user-facing modules

- Home page / main navigation.
- Existing Video Scheduler.
- Folder/file scanner.
- Metadata and thumbnail manager.
- Calendar and scheduling queue.
- Upload progress/status views.
- File Renamer module (requested as a separate feature).

The Home Page and File Renamer were requested after the original scheduler phases. Their current implementation status is unknown until the source code is inspected.

## 5. Previously proposed technology stack — NOT VERIFIED

The following stack was suggested during planning, but must not be treated as confirmed:
- Frontend: React and Tailwind CSS.
- Backend: Python and FastAPI.
- Database: SQLite.
- Background scheduling: APScheduler or an equivalent worker.
- YouTube integration: YouTube Data API v3.
- Authentication: Google OAuth 2.0.

The next developer must inspect package manifests, requirements files, imports, configuration, and source code to identify the actual stack and versions.

## 6. Original development phases — user-reported status

The user previously reported that all seven phases were complete:
1. Dashboard and Folder Scanner.
2. Metadata and Thumbnail Manager.
3. Calendar and Scheduling Queue.
4. Google OAuth and YouTube API.
5. Automatic Video Upload Engine.
6. Background Scheduling Engine.
7. Testing and Final Polish.

This is a user-reported milestone, not an independently verified code audit. See `FEATURES_AND_STATUS.md`.

## 7. Important distinctions

- **Processing/upload date:** The day the app attempts to send a local video to YouTube.
- **Publication date/time:** The future date/time at which YouTube should make the video public.

The daily processor limit applies to processing attempts, not to changing the video's preselected publication date. The app must not generate a new publication date to fill a daily slot.

## 8. External services and credentials

The project is expected to integrate with a YouTube channel through Google OAuth and YouTube Data API. Exact credential storage paths and configuration names must be discovered from the code.

Never commit or share:
- Google OAuth client secrets.
- Access or refresh tokens.
- API keys.
- `.env` files containing secrets.
- Passwords or private account data.
