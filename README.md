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
