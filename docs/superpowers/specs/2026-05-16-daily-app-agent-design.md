# Daily Android App Creator Agent — Design Spec

**Date:** 2026-05-16  
**Status:** Approved

---

## Context

매일 하나의 실생활 유용 안드로이드 앱을 자동으로 생성하는 에이전트를 구축한다. 사용자는 매일 생성된 앱을 검토하고 품질이 충분하다고 판단되면 Google Play Store에 출시한다. 모든 앱은 AdMob 광고 기반 수익 모델을 가지며, 유료 기능은 포함하지 않는다.

---

## 목표

- Windows Task Scheduler로 매일 자동 실행
- Claude API를 통해 주제 자동 선정 및 Flutter 코드 완전 생성
- 생성된 앱은 Android Studio에서 바로 빌드·실행 가능한 수준
- 주제 이력 관리로 중복 방지 및 카테고리 다양성 유지

---

## 아키텍처

```
Windows Task Scheduler (매일 10:00)
  └─ agent.py (메인 오케스트레이터)
       ├─ topic_selector.py   → Claude API (주제 선정)
       ├─ code_generator.py   → Claude API (Flutter 코드 생성)
       ├─ file_writer.py      → 파일 시스템 저장
       ├─ history_manager.py  → history.json 읽기/쓰기
       └─ report_generator.py → 일일 보고서 생성
```

---

## 디렉터리 구조

```
D:\app-creator-agent\
├── agent.py
├── config.py
├── requirements.txt
├── setup_scheduler.py       # Task Scheduler 자동 등록
├── history.json             # 생성 이력
│
├── src/
│   ├── topic_selector.py
│   ├── code_generator.py
│   ├── file_writer.py
│   ├── history_manager.py
│   └── report_generator.py
│
├── apps/                    # 생성된 Flutter 앱
│   └── YYYY-MM-DD-{app-name}/
│       ├── pubspec.yaml
│       ├── lib/
│       │   ├── main.dart
│       │   └── screens/
│       ├── android/app/src/main/AndroidManifest.xml
│       └── README.md
│
├── reports/                 # 일일 보고서
│   └── YYYY-MM-DD-report.md
│
└── logs/                    # 실행 로그
    └── YYYY-MM-DD.log
```

---

## 컴포넌트 상세 설계

### 1. agent.py (메인 오케스트레이터)

실행 흐름:
1. 로거 초기화, 실행 날짜 설정
2. history_manager → 기존 앱 목록 로드
3. topic_selector → Claude API로 오늘의 주제 선정
4. code_generator → 주제 기반 Flutter 프로젝트 파일 생성
5. file_writer → `apps/YYYY-MM-DD-{folder_name}/`에 저장
6. history_manager → history.json 업데이트
7. report_generator → `reports/YYYY-MM-DD-report.md` 생성
8. 실행 로그 저장

오류 처리: 예외 발생 시 로그에 기록, 실패 보고서 생성

### 2. topic_selector.py

- 사용 모델: `claude-opus-4-7`
- 입력: history.json의 기존 앱 목록 (주제명 + 카테고리)
- 프롬프트 전략:
  - 실생활에 유용한 앱 주제 1개 선정 요청
  - 기존 목록과 중복 금지
  - 연속 3일 같은 카테고리 금지
  - JSON 포맷으로 응답 요청

출력 JSON:
```json
{
  "topic_en": "Water Intake Tracker",
  "topic_ko": "물 섭취량 추적기",
  "category": "Health",
  "description": "하루 물 섭취 목표를 설정하고 마실 때마다 기록하여 건강 관리",
  "key_features": ["목표 설정", "섭취 기록", "리마인더", "일별 통계"],
  "folder_name": "water-intake-tracker"
}
```

카테고리 풀:
Productivity, Health, Finance, Education, Entertainment, Utility, Travel, Food, Fitness, Social

### 3. code_generator.py

- 사용 모델: `claude-sonnet-4-6`
- 생성 파일 목록 (순차 API 호출):
  1. `pubspec.yaml`
  2. `android/app/src/main/AndroidManifest.xml`
  3. `lib/main.dart`
  4. `lib/screens/home_screen.dart`
  5. 앱별 추가 화면 (2~3개)
  6. `README.md`

