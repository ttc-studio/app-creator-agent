import subprocess
import sys
import os
from config import DAILY_RUN_TIME, BASE_DIR

TASK_NAME = "DailyAndroidAppCreator"
BAT_PATH = os.path.join(BASE_DIR, "run_agent.bat")


def register_task() -> None:
    # Remove existing task if present
    subprocess.run(
        ["schtasks", "/Delete", "/TN", TASK_NAME, "/F"],
        capture_output=True,
    )

    result = subprocess.run(
        [
            "schtasks", "/Create",
            "/TN", TASK_NAME,
            "/TR", f'"{BAT_PATH}"',
            "/SC", "DAILY",
            "/ST", DAILY_RUN_TIME,
            "/F",
        ],
        capture_output=True,
        text=True,
    )

    if result.returncode == 0:
        print(f"Task '{TASK_NAME}' registered successfully.")
        print(f"  Schedule: daily at {DAILY_RUN_TIME}")
        print(f"  Runs: {BAT_PATH}")
    else:
        print("Failed to register task.")
        print(result.stderr)
        sys.exit(1)


if __name__ == "__main__":
    register_task()
