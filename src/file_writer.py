import logging
import re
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

    # Extract Korean app name from the README
    readme = files.get('README.md', '')
    app_name_ko = package_name
    for line in readme.splitlines():
        if line.startswith('# '):
            m = re.search(r'\(([^)]+)\)', line)
            if m:
                app_name_ko = m.group(1)
            break

    # Fallback: generate scaffold from templates
    if not flutter_ok:
        logger.info("템플릿 스캐폴드로 Flutter 프로젝트 구조 생성 중...")
        generate_scaffold(app_path, package_name, app_name_ko)

    # Always ensure strings.xml has app_name (flutter create may omit it)
    strings_xml = app_path / "android" / "app" / "src" / "main" / "res" / "values" / "strings.xml"
    strings_xml.parent.mkdir(parents=True, exist_ok=True)
    strings_xml.write_text(
        f'<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <string name="app_name">{app_name_ko}</string>\n</resources>\n',
        encoding='utf-8',
    )

    # Overlay the AI-generated files (overwrite scaffold defaults)
    for relative_path, content in files.items():
        target = app_path / relative_path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding='utf-8')

    # Build the APK if Flutter is available
    if Path(_FLUTTER_BIN).exists():
        try:
            logger.info("flutter pub get 실행 중...")
            result = subprocess.run(
                [_FLUTTER_BIN, 'pub', 'get'],
                cwd=str(app_path),
                capture_output=True, text=True, timeout=300, encoding='utf-8',
            )
            if result.returncode != 0:
                logger.warning(f"flutter pub get 실패: {result.stderr[:300]}")
            else:
                logger.info("flutter build apk --debug 실행 중...")
                result = subprocess.run(
                    [_FLUTTER_BIN, 'build', 'apk', '--debug'],
                    cwd=str(app_path),
                    capture_output=True, text=True, timeout=600, encoding='utf-8',
                )
                if result.returncode == 0:
                    logger.info("APK 빌드 완료")
                else:
                    logger.warning(f"APK 빌드 실패: {result.stderr[-500:]}")
        except Exception as e:
            logger.warning(f"APK 빌드 중 오류: {e}")

    return str(app_path)