- 각 파일 생성 시 프롬프트에 포함:
  - 주제 정보 (JSON)
  - Flutter 버전: 3.x (stable)
  - AdMob 테스트 배너 광고 ID 삽입 필수
  - Material Design 3 사용
  - `shared_preferences`로 로컬 데이터 저장
  - 이전에 생성된 파일들의 내용 (컨텍스트 유지)

- 프롬프트 캐싱: 공통 시스템 프롬프트에 prompt caching 적용 (비용 절감)

### 4. file_writer.py

- 대상 경로: `apps/YYYY-MM-DD-{folder_name}/`
- 기능:
  - 중첩 디렉터리 자동 생성
  - UTF-8 인코딩으로 파일 저장
  - 기존 폴더가 있으면 타임스탬프 추가 (덮어쓰기 방지)

### 5. history_manager.py

history.json 구조:
```json
{
  "generated_apps": [
    {
      "date": "2026-05-16",
      "folder": "2026-05-16-water-intake-tracker",
      "topic_en": "Water Intake Tracker",
      "topic_ko": "물 섭취량 추적기",
      "category": "Health",
      "description": "하루 물 섭취 목표를 설정하고 기록"
    }
  ]
}
```

### 6. report_generator.py

출력: `reports/YYYY-MM-DD-report.md`

내용:
- 생성된 앱 주요 정보 (주제, 카테고리, 폴더 경로)
- 주요 기능 목록
- 빌드 명령어
- 누적 앱 생성 수
- 실행 타임라인 로그

---

## Flutter 앱 품질 기준

Claude에게 요구하는 사항:
- `flutter run`으로 즉시 실행 가능
- Material Design 3 기반 UI
- 최소 2개 이상의 화면
- `shared_preferences`를 사용한 데이터 영속성
- AdMob 테스트 배너 광고 (하단 고정)
- 한국어/영어 모두 UI에 표현 (앱 이름 등)

AdMob 설정:
- 테스트 App ID: `ca-app-pub-3940256099942544~3347511713`
- 테스트 배너 Ad Unit ID: `ca-app-pub-3940256099942544/6300978111`
- README에 실제 ID 교체 방법 안내

---

## config.py 설정

```python
ANTHROPIC_API_KEY = ""          # 환경변수 ANTHROPIC_API_KEY로 관리
DAILY_RUN_TIME = "10:00"        # Task Scheduler 실행 시간
APPS_DIR = "apps"
REPORTS_DIR = "reports"
LOGS_DIR = "logs"
HISTORY_FILE = "history.json"

TOPIC_MODEL = "claude-opus-4-7"
CODE_MODEL = "claude-sonnet-4-6"
```

API 키는 환경변수 `ANTHROPIC_API_KEY`에서 읽어서 코드에 하드코딩하지 않는다.

---

## setup_scheduler.py (Windows Task Scheduler 등록)

- Python `subprocess`로 `schtasks` 명령어 실행
- 태스크 이름: `DailyAndroidAppCreator`
- 트리거: 매일 `DAILY_RUN_TIME` 시각
- 실행: `python D:\app-creator-agent\agent.py`
- 설명과 함께 사용자가 직접 실행하면 등록 완료

---

## requirements.txt

```
anthropic>=0.40.0
python-dotenv>=1.0.0
```

---

## 검증 방법

1. **수동 실행 테스트:**
   ```
   python agent.py
   ```
   → `apps/` 폴더에 날짜별 Flutter 프로젝트 생성 확인

2. **생성 코드 빌드 확인:**
   ```
   cd apps/2026-05-16-{app-name}
   flutter pub get
   flutter build apk --debug
   ```

3. **이력 중복 방지 확인:**
   - history.json에 여러 앱 추가 후 `agent.py` 실행
   - 기존 주제와 다른 주제가 선정되는지 확인

4. **Task Scheduler 확인:**
   - `setup_scheduler.py` 실행 후 Windows 작업 스케줄러에서 태스크 확인
   - 수동으로 태스크 실행하여 동작 검증
