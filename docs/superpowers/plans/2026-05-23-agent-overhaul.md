# Agent Overhaul Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Gemini 코드 생성을 Claude CLI subprocess로 교체하고, Dart 코드 검증기·Gemini 재시도 로직·프로젝트 README를 추가한다.

**Architecture:** `code_generator.py`에서 google-genai 클라이언트를 제거하고 `subprocess.run(['claude', '--print', '--model', ...])` 으로 교체. 새 `validator.py`가 생성된 main.dart에 정규식 검사를 수행. `topic_selector.py`에 지수 백오프 재시도 추가.

**Tech Stack:** Python 3.11, subprocess, google-genai (topic 전용), Claude Code CLI (`claude`), pytest

---

## 파일 맵

| 파일 | 변경 유형 | 책임 |
|---|---|---|
| `src/validator.py` | 신규 | Dart 코드 정적 검증 |
| `src/code_generator.py` | 수정 | Gemini → Claude CLI subprocess |
| `src/topic_selector.py` | 수정 | Gemini 재시도 로직 |
| `agent.py` | 수정 | validator 통합 |
| `config.py` | 수정 | CLAUDE_MODEL 추가, CODE_MODEL 제거 |
| `requirements.txt` | 수정 | pytest 추가 |
| `README.md` | 신규 | 프로젝트 루트 문서 |
| `tests/__init__.py` | 신규 | 테스트 패키지 |
| `tests/test_validator.py` | 신규 | validator 단위 테스트 |
| `tests/test_topic_selector.py` | 신규 | retry 로직 단위 테스트 |
| `tests/test_code_generator.py` | 신규 | subprocess mock 테스트 |

---

## Task 1: 테스트 인프라 구성

**Files:**
- Create: `tests/__init__.py`
- Modify: `requirements.txt`

- [ ] **Step 1: pytest를 requirements.txt에 추가**

`requirements.txt`를 다음으로 교체:
```
google-genai>=1.0.0
python-dotenv>=1.0.0
pytest>=8.0.0
```

- [ ] **Step 2: tests 디렉토리 생성**

```bash
mkdir tests
echo "" > tests/__init__.py
```

- [ ] **Step 3: pytest 설치 확인**

```bash
pip install -r requirements.txt
pytest --version
```

Expected: `pytest 8.x.x` 출력

- [ ] **Step 4: Commit**

```bash
git add requirements.txt tests/__init__.py
git commit -m "chore: add pytest to test infrastructure"
```

---

## Task 2: `src/validator.py` 구현 (TDD)

**Files:**
- Create: `src/validator.py`
- Create: `tests/test_validator.py`

- [ ] **Step 1: 실패하는 테스트 작성**

`tests/test_validator.py`:
```python
import pytest
from src.validator import validate_dart_code, strip_code_fences


class TestValidateDartCode:
    def test_valid_code_passes(self):
        code = "import 'package:flutter/material.dart';\n" * 15
        code += "void main() { runApp(const MyApp()); }\n" * 5
        # 200줄 이상 만들기
        code = code * 10
        is_valid, errors = validate_dart_code(code)
        assert is_valid is True
        assert errors == []

    def test_detects_placeholder_korean(self):
        code = "\n".join(["line"] * 250) + "\n구현 예정\n"
        is_valid, errors = validate_dart_code(code)
        assert is_valid is False
        assert any("구현 예정" in e for e in errors)

    def test_detects_todo(self):
        code = "\n".join(["line"] * 250) + "\n// TODO: 나중에 구현\n"
        is_valid, errors = validate_dart_code(code)
        assert is_valid is False
        assert any("TODO" in e for e in errors)

    def test_detects_empty_onpressed(self):
        code = "\n".join(["line"] * 250) + "\nonPressed: () {}\n"
        is_valid, errors = validate_dart_code(code)
        assert is_valid is False
        assert any("onPressed" in e for e in errors)

    def test_detects_short_code(self):
        code = "\n".join(["line"] * 50)  # 50줄 — 너무 짧음
        is_valid, errors = validate_dart_code(code)
        assert is_valid is False
        assert any("짧음" in e for e in errors)

    def test_detects_code_fence(self):
        code = "\n".join(["line"] * 250) + "\n```dart\ncode\n```\n"
        is_valid, errors = validate_dart_code(code)
        assert is_valid is False
        assert any("코드블록" in e for e in errors)

    def test_multiple_errors_reported(self):
        code = "\n".join(["line"] * 50) + "\nTODO\n"  # 짧음 + TODO
        is_valid, errors = validate_dart_code(code)
        assert is_valid is False
        assert len(errors) >= 2


class TestStripCodeFences:
    def test_strips_dart_fence(self):
        code = "```dart\nimport 'package:flutter/material.dart';\n```"
        assert strip_code_fences(code) == "import 'package:flutter/material.dart';"

    def test_strips_plain_fence(self):
        code = "```\nsome code\n```"
        assert strip_code_fences(code) == "some code"

    def test_no_fence_unchanged(self):
        code = "import 'package:flutter/material.dart';"
        assert strip_code_fences(code) == code

    def test_strips_whitespace(self):
        code = "  \n```\ncode\n```\n  "
        assert strip_code_fences(code) == "code"
```

