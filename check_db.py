import sqlite3
import json

conn = sqlite3.connect('backend/data/scheduler.db')
cursor = conn.cursor()

print('--- VIDEOS ---')
cursor.execute("SELECT id, title, status, last_error_kind, last_error, upload_session_uri, bytes_uploaded, size_bytes FROM videos WHERE status IN ('uploading', 'failed', 'queued')")
rows = cursor.fetchall()
for r in rows:
    print(r)

print('\n--- APP SETTINGS ---')
cursor.execute('SELECT key, value FROM app_settings')
for r in cursor.fetchall():
    print(r)

print('\n--- DAILY RUNS ---')
cursor.execute('SELECT * FROM daily_runs ORDER BY id DESC LIMIT 10')
for r in cursor.fetchall():
    print(r)
