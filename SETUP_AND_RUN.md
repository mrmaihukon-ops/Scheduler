# Setup and Run Guide

## Important

The exact commands cannot be safely specified until the real repository is inspected. The stack previously proposed was React/Tailwind + FastAPI + SQLite + APScheduler, but this is not confirmed. Do not blindly run commands from this document; derive them from the actual manifests and project scripts.

## 1. Inspect repository first

Identify:
- `README` files.
- Frontend package manifest and lockfile (if any).
- Backend dependency manifest (`requirements.txt`, `pyproject.toml`, etc., if present).
- Environment example files.
- Database configuration and migrations.
- Development and production run scripts.
- Test commands.
- Docker/compose files, if any.

## 2. Safe setup checklist

1. Clone/copy the project into a trusted local folder.
2. Read the existing README and development instructions.
3. Install the exact dependencies declared by the repository.
4. Create local environment configuration from an example template if one exists.
5. Add Google OAuth credentials locally using the documented configuration path.
6. Initialize or migrate the database using the project's existing migration mechanism.
7. Start the backend using the project's documented command.
8. Start the frontend using the project's documented command.
9. Verify that the background processor starts exactly once.
10. Run automated tests and a safe, non-publishing smoke test.

## 3. Google OAuth and secrets

- Never paste OAuth client secrets or access/refresh tokens into chat.
- Never commit credentials to Git.
- Keep local secrets in the project's intended ignored configuration location.
- Verify `.gitignore` covers secret files and local token stores.
- Request only the OAuth scopes actually needed.
- Do not delete or overwrite existing token files without understanding the consequences.

## 4. Before testing YouTube uploads

Use a controlled test plan. Confirm the target channel, metadata, thumbnail, publishing date and 7:30 PM IST time before any real upload. Do not run tests that publish unintended videos.

## 5. Troubleshooting

For any failure, capture:
- Exact error message with secrets redacted.
- Relevant application log excerpt.
- Which action triggered it.
- Whether the database record changed.
- Whether a YouTube video ID was created.

Never share credentials, authorization headers, cookies, tokens or private account information in diagnostic logs.