- [ ] **Step 2: 실패 확인**

```bash
pytest tests/test_validator.py -v
```

Expected: `ImportError: cannot import name 'validate_dart_code' from 'src.validator'`

- [ ] **Step 3: `src/validator.py` 구현**

```python
import re

_PLACEHOLDER_PATTERNS = [
    (r'구현\s*예정', '구현 예정'),
    (r'\bTODO\b', 'TODO'),
    (r'\bstub\b', 'stub'),
    (r'\bplaceholder\b', 'placeholder'),
    (r'onPressed:\s*\(\)\s*\{\}', 'onPressed: () {}'),
    (r'onTap:\s*\(\)\s*\{\}', 'onTap: () {}'),
]

MIN_LINES = 200


def strip_code_fences(content: str) -> str:
    content = content.strip()
    if content.startswith('```'):
        lines = content.splitlines()
        start = 1
        end = len(lines) - 1
        while end > start and lines[end].strip().startswith('```'):
            end -= 1
        return '\n'.join(lines[start:end + 1]).strip()
    return content


def validate_dart_code(code: str) -> tuple[bool, list[str]]:
    """(통과 여부, 오류 메시지 목록) 반환"""
    errors: list[str] = []

    line_count = len(code.splitlines())
    if line_count < MIN_LINES:
        errors.append(f"코드가 너무 짧음: {line_count}줄 (최소 {MIN_LINES}줄 필요)")

    for pattern, label in _PLACEHOLDER_PATTERNS:
        if re.search(pattern, code):
            errors.append(f"Placeholder 패턴 감지: '{label}'")

    if '```' in code:
        errors.append("마크다운 코드블록 잔재 감지")

    return len(errors) == 0, errors
```

- [ ] **Step 4: 테스트 통과 확인**

```bash
pytest tests/test_validator.py -v
```

Expected: 모든 테스트 PASS

- [ ] **Step 5: Commit**

```bash
git add src/validator.py tests/test_validator.py
git commit -m "feat: add dart code validator with placeholder and length checks"
```

---

## Task 3: `config.py` 업데이트

**Files:**
- Modify: `config.py`

- [ ] **Step 1: `config.py` 수정**

`config.py`에서 `CODE_MODEL` 줄을 제거하고 `CLAUDE_MODEL`을 추가:

```python
import os
from dotenv import load_dotenv

BASE_DIR = os.path.dirname(os.path.abspath(__file__))

load_dotenv(os.path.join(BASE_DIR, '.env'))

GOOGLE_API_KEY = os.environ.get('GOOGLE_API_KEY', '')

DAILY_RUN_TIME = '10:00'

APPS_DIR = os.path.join(BASE_DIR, 'apps')
REPORTS_DIR = os.path.join(BASE_DIR, 'reports')
LOGS_DIR = os.path.join(BASE_DIR, 'logs')
HISTORY_FILE = os.path.join(BASE_DIR, 'history.json')

TOPIC_MODEL = 'gemini-2.5-flash'
CLAUDE_MODEL = os.environ.get('CLAUDE_MODEL', 'claude-sonnet-4-6')

ADMOB_APP_ID = 'ca-app-pub-3940256099942544~3347511713'
ADMOB_BANNER_AD_UNIT = 'ca-app-pub-3940256099942544/6300978111'

CATEGORY_POOL = [
    'Productivity', 'Health', 'Finance', 'Education',
    'Entertainment', 'Utility', 'Travel', 'Food', 'Fitness', 'Social'
]
```

- [ ] **Step 2: Commit**

```bash
git add config.py
git commit -m "config: replace CODE_MODEL with CLAUDE_MODEL for claude cli"
```

---

## Task 4: `src/topic_selector.py` 재시도 로직 추가 (TDD)

**Files:**
- Modify: `src/topic_selector.py`
- Create: `tests/test_topic_selector.py`

- [ ] **Step 1: 실패하는 테스트 작성**

`tests/test_topic_selector.py`:
```python
import json
import time
from unittest.mock import patch, MagicMock, call
import pytest
from google.genai import errors as genai_errors
from src.topic_selector import select_topic


