# Development Rules for Future AI Coding Assistants

You are continuing an existing application. You are not starting a fresh project.

## 1. Before editing

- Read all files in the `docs` handover pack.
- Inspect the actual repository and identify the real technology stack.
- Compare documentation with implementation.
- Report discrepancies, unknowns and risks before making changes.
- Ask for clarification only when a decision genuinely cannot be inferred from documented requirements.

## 2. Preserve existing work

- Do not rebuild working features unnecessarily.
- Do not replace the existing architecture merely because you prefer another stack.
- Do not create a second scheduler, database, upload engine or OAuth flow.
- Do not delete user data, queue records, metadata, thumbnails, tokens or configuration.
- Do not remove existing features without explicit permission.
- Keep changes focused on the requested task.

## 3. Preserve product rules

- User-provided title, description, tags and thumbnail must remain unchanged.
- Publishing date must not be automatically generated or silently changed.
- One video per publishing date.
- Publishing time is locked to 7:30 PM Asia/Kolkata.
- Failed videos have priority over ready videos.
- Process at most one video per day by default.
- A failed retry must not be repeated multiple times on the same day.
- Do not re-upload a video already successfully scheduled.
- Past publication dates require manual review, not immediate publishing.
- Do not bypass YouTube quotas or channel restrictions.

## 4. Database and migrations

- Inspect the current schema before changing it.
- Use the existing migration approach.
- Back up or provide a safe migration/rollback plan before destructive schema changes.
- Preserve existing rows and file references.
- Enforce critical rules on the backend/database, not only in the UI.
- Consider concurrency, idempotency and restart recovery.

## 5. Security

- Never print, expose, commit or include secrets in documentation.
- Redact OAuth tokens, API keys, passwords, cookies and authorization headers from logs.
- Do not weaken authentication or authorization to make tests pass.
- Do not include private credentials in handover ZIPs.

## 6. Testing

After each focused change:
- Run relevant automated tests.
- Add tests for new validation and queue behaviour.
- Verify duplicate-date rejection.
- Verify 7:30 PM Asia/Kolkata conversion.
- Verify failed-first queue ordering.
- Verify daily processing cap across restart.
- Verify no duplicate upload after retry/restart.
- Verify exact metadata preservation.
- Verify that File Renamer import does not upload immediately.
- Report tests run, tests not run and remaining risks honestly.

## 7. Completion report

For every task, report:
- What changed.
- Files changed.
- Database migrations made.
- Tests executed and results.
- Any manual configuration needed.
- Known limitations or follow-up work.

Do not claim success merely because code was written. Confirm behaviour with tests or clearly label it unverified.
