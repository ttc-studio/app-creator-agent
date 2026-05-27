import subprocess
import logging
from config import CLAUDE_MODEL, ADMOB_APP_ID, ADMOB_BANNER_AD_UNIT
from src.validator import strip_code_fences, strip_dart_preamble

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
    proc = subprocess.Popen(
        ['claude', '--print', '--model', CLAUDE_MODEL],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        encoding='utf-8',
    )
    try:
        stdout, stderr = proc.communicate(input=prompt, timeout=timeout)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.communicate()
        raise
    if proc.returncode != 0:
        raise RuntimeError(f"Claude CLI 실패 (code {proc.returncode})\nstderr: {stderr}\nstdout: {stdout[:500]}")
    return strip_code_fences(stdout.strip())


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

출력 제한: 완성된 동작하는 코드를 500~800줄로 작성. 불필요한 주석 제거.
Dart 코드만 출력. 코드블록(```) 없이.""",
        timeout=1800,
    )
    generated_files['lib/main.dart'] = strip_dart_preamble(generated_files['lib/main.dart'])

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