def _make_valid_topic() -> dict:
    return {
        'topic_en': 'TestApp',
        'topic_ko': '테스트앱',
        'category': 'Productivity',
        'description': '테스트 앱입니다.',
        'key_features': ['기능1', '기능2'],
        'folder_name': 'test-app',
        'data_models': [],
        'screens': [
            {
                'name': 'HomeScreen',
                'title_ko': '홈',
                'description': '홈 화면',
                'ui_layout': 'ListView',
                'features': ['기능1'],
                'navigates_to': [],
            }
        ],
        'shared_prefs_keys': ['key1'],
    }


class TestSelectTopicRetry:
    def test_succeeds_on_first_try(self):
        topic = _make_valid_topic()
        mock_response = MagicMock()
        mock_response.text = json.dumps(topic)

        with patch('src.topic_selector.genai.Client') as mock_client_cls:
            mock_client = MagicMock()
            mock_client_cls.return_value = mock_client
            mock_client.models.generate_content.return_value = mock_response

            result = select_topic({'generated_apps': []})

        assert result['topic_en'] == 'TestApp'
        assert mock_client.models.generate_content.call_count == 1

    def test_retries_on_503_then_succeeds(self):
        topic = _make_valid_topic()
        mock_response = MagicMock()
        mock_response.text = json.dumps(topic)

        server_error = genai_errors.ServerError(503, {}, MagicMock())

        with patch('src.topic_selector.genai.Client') as mock_client_cls, \
             patch('time.sleep') as mock_sleep:
            mock_client = MagicMock()
            mock_client_cls.return_value = mock_client
            mock_client.models.generate_content.side_effect = [
                server_error,
                mock_response,
            ]

            result = select_topic({'generated_apps': []})

        assert result['topic_en'] == 'TestApp'
        assert mock_client.models.generate_content.call_count == 2
        mock_sleep.assert_called_once_with(5)

    def test_retries_three_times_then_raises(self):
        server_error = genai_errors.ServerError(503, {}, MagicMock())

        with patch('src.topic_selector.genai.Client') as mock_client_cls, \
             patch('time.sleep') as mock_sleep:
            mock_client = MagicMock()
            mock_client_cls.return_value = mock_client
            mock_client.models.generate_content.side_effect = server_error

            with pytest.raises(genai_errors.ServerError):
                select_topic({'generated_apps': []})

        assert mock_client.models.generate_content.call_count == 3
        assert mock_sleep.call_count == 2
        mock_sleep.assert_any_call(5)
        mock_sleep.assert_any_call(10)
```

- [ ] **Step 2: 실패 확인**

```bash
pytest tests/test_topic_selector.py -v
```

Expected: FAIL (retry 로직 없음)

- [ ] **Step 3: `src/topic_selector.py` 수정**

현재 파일의 `select_topic` 함수를 다음으로 교체 (import도 업데이트):

```python
import json
import logging
import time
from google import genai
from google.genai import errors as genai_errors
from config import GOOGLE_API_KEY, TOPIC_MODEL, CATEGORY_POOL
from src.history_manager import get_recent_categories

logger = logging.getLogger(__name__)

_MAX_RETRIES = 3
_RETRY_DELAYS = [5, 10, 20]


