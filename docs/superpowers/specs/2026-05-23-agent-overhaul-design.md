# 에이전트 개선 설계 — 2026-05-23

## 목표

매일 Flutter 앱을 자동 생성하는 `app-creator-agent`의 코드 생성 품질을 높이고,
빌드 불가 앱·placeholder 코드·API 오류로 인한 완전 실패를 해소한다.

---

## 현재 문제

| 문제 | 원인 | 증거 |
|---|---|---|
| 빌드 불가 (HabitFlow) | Gemini가 private 메서드 외부 호출·constructor 불일치 코드 생성 | `habit-flow/lib/main.dart:653` |
| Placeholder 코드 | Gemini가 금지 규칙 미준수 | `'차트 구현 예정'` (habit-flow StatisticsScreen) |
| 완전 실패 (May 20) | Gemini 503 오류에 재시도 없음 | `logs/2026-05-20.log` |
| 프로젝트 README 없음 | 에이전트 자체 설명 문서 없음 | 루트 디렉토리 확인 |

---

## 아키텍처

### 변경 전
```
agent.py
  → topic_selector.py   (Gemini 2.5 Flash)
  → code_generator.py   (Gemini 2.5 Flash)
  → file_writer.py
```

### 변경 후
```
agent.py
  → topic_selector.py   (Gemini 2.5 Flash + 재시도)
  → code_generator.py   (Claude CLI subprocess)
  → validator.py         (신규: 정적 검증)
  → file_writer.py
```

---

## 컴포넌트 상세

### 1. `src/topic_selector.py` — Gemini 재시도 추가

- 현재: 실패 시 즉시 예외 발생
- 변경: 최대 3회 재시도, 지수 백오프 (5s → 10s → 20s)
- 대상 오류: `503 UNAVAILABLE`, `429 RESOURCE_EXHAUSTED`
- 3회 모두 실패 시 `RuntimeError` 발생 → agent.py에서 실패 리포트 작성

### 2. `src/code_generator.py` — Gemini → Claude CLI subprocess

**핵심 변경:**
- `google.genai` 클라이언트 제거
- `subprocess.run(['claude', '-p', prompt], ...)` 로 교체
- `GOOGLE_API_KEY` 의존성 제거 (topic_selector는 유지)

**호출 방식:**
```python
result = subprocess.run(
    ['claude', '-p', prompt],
    capture_output=True,
    text=True,
    timeout=300,
    encoding='utf-8'
)
if result.returncode != 0:
    raise RuntimeError(f"Claude CLI 오류: {result.stderr}")
return _strip_code_fences(result.stdout.strip())
```

**`lib/main.dart` 프롬프트 강화 규칙 (기존 규칙에 추가):**
```
6. 라우트 파라미터 전달 방법:
   - 생성자 파라미터로 전달 금지
   - 반드시 ModalRoute.of(context)!.settings.arguments 로 수신
   - 라우트에서 모든 Screen은 const 생성자로 인스턴스화 가능해야 함

7. Private 메서드 접근 금지:
   - 다른 클래스의 _로 시작하는 메서드 절대 호출 금지
   - InheritedWidget 통한 private 메서드 호출도 금지

8. Placeholder 절대 금지 (위반 시 재생성):
   - '구현 예정', 'TODO', 'stub', 'placeholder' 문자열 금지
   - 모든 화면은 실제 데이터 표시 또는 빈 상태 UI 표시

9. 통계/차트 화면:
   - 외부 차트 라이브러리 금지
   - CustomPaint 또는 LinearProgressIndicator/Container를 이용한 직접 구현
```

**README.md 프롬프트 강화:**
- 앱 개요 (2-3문장)
- 주요 기능 목록 (불릿)
- 화면 구성 (각 화면 설명)
- 빌드 방법
- AdMob ID 교체 안내
- 데이터 저장 방식 설명
- 기술 스택

### 3. `src/validator.py` — 신규: 정적 검증

**검증 항목:**

| 검사 | 패턴 | 조치 |
|---|---|---|
| Placeholder 텍스트 | `구현 예정\|TODO\|stub\|placeholder` | 재생성 요청 |
| 빈 onPressed | `onPressed:\s*\(\)\s*\{\}` | 재생성 요청 |
| 코드 길이 | 200줄 미만 | 경고 로그 + 재생성 요청 |
| 마크다운 코드블록 잔재 | `` ``` `` 포함 | 자동 제거 |

**인터페이스:**
```python
def validate_dart_code(code: str) -> tuple[bool, list[str]]:
    """(통과 여부, 오류 메시지 목록) 반환"""
```

**재생성 전략:**
- 검증 실패 시 동일 프롬프트로 1회 재시도
- 재시도도 실패 시 경고 로그 기록 후 원본 코드 사용 (완전 실패 방지)

### 4. `agent.py` — validator 통합

```python
# 기존
files = generate_app_code(topic_info)

# 변경
files = generate_app_code(topic_info)
files = validate_and_fix(files, topic_info)  # 신규
```

### 5. `README.md` (프로젝트 루트, 신규)

포함 내용:
- 에이전트 목적 및 동작 방식
- 디렉토리 구조
- 설치 및 실행 방법 (`python agent.py`)
- 스케줄러 설정 (`setup_scheduler.py`)
- 생성된 앱 목록 (history.json 기반 표)
- 환경 변수 설명 (`.env.example` 참조)
- 기술 스택

---

## 데이터 흐름

```
[매일 10:00]
  agent.py 시작
    ↓
  load_history()        # history.json 로드
    ↓
  select_topic()        # Gemini (재시도 3회)
    ↓
  generate_app_code()   # Claude CLI subprocess × 4회
    ├── pubspec.yaml
    ├── AndroidManifest.xml
    ├── lib/main.dart    ← 강화된 프롬프트
    └── README.md        ← 앱별 상세 설명
    ↓
  validate_and_fix()    # validator.py 검증
    ↓
  write_app_files()     # apps/ 하위 저장
    ↓
  save_history()        # history.json 업데이트
    ↓
  generate_report()     # reports/ 리포트 저장
```

---

## 변경 파일 목록

| 파일 | 변경 유형 | 내용 |
|---|---|---|
| `src/code_generator.py` | 수정 | Gemini → Claude CLI subprocess |
| `src/topic_selector.py` | 수정 | 재시도 로직 추가 |
| `src/validator.py` | 신규 | 정적 검증 모듈 |
| `agent.py` | 수정 | validator 호출 추가 |
| `README.md` | 신규 | 프로젝트 루트 설명 |
| `config.py` | 수정 | `CODE_MODEL` 설정 제거 (Claude CLI는 모델 직접 지정) |

---

## 비변경 항목

- `src/file_writer.py` — 변경 없음
- `src/history_manager.py` — 변경 없음
- `src/report_generator.py` — 변경 없음
- `setup_scheduler.py` — 변경 없음
- `run_agent.bat` — 변경 없음
- `.env` / `.env.example` — `GOOGLE_API_KEY` 유지 (topic_selector 사용)

---

## 성공 기준

- `flutter build apk --debug` 오류 없이 완료
- 생성된 `main.dart`에 placeholder 텍스트 없음
- Gemini 503 오류 발생 시 재시도 후 복구
- 모든 앱 폴더에 `README.md` 포함 (앱 상세 설명)
- 프로젝트 루트에 `README.md` 존재
