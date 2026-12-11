# Architecture Notes

## Accuracy warning

No source repository was attached when this document was created. The diagrams below describe the intended logical flow, not a verified implementation. Confirm actual modules, framework, database and process boundaries from the source code.

## 1. Intended logical components

- Browser frontend: Home Page, Scheduler, Calendar/Queue, Metadata/Thumbnail Manager, File Renamer.
- Backend API: validation, file registration, metadata persistence, queue management, upload orchestration.
- Persistent database: video records, metadata, publishing dates, statuses, YouTube IDs, attempts and error history.
- File storage: local video and thumbnail paths.
- Background processor: selects one eligible video per day, prioritizes failures, calls the upload service.
- YouTube integration: Google OAuth and YouTube Data API.

## 2. High-level component diagram

```mermaid
flowchart TD
    U[User in Browser] --> FE[Frontend UI]
    FE --> API[Backend API]
    API --> DB[(Persistent Database)]
    API --> FS[Local Video / Thumbnail Files]
    W[Background Daily Processor] --> DB
    W --> UP[YouTube Upload Service]
    UP --> YT[YouTube Data API]
    YT --> UP
    UP --> DB
```

## 3. Intended file-import flow

```mermaid
flowchart TD
    A[Select or scan video files] --> B[Show file list and rename preview]
    B --> C[Rename files safely]
    C --> D[Add to existing Scheduler]
    D --> E[Validate duplicate import and schedule rules]
    E -->|Valid| F[Create video records as READY TO SCHEDULE]
    E -->|Conflict| G[Show error; preserve files and user data]
```

## 4. Intended daily processing flow

```mermaid
flowchart TD
    A[Daily processor wakes] --> B{Already processed today?}
    B -->|Yes| Z[Stop for today]
    B -->|No| C[Find eligible FAILED video]
    C -->|Found| D[Retry oldest eligible failure]
    C -->|None| E[Find next READY TO SCHEDULE video]
    E -->|None| Z
    E -->|Found| F[Process ready video]
    D --> G[Validate saved publication date]
    F --> G
    G -->|Past date or conflict| H[Flag for manual review]
    G -->|Valid| I[Upload using saved metadata]
    I --> J[Set YouTube publishAt to saved date at 19:30 Asia/Kolkata]
    J --> K[Persist result, status and YouTube video ID]
```

The implementation must handle API failures and ensure one attempt per day, no duplicate uploads, and persistent recovery after restart.

## 5. Data model — conceptual only

Do not create or migrate tables based only on this conceptual list. Inspect the real schema first.

A video record may need fields representing:
- Internal video ID.
- Original filename and current filename.
- Local file path.
- Title, description, tags and thumbnail path.
- Publishing date.
- Publishing timezone/time policy (fixed 19:30 Asia/Kolkata).
- Status (for example READY TO SCHEDULE, FAILED, SCHEDULED, UPLOADING, REVIEW REQUIRED).
- YouTube video ID.
- Created/updated timestamps.
- Last attempt timestamp and attempt count.
- Last error and processing history.

A robust implementation may also require a daily processing ledger/job table and database-level constraints for uniqueness and idempotency. Verify what already exists before proposing schema changes.

## 6. Questions the code audit must answer

- What frontend framework and routing library are actually used?
- What backend framework and API server are actually used?
- What database and migration system are actually used?
- Where are video files and thumbnails stored?
- How does the background processor start and stop?
- Does it run when the browser is closed?
- How is the daily attempt count persisted?
- How are concurrent jobs prevented?
- How are time zones converted for YouTube's scheduled publication timestamp?
- How are OAuth tokens refreshed and stored securely?
- What happens after a partial upload or process crash?