def select_topic(history: dict) -> dict:
    client = genai.Client(api_key=GOOGLE_API_KEY)

    existing_apps = history.get('generated_apps', [])
    recent_categories = get_recent_categories(history, n=3)

    existing_list = '\n'.join(
        f"- {app['topic_en']} ({app['category']})"
        for app in existing_apps
    ) or '없음'

    recent_cats = ', '.join(recent_categories) if recent_categories else '없음'

    prompt = f"""당신은 실생활에 유용한 안드로이드 앱을 기획하는 전문가입니다.
Flutter로 구현하기에 적합하고, 사람들이 실제로 매일 쓸 수 있는 앱을 설계합니다.
사용 가능한 카테고리: {', '.join(CATEGORY_POOL)}

기존에 생성된 앱 목록:
{existing_list}

최근 3일 카테고리: {recent_cats}

위 목록과 중복되지 않고, 최근 3일간 사용된 카테고리와 다른 앱 주제를 선정하고,
Flutter 개발자가 바로 구현할 수 있도록 상세한 앱 설계서를 JSON 형식으로 작성하세요.

다음 JSON 형식으로만 응답하세요. JSON 외의 텍스트는 절대 포함하지 마세요:
{{
  "topic_en": "앱 이름 (영어)",
  "topic_ko": "앱 이름 (한국어)",
  "category": "카테고리",
  "description": "앱 설명 (한국어, 2~3문장)",
  "key_features": ["기능1", "기능2", "기능3", "기능4"],
  "folder_name": "kebab-case-name",
  "data_models": [
    {{
      "name": "모델클래스명",
      "fields": ["fieldName: 타입 // 설명"],
      "description": "이 모델이 표현하는 것"
    }}
  ],
  "screens": [
    {{
      "name": "HomeScreen",
      "title_ko": "홈 화면 제목",
      "description": "이 화면의 역할",
      "ui_layout": "화면 레이아웃 설명 (AppBar 내용, body 구성, FAB 여부 등 구체적으로)",
      "features": ["이 화면에서 할 수 있는 기능1", "기능2"],
      "navigates_to": ["다른화면명"]
    }}
  ],
  "shared_prefs_keys": ["저장할 데이터 키1 // 설명"]
}}

screens는 반드시 2개 이상 4개 이하로 작성하고, 각 화면은 실제 동작하는 기능을 구체적으로 명시하세요."""

    last_error: Exception | None = None
    for attempt in range(_MAX_RETRIES):
        try:
            response = client.models.generate_content(model=TOPIC_MODEL, contents=prompt)
            content = response.text.strip()

            if content.startswith('```'):
                lines = content.splitlines()
                end = len(lines) - 1
                while end > 0 and lines[end].strip().startswith('```'):
                    end -= 1
                content = '\n'.join(lines[1:end + 1]).strip()

            return json.loads(content)

        except (genai_errors.ServerError, genai_errors.ClientError) as e:
            last_error = e
            if attempt < _MAX_RETRIES - 1:
                delay = _RETRY_DELAYS[attempt]
                logger.warning(
                    f"Gemini API 오류 (시도 {attempt + 1}/{_MAX_RETRIES}): {e}. "
                    f"{delay}초 후 재시도..."
                )
                time.sleep(delay)
            else:
                logger.error(f"Gemini API {_MAX_RETRIES}회 모두 실패: {e}")

    raise last_error
```

- [ ] **Step 4: 테스트 통과 확인**

```bash
pytest tests/test_topic_selector.py -v
```

Expected: 모든 테스트 PASS

- [ ] **Step 5: Commit**

```bash
git add src/topic_selector.py tests/test_topic_selector.py
git commit -m "feat: add exponential backoff retry to topic selector (3 attempts)"
```

---

## Task 5: `src/code_generator.py` — Claude CLI subprocess로 교체 (TDD)

**Files:**
- Modify: `src/code_generator.py`
- Create: `tests/test_code_generator.py`

- [ ] **Step 1: 실패하는 테스트 작성**

`tests/test_code_generator.py`:
```python
import subprocess
from unittest.mock import patch, MagicMock
import pytest
from src.code_generator import _call_claude, generate_app_code
from src.validator import strip_code_fences


def _make_mock_subprocess(stdout: str, returncode: int = 0, stderr: str = '') -> MagicMock:
    mock = MagicMock()
    mock.returncode = returncode
    mock.stdout = stdout
    mock.stderr = stderr
    return mock


class TestCallClaude:
    def test_returns_stdout_on_success(self):
        dart_code = "import 'package:flutter/material.dart';\n" * 5

        with patch('subprocess.run') as mock_run:
            mock_run.return_value = _make_mock_subprocess(dart_code)
            result = _call_claude('generate pubspec')

        assert result == dart_code.strip()

    def test_raises_on_nonzero_returncode(self):
        with patch('subprocess.run') as mock_run:
            mock_run.return_value = _make_mock_subprocess('', returncode=1, stderr='auth error')

            with pytest.raises(RuntimeError, match='Claude CLI 실패'):
                _call_claude('test prompt')

    def test_passes_prompt_via_stdin(self):
        with patch('subprocess.run') as mock_run:
            mock_run.return_value = _make_mock_subprocess('output')
            _call_claude('my prompt')

        call_kwargs = mock_run.call_args
        assert call_kwargs.kwargs.get('input') == 'my prompt' or \
               call_kwargs[1].get('input') == 'my prompt'

    def test_strips_code_fences(self):
        with patch('subprocess.run') as mock_run:
            mock_run.return_value = _make_mock_subprocess('```dart\ncode\n```')
            result = _call_claude('prompt')

        assert result == 'code'

    def test_uses_claude_print_flag(self):
        with patch('subprocess.run') as mock_run:
            mock_run.return_value = _make_mock_subprocess('output')
            _call_claude('prompt')

        cmd = mock_run.call_args[0][0]
        assert 'claude' in cmd[0]
        assert '--print' in cmd


