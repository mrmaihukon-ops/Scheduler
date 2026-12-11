"""Start the API on 127.0.0.1 only – the backend reads local files and must not be exposed on the network.

When started without a console (pythonw.exe, e.g. by start.ps1 / Windows autostart), all
output goes to backend/data/logs/backend.log (rotated at ~5 MB).
"""

import sys
from pathlib import Path

import uvicorn

from app.config import get_settings


def _log_to_file_if_windowless() -> None:
    if sys.stdout is not None and sys.stderr is not None:
        return
    log_dir = get_settings().resolved_data_dir / "logs"
    log_dir.mkdir(parents=True, exist_ok=True)
    log = log_dir / "backend.log"
    if log.exists() and log.stat().st_size > 5 * 1024 * 1024:
        Path(str(log) + ".1").unlink(missing_ok=True)
        log.rename(str(log) + ".1")
    stream = open(log, "a", encoding="utf-8", buffering=1)  # noqa: SIM115 – lives for the whole process
    sys.stdout = sys.stderr = stream


if __name__ == "__main__":
    _log_to_file_if_windowless()
    uvicorn.run("app.main:app", host="127.0.0.1", port=get_settings().port, reload="--reload" in sys.argv)
