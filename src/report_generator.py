from pathlib import Path
from config import REPORTS_DIR


def generate_report(
    date_str: str,
    topic_info: dict,
    app_folder: str,
    timeline: list[str],
    history: dict,
) -> None:
    Path(REPORTS_DIR).mkdir(parents=True, exist_ok=True)
    report_path = Path(REPORTS_DIR) / f"{date_str}-report.md"

    total_apps = len(history.get("generated_apps", []))
    features = "\n".join(f"- {f}" for f in topic_info.get("key_features", []))
    timeline_log = "\n".join(f"- {entry}" for entry in timeline)

    content = f"""# Daily App Report — {date_str}

## 생성된 앱

| 항목 | 내용 |
|------|------|
| **앱 이름 (EN)** | {topic_info['topic_en']} |
| **앱 이름 (KO)** | {topic_info['topic_ko']} |
| **카테고리** | {topic_info['category']} |
| **설명** | {topic_info['description']} |
| **폴더** | `{app_folder}` |

## 주요 기능

{features}

## 빌드 명령어

```bash
cd {app_folder}
flutter pub get
flutter build apk --debug
```

## 실행 타임라인

{timeline_log}

## 누적 통계

- 총 생성 앱 수: **{total_apps}개**
"""

    report_path.write_text(content, encoding="utf-8")