class TestGenerateAppCode:
    def _make_topic(self) -> dict:
        return {
            'topic_en': 'TestApp',
            'topic_ko': '테스트앱',
            'category': 'Productivity',
            'description': '테스트 앱',
            'key_features': ['기능1', '기능2'],
            'folder_name': 'test-app',
            'data_models': [
                {
                    'name': 'Item',
                    'fields': ['id: String // ID'],
                    'description': '아이템',
                }
            ],
            'screens': [
                {
                    'name': 'HomeScreen',
                    'title_ko': '홈',
                    'description': '홈 화면',
                    'ui_layout': 'ListView',
                    'features': ['조회'],
                    'navigates_to': [],
                }
            ],
            'shared_prefs_keys': ['items_key // 아이템 목록'],
        }

    def test_generates_four_files(self):
        dummy_dart = "\n".join(["line"] * 300)
        dummy_yaml = "name: test_app\n"
        dummy_xml = "<manifest/>\n"
        dummy_readme = "# TestApp\n"

        with patch('src.code_generator._call_claude') as mock_call:
            mock_call.side_effect = [dummy_yaml, dummy_xml, dummy_dart, dummy_readme]
            result = generate_app_code(self._make_topic())

        assert set(result.keys()) == {
            'pubspec.yaml',
            'android/app/src/main/AndroidManifest.xml',
            'lib/main.dart',
            'README.md',
        }

    def test_call_claude_called_four_times(self):
        dummy_content = "\n".join(["line"] * 300)

        with patch('src.code_generator._call_claude') as mock_call:
            mock_call.return_value = dummy_content
            generate_app_code(self._make_topic())

        assert mock_call.call_count == 4
```

- [ ] **Step 2: 실패 확인**

```bash
pytest tests/test_code_generator.py -v
```

Expected: `ImportError: cannot import name '_call_claude'`

- [ ] **Step 3: `src/code_generator.py` 전체 교체**

```python
import subprocess
import logging
from config import CLAUDE_MODEL, ADMOB_APP_ID, ADMOB_BANNER_AD_UNIT
from src.validator import strip_code_fences

logger = logging.getLogger(__name__)

_FLUTTER_RULES = f"""절대 규칙:
1. 허용된 import만 사용:
   - package:flutter/material.dart
   - package:flutter/services.dart
   - package:google_mobile_ads/google_mobile_ads.dart
   - package:shared_preferences/shared_preferences.dart
   - dart:convert, dart:async, dart:math
2. 모든 클래스를 단일 파일 lib/main.dart 안에 정의
3. 절대 금지: '구현 예정', TODO, stub, placeholder 텍스트
4. 모든 버튼과 인터랙션은 실제로 동작해야 함
5. 모든 데이터는 SharedPreferences에 실제로 저장/로드해야 함
6. Material Design 3 (useMaterial3: true)
7. AdMob 배너 광고 — Banner Ad Unit: {ADMOB_BANNER_AD_UNIT}
8. 코드만 출력 — 마크다운 코드블록(```) 절대 금지
9. 라우트 파라미터 전달:
   - 생성자 파라미터로 Screen에 데이터 전달 금지
   - 모든 Screen은 const 생성자로 라우트에서 인스턴스화 가능해야 함
   - 데이터는 반드시 ModalRoute.of(context)!.settings.arguments 로 수신
10. Private 메서드 외부 호출 금지:
    - _로 시작하는 메서드는 해당 클래스 내부에서만 호출
    - InheritedWidget scope를 통한 private 메서드 호출도 금지
11. 통계/차트 화면:
    - 외부 차트 라이브러리 금지 (fl_chart, charts_flutter 등)
    - CustomPaint, LinearProgressIndicator, Container 조합으로 직접 구현
12. 모든 화면은 실제 데이터 표시 — 빈 Scaffold 또는 Center(child: Text('...')) 금지"""


def _call_claude(prompt: str, timeout: int = 300) -> str:
    result = subprocess.run(
        ['claude', '--print', '--model', CLAUDE_MODEL],
        input=prompt,
        capture_output=True,
        text=True,
        timeout=timeout,
        encoding='utf-8',
    )
    if result.returncode != 0:
        raise RuntimeError(f"Claude CLI 실패 (code {result.returncode}): {result.stderr}")
    return strip_code_fences(result.stdout.strip())


