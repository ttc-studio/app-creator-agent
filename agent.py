import sys
import logging
from datetime import datetime
from pathlib import Path

from config import LOGS_DIR, REPORTS_DIR
from src.history_manager import load_history, save_history, add_app
from src.topic_selector import select_topic
from src.code_generator import generate_app_code
from src.validator import validate_dart_code
from src.file_writer import write_app_files
from src.report_generator import generate_report


def setup_logger(date_str: str) -> logging.Logger:
    Path(LOGS_DIR).mkdir(parents=True, exist_ok=True)
    log_path = Path(LOGS_DIR) / f"{date_str}.log"

    logger = logging.getLogger('agent')
    logger.setLevel(logging.INFO)

    formatter = logging.Formatter('%(asctime)s [%(levelname)s] %(message)s')

    fh = logging.FileHandler(log_path, encoding='utf-8')
    fh.setFormatter(formatter)
    logger.addHandler(fh)

    sh = logging.StreamHandler(sys.stdout)
    sh.setFormatter(formatter)
    if hasattr(sh.stream, 'reconfigure'):
        sh.stream.reconfigure(encoding='utf-8')
    logger.addHandler(sh)

    return logger


def write_failure_report(date_str: str, error: str) -> None:
    Path(REPORTS_DIR).mkdir(parents=True, exist_ok=True)
    report_path = Path(REPORTS_DIR) / f"{date_str}-report.md"
    report_path.write_text(
        f"# Daily App Report — {date_str}\n\n## 상태: 실패\n\n**오류:**\n```\n{error}\n```\n",
        encoding='utf-8',
    )


def _validate_and_maybe_retry(files: dict, topic_info: dict, log) -> dict:
    """main.dart 검증 후 실패 시 1회 재생성. 재시도도 실패하면 경고 후 원본 반환."""
    main_dart = files.get('lib/main.dart', '')
    is_valid, errors = validate_dart_code(main_dart)

    if is_valid:
        return files

    log(f"코드 검증 실패 ({len(errors)}개 오류): {'; '.join(errors)}")
    log("main.dart 재생성 시도...")

    retry_files = generate_app_code(topic_info)
    retry_dart = retry_files.get('lib/main.dart', '')
    is_valid_retry, retry_errors = validate_dart_code(retry_dart)

    if is_valid_retry:
        log("재생성 성공 — 검증 통과")
        return retry_files

    log(f"경고: 재생성 후에도 검증 실패: {'; '.join(retry_errors)}. 원본 코드 사용.")
    return files


def main() -> None:
    date_str = datetime.now().strftime('%Y-%m-%d')
    logger = setup_logger(date_str)
    timeline: list[str] = []

    def log(msg: str) -> None:
        logger.info(msg)
        timeline.append(f"{datetime.now().strftime('%H:%M:%S')} {msg}")

    try:
        log('에이전트 시작')

        log('이력 로드 중...')
        history = load_history()
        log(f"기존 앱 수: {len(history['generated_apps'])}개")

        log('주제 선정 중 (Gemini)...')
        topic_info = select_topic(history)
        log(f"선정된 주제: {topic_info['topic_en']} ({topic_info['topic_ko']}) [{topic_info['category']}]")

        log('Flutter 코드 생성 중 (Claude)...')
        files = generate_app_code(topic_info)
        log(f"생성된 파일 수: {len(files)}개")

        log('코드 검증 중...')
        files = _validate_and_maybe_retry(files, topic_info, log)

        log('파일 저장 중...')
        app_folder = write_app_files(date_str, topic_info['folder_name'], files)
        log(f"저장 경로: {app_folder}")

        log('이력 업데이트 중...')
        app_record = {
            'date': date_str,
            'folder': app_folder,
            'topic_en': topic_info['topic_en'],
            'topic_ko': topic_info['topic_ko'],
            'category': topic_info['category'],
            'description': topic_info['description'],
        }
        history = add_app(history, app_record)
        save_history(history)

        log('보고서 생성 중...')
        generate_report(date_str, topic_info, app_folder, timeline, history)

        log('완료!')

    except Exception as e:
        logger.exception('에이전트 실행 실패')
        write_failure_report(date_str, str(e))
        sys.exit(1)


if __name__ == '__main__':
    main()
