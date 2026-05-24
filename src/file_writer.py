import logging
import subprocess
from pathlib import Path
from config import APPS_DIR

logger = logging.getLogger(__name__)


def write_app_files(date_str: str, folder_name: str, files: dict[str, str]) -> str:
    base_name = f"{date_str}-{folder_name}"
    app_path = Path(APPS_DIR) / base_name

    if app_path.exists():
        suffix = 2
        while True:
            candidate = Path(APPS_DIR) / f"{base_name}-{suffix}"
            if not candidate.exists():
                app_path = candidate
                break
            suffix += 1

    app_path.mkdir(parents=True, exist_ok=True)

    # Scaffold complete Flutter project so Gradle/Android structure exists
    package_name = folder_name.replace('-', '_')
    try:
        result = subprocess.run(
            [
                'flutter', 'create',
                '--project-name', package_name,
                '--org', 'com.appcreator',
                '--platforms', 'android',
                '.',
            ],
            cwd=str(app_path),
            capture_output=True,
            text=True,
            timeout=120,
            encoding='utf-8',
        )
        if result.returncode != 0:
            logger.warning(f"flutter create 실패 (계속 진행): {result.stderr[:300]}")
        else:
            logger.info("flutter create 완료")
    except FileNotFoundError:
        logger.warning("flutter 명령어를 찾을 수 없음 — 생성된 파일만 저장합니다")
    except subprocess.TimeoutExpired:
        logger.warning("flutter create 타임아웃 — 생성된 파일만 저장합니다")

    # Overlay AI-generated files (overwrite flutter create defaults)
    for relative_path, content in files.items():
        target = app_path / relative_path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding='utf-8')

    return str(app_path)