def _format_screens(screens: list) -> str:
    lines = []
    for i, s in enumerate(screens, 1):
        lines.append(f"[화면 {i}] {s['name']} — {s.get('title_ko', '')}")
        lines.append(f"  역할: {s['description']}")
        lines.append(f"  UI 레이아웃: {s['ui_layout']}")
        lines.append(f"  기능: {', '.join(s.get('features', []))}")
        nav = s.get('navigates_to', [])
        if nav:
            lines.append(f"  이동하는 화면: {', '.join(nav)}")
    return '\n'.join(lines)


def _format_models(models: list) -> str:
    lines = []
    for m in models:
        lines.append(f"[{m['name']}] — {m['description']}")
        for f in m.get('fields', []):
            lines.append(f"  - {f}")
    return '\n'.join(lines)


def generate_app_code(topic: dict) -> dict[str, str]:
    folder_snake = topic['folder_name'].replace('-', '_')
    features = ', '.join(topic['key_features'])
    screens_desc = _format_screens(topic.get('screens', []))
    models_desc = _format_models(topic.get('data_models', []))
    prefs_keys = '\n'.join(f"  - {k}" for k in topic.get('shared_prefs_keys', []))
    screen_names = [s['name'] for s in topic.get('screens', [])]
    generated_files: dict[str, str] = {}

    # 1. pubspec.yaml
    logger.info("pubspec.yaml 생성 중...")
    generated_files['pubspec.yaml'] = _call_claude(
        f"""Flutter 앱 pubspec.yaml을 작성하세요.

name: {folder_snake}
description: {topic['description']}
필수 의존성:
  - google_mobile_ads: ^5.1.0
  - shared_preferences: ^2.3.0

pubspec.yaml 내용만 출력. 코드블록 없이."""
    )

    # 2. AndroidManifest.xml
    logger.info("AndroidManifest.xml 생성 중...")
    generated_files['android/app/src/main/AndroidManifest.xml'] = _call_claude(
        f"""Flutter 앱 AndroidManifest.xml을 작성하세요.

AdMob App ID: {ADMOB_APP_ID}
필수:
- INTERNET 권한
- AdMob meta-data (com.google.android.gms.ads.APPLICATION_ID)
- Flutter 기본 Activity (FlutterActivity)

XML만 출력. 코드블록 없이."""
    )

    # 3. lib/main.dart
    logger.info("lib/main.dart 생성 중...")
    routes = ', '.join(
        f"'/{s.lower().replace('screen', '')}': (ctx) => const {s}()"
        for s in screen_names
    )
    generated_files['lib/main.dart'] = _call_claude(
        f"""당신은 10년 경력의 Flutter 앱 개발 전문가입니다.
다음 앱 설계 명세를 완전히 구현한 lib/main.dart를 작성하세요.
모든 코드를 이 파일 하나에 작성합니다.

{_FLUTTER_RULES}

━━━ 앱 정보 ━━━
앱 이름: {topic['topic_en']} ({topic['topic_ko']})
패키지명: {folder_snake}
설명: {topic['description']}
주요 기능: {features}

━━━ 데이터 모델 ━━━
{models_desc}
(각 모델에 toJson(), fromJson() 반드시 구현)

━━━ SharedPreferences 저장 키 ━━━
{prefs_keys}
(앱 시작 시 로드, 변경 시마다 저장)

━━━ 화면 구성 ━━━
{screens_desc}

━━━ 필수 구현 사항 ━━━
1. main()
   - WidgetsFlutterBinding.ensureInitialized()
   - MobileAds.instance.initialize()
   - runApp(const MyApp())

2. MyApp (StatelessWidget)
   - MaterialApp, useMaterial3: true
   - 한국어 앱 이름: {topic['topic_ko']}
   - initialRoute: '/'
   - routes: {{{routes}}}

3. BannerAdWidget (StatefulWidget)
   - adUnitId: '{ADMOB_BANNER_AD_UNIT}'
   - 광고 로드 실패 시 SizedBox.shrink() 반환

4. 모든 화면 (StatefulWidget)
   - Scaffold with AppBar
   - body에 실제 데이터 표시 (빈 화면 절대 금지)
   - 빈 상태일 때는 아이콘 + 안내 텍스트
   - 하단 BannerAdWidget
   - 모든 버튼/FAB은 실제 동작
   - 다이얼로그/바텀시트로 데이터 추가/수정
   - 삭제는 스와이프 또는 확인 다이얼로그로 구현

5. 금지 사항
   - '구현 예정', TODO, stub, placeholder 텍스트 절대 금지
   - 빈 onPressed: () {{}} 절대 금지
   - package:{folder_snake}/ import 금지

Dart 코드만 출력. 코드블록(```) 없이.""",
        timeout=420,
    )

    # 4. README.md
    logger.info("README.md 생성 중...")
    generated_files['README.md'] = _call_claude(
        f"""Flutter 앱 README.md를 한국어로 작성하세요.

앱 이름: {topic['topic_en']} ({topic['topic_ko']})
카테고리: {topic['category']}
설명: {topic['description']}
주요 기능: {features}

화면 구성:
{screens_desc}

다음 섹션을 모두 포함하세요:
1. 앱 개요 (2~3문장 상세 설명)
2. 주요 기능 목록 (불릿 포인트)
3. 화면 구성 (각 화면 역할 설명)
4. 기술 스택 (Flutter, SharedPreferences, AdMob)
5. 빌드 방법:
   flutter pub get
   flutter build apk --debug
6. AdMob ID 교체 안내 (테스트 ID → 실제 ID)
7. 데이터 저장 방식 (SharedPreferences 키 목록)

마크다운 형식으로 작성."""
    )

    return generated_files
