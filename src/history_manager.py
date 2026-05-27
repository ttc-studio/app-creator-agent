import json
import os
from config import HISTORY_FILE


def load_history() -> dict:
    if not os.path.exists(HISTORY_FILE):
        return {"generated_apps": []}
    with open(HISTORY_FILE, "r", encoding="utf-8") as f:
        return json.load(f)


def save_history(history: dict) -> None:
    with open(HISTORY_FILE, "w", encoding="utf-8") as f:
        json.dump(history, f, ensure_ascii=False, indent=2)


def add_app(history: dict, app_info: dict) -> dict:
    history["generated_apps"].append(app_info)
    return history


def get_recent_categories(history: dict, n: int = 3) -> list[str]:
    apps = history.get("generated_apps", [])
    return [app["category"] for app in apps[-n:]]
