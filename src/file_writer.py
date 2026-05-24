import logging
import subprocess
from pathlib import Path
from config import APPS_DIR
from src.flutter_scaffold import generate_scaffold

logger = logging.getLogger(__name__)

_FLUTTER_BIN = r"C:\flutter\flutter\bin\flutter.bat"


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
    package_name = folder_name.replace('-', '_')

    # Try flutter create first (cleanest result)
    flutter_ok = False
    if Path(_FLUTTER_BIN).exists():
        try:
            result = subprocess.run(
                [_FLUTTER_BIN, 'create', '--project-name', package_name,
                 '--org', 'com.appcreator', '--platforms', 'android', '.'],
                cwd=str(app_path),
                capture_output=True, text=True, timeout=120, encoding='utf-8',
            )
            if result.returncode == 0:
                flutter_ok = True
                logger.info("flutter create 완료")
            else:
                logger.warning(f"flutter create 실패: {result.stderr[:200]}")
        except Exception as e:
            logger.warning(f"flutter create 실행 오류: {e}")

    # Fallback: generate scaffold from templates
    if not flutter_ok:
        logger.info("템플릿 스캐폴드로 Flutter 프로젝트 구조 생성 중...")
        # Extract Korean app name from the README if available, default to package_name
        readme = files.get('README.md', '')
        app_name_ko = package_name
        for line in readme.splitlines():
            if line.startswith('# '):
                # e.g. "# Instant Memo (순간 메모)" → extract Korean part
                import re
                m = re.search(r'\(([^)]+)\)', line)
                if m:
                    app_name_ko = m.group(1)
                break
        generate_scaffold(app_path, package_name, app_name_ko)

    # Overlay the AI-generated files (overwrite scaffold defaults)
    for relative_path, content in files.items():
        target = app_path / relative_path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding='utf-8')

    return str(app_path)