```

- [ ] **Step 4: 테스트 통과 확인**

```bash
pytest tests/test_code_generator.py -v
```

Expected: 모든 테스트 PASS

- [ ] **Step 5: Commit**

```bash
git add src/code_generator.py tests/test_code_generator.py
git commit -m "feat: replace gemini code generation with claude cli subprocess"
```

---

## Task 6: `agent.py` — validator 통합

**Files:**
- Modify: `agent.py`

- [ ] **Step 1: `agent.py` 수정**

`agent.py` 전체를 다음으로 교체:

```python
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
```

- [ ] **Step 2: 동작 확인 (dry run — 실제 API 호출 없이)**

```bash
python -c "
import ast, sys
with open('agent.py') as f:
    source = f.read()
try:
    ast.parse(source)
    print('agent.py: 문법 OK')
except SyntaxError as e:
    print(f'문법 오류: {e}')
    sys.exit(1)
"
```

Expected: `agent.py: 문법 OK`

- [ ] **Step 3: Commit**

```bash
git add agent.py
git commit -m "feat: integrate dart code validator with retry into agent pipeline"
```

---

## Task 7: 프로젝트 루트 `README.md` 생성

**Files:**
- Create: `README.md`

- [ ] **Step 1: README.md 작성**

`README.md` 파일을 다음 내용으로 생성:

```markdown
# App Creator Agent

매일 오전 10시에 자동으로 Flutter 앱을 설계하고 코드를 생성하는 AI 에이전트입니다.

## 동작 방식

```
[매일 10:00 자동 실행]
     ↓
1. 주제 선정    — Gemini 2.5 Flash가 기존 앱과 중복되지 않는 앱 아이디어 생성
     ↓
2. 코드 생성    — Claude CLI가 완성된 Flutter 앱 코드 4개 파일 생성
     ↓
3. 코드 검증    — placeholder·빈 onPressed 등 품질 검사, 실패 시 1회 재생성
     ↓
4. 파일 저장    — apps/YYYY-MM-DD-<앱이름>/ 폴더에 저장
     ↓
5. 리포트 생성  — reports/YYYY-MM-DD-report.md 생성
```

## 디렉토리 구조

```
app-creator-agent/
├── agent.py               # 메인 진입점
├── config.py              # 환경 설정
├── setup_scheduler.py     # Windows 작업 스케줄러 등록
├── run_agent.bat          # 수동 실행 배치 파일
├── history.json           # 생성된 앱 이력
├── .env                   # API 키 (git 제외)
├── .env.example           # 환경 변수 예시
├── src/
│   ├── topic_selector.py  # Gemini로 앱 주제 선정
│   ├── code_generator.py  # Claude CLI로 Flutter 코드 생성
│   ├── validator.py       # 생성된 Dart 코드 품질 검증
│   ├── file_writer.py     # 앱 파일 저장
│   ├── history_manager.py # 이력 관리
│   └── report_generator.py# 일간 리포트 생성
├── apps/                  # 생성된 앱 모음
│   └── YYYY-MM-DD-app-name/
│       ├── lib/main.dart
│       ├── pubspec.yaml
│       ├── android/app/src/main/AndroidManifest.xml
│       └── README.md
├── logs/                  # 실행 로그
├── reports/               # 일간 리포트
└── tests/                 # 단위 테스트
```

## 설치 및 실행

### 요구 사항

- Python 3.11+
- Claude Code CLI (인증 완료 상태)
- Google Cloud API Key (Gemini 주제 선정용)

### 설치

```bash
pip install -r requirements.txt
```

### 환경 변수 설정

```bash
cp .env.example .env
# .env 파일에 GOOGLE_API_KEY 입력
```

### 수동 실행

```bash
python agent.py
# 또는
run_agent.bat
```

### 자동 실행 스케줄러 등록 (Windows)

```bash
python setup_scheduler.py
```

매일 오전 10:00에 자동 실행됩니다.

## 환경 변수

| 변수 | 필수 | 설명 |
|---|---|---|
| `GOOGLE_API_KEY` | 필수 | Gemini API 키 (주제 선정) |
| `CLAUDE_MODEL` | 선택 | Claude 모델 ID (기본값: `claude-sonnet-4-6`) |

## 생성된 앱 기술 스택

각 앱은 다음 기술로 구현됩니다:

- **Flutter** — UI 프레임워크
- **SharedPreferences** — 로컬 데이터 저장
- **Google Mobile Ads (AdMob)** — 배너 광고 수익화
- **Material Design 3** — 디자인 시스템

## 생성된 앱 목록

| 날짜 | 앱 이름 | 카테고리 | 설명 |
|---|---|---|---|
| 2026-05-22 | Reel Rack (릴랙) | Entertainment | 영화·TV 시청 목록 관리 |
| 2026-05-21 | WordWise (워드와이즈) | Education | 오늘의 영단어 학습 |
| 2026-05-19 | Money Flow (머니플로우) | Finance | 지출·예산 관리 |
| 2026-05-18 | Interval Master | Fitness | 인터벌 타이머 |
| 2026-05-17 | Pack Pal | Travel | 여행 짐 목록 관리 |
| 2026-05-17 | HabitFlow (습관 흐름) | Productivity | 습관 추적 |
| 2026-05-16 | MedMind | Health | 약 복용·리필 알림 |
| 2026-05-16 | Pantry Pal | Food | 식품 재고·유통기한 관리 |
| 2026-05-16 | Subscription Tracker | Finance | 구독 서비스 관리 |

## 앱 빌드 방법

```bash
cd apps/<앱 폴더명>
flutter pub get
flutter build apk --debug
```

## 테스트

```bash
pytest tests/ -v
```
```

- [ ] **Step 2: 확인**

```bash
python -c "
from pathlib import Path
readme = Path('README.md')
assert readme.exists(), 'README.md 없음'
content = readme.read_text(encoding='utf-8')
assert '## 동작 방식' in content
assert '## 디렉토리 구조' in content
assert '## 생성된 앱 목록' in content
print('README.md 검증 OK')
"
```

Expected: `README.md 검증 OK`

- [ ] **Step 3: Commit**

```bash
git add README.md
git commit -m "docs: add project root README with architecture and app list"
```

---

## Task 8: 전체 단위 테스트 실행

**Files:** 없음 (검증만)

- [ ] **Step 1: 전체 테스트 실행**

```bash
pytest tests/ -v --tb=short
```

Expected:
```
tests/test_validator.py::TestValidateDartCode::test_valid_code_passes PASSED
tests/test_validator.py::TestValidateDartCode::test_detects_placeholder_korean PASSED
tests/test_validator.py::TestValidateDartCode::test_detects_todo PASSED
tests/test_validator.py::TestValidateDartCode::test_detects_empty_onpressed PASSED
tests/test_validator.py::TestValidateDartCode::test_detects_short_code PASSED
tests/test_validator.py::TestValidateDartCode::test_detects_code_fence PASSED
tests/test_validator.py::TestValidateDartCode::test_multiple_errors_reported PASSED
tests/test_validator.py::TestStripCodeFences::... PASSED (4개)
tests/test_topic_selector.py::... PASSED (3개)
tests/test_code_generator.py::... PASSED (6개)
```

- [ ] **Step 2: 문법 검사 (주요 파일)**

```bash
python -c "
import ast
files = [
    'agent.py', 'config.py',
    'src/code_generator.py', 'src/topic_selector.py',
    'src/validator.py',
]
for f in files:
    with open(f) as fh:
        ast.parse(fh.read())
    print(f'{f}: OK')
"
```

Expected: 모든 파일 `OK`

- [ ] **Step 3: Final commit**

```bash
git add .
git commit -m "test: verify all unit tests pass after agent overhaul"
```
