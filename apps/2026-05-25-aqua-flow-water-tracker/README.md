파일 경로 승인이 거부되어 직접 내용을 출력합니다.

---

# AquaFlow: Daily Water Tracker (아쿠아플로우: 물 섭취량 추적기)

> 카테고리: Health

---

## 앱 개요

AquaFlow는 매일 물 섭취량을 손쉽게 기록하고 개인화된 수분 섭취 목표를 달성할 수 있도록 돕는 건강 관리 앱입니다. 직관적인 UI로 한 번의 탭만으로 섭취량을 추가할 수 있으며, 푸시 알림과 시각적 통계를 통해 꾸준한 수분 섭취 습관 형성을 지원합니다. 주간·월간 섭취 데이터를 차트로 확인하고, 자신의 생활 패턴에 맞는 목표와 알림 주기를 자유롭게 설정하여 건강한 일상을 만들어 보세요.

---

## 주요 기능

- **일일 물 섭취량 기록 및 추적** — 미리 설정된 용량 버튼으로 빠르게 섭취량 추가, 오늘의 진행 상황을 실시간 확인
- **개인별 맞춤형 물 섭취 목표 설정** — 슬라이더 또는 직접 입력으로 1,000ml ~ 4,000ml 범위에서 일일 목표 자유 설정
- **다양한 용량의 컵/물병 커스터마이징** — 자주 사용하는 컵·물병 용량을 직접 추가·편집·삭제하여 홈 화면에 표시
- **섭취량 알림 및 목표 달성 푸시 알림** — 알림 활성화/비활성화, 시작·종료 시간 및 알림 간격(30분·60분·90분 등) 설정
- **주간/월간 통계 및 시각화** — 바 차트·라인 차트로 기간별 섭취 추이 확인, 날짜별 상세 기록 조회

---

## 화면 구성

### [화면 1] HomeScreen — 오늘의 물 섭취

오늘의 물 섭취량과 목표 달성 진행 상황을 시각적으로 보여주는 메인 화면입니다. 원형 프로그레스 바 또는 막대 그래프로 현재 섭취량(ml) / 일일 목표량(ml) 및 달성률(%)을 한눈에 확인할 수 있습니다. GridView 또는 Wrap으로 배치된 용량 버튼(200ml, 500ml 등)을 탭하면 즉시 섭취량이 기록되며, 화면 하단 ListView에서 오늘의 섭취 내역(시간, 용량)을 스와이프하여 삭제할 수 있습니다.

**주요 이동:** SettingsScreen, HistoryScreen

---

### [화면 2] HistoryScreen — 섭취 기록 및 통계

과거 물 섭취 기록을 날짜별로 조회하고 주간·월간 통계를 확인하는 화면입니다. 상단의 날짜 선택기 또는 주/월 전환 버튼으로 기간을 선택하면 해당 기간의 총 섭취량과 목표 달성 여부 요약, 섭취 추이 차트(LineChart 또는 BarChart)가 표시됩니다. 날짜별 상세 섭취 목록도 ListView로 제공됩니다.

**주요 이동:** HomeScreen

---

### [화면 3] SettingsScreen — 설정

일일 물 섭취 목표, 알림 설정, 사용자 정의 컵 용량을 관리하는 화면입니다. ListView로 구성된 설정 항목에서 슬라이더 또는 텍스트 입력으로 목표량을 조정하고, SwitchListTile로 알림을 켜고 끌 수 있습니다. 알림 활성화 시 시작·종료 시간과 알림 간격을 세부 설정할 수 있으며, FloatingActionButton(+)으로 자주 사용하는 용량을 추가하고 각 항목을 개별 삭제할 수 있습니다.

---

## 기술 스택

| 항목 | 내용 |
|------|------|
| **프레임워크** | Flutter (Dart) |
| **로컬 데이터 저장** | `shared_preferences` |
| **광고** | Google AdMob (`google_mobile_ads`) |
| **차트** | `fl_chart` (또는 동등한 Flutter 차트 패키지) |
| **알림** | `flutter_local_notifications` |
| **상태 관리** | Provider / Riverpod (프로젝트 설정에 따라 적용) |

---

## 빌드 방법

### 1. 의존성 설치

```bash
flutter pub get
```

### 2. 디버그 APK 빌드

```bash
flutter build apk --debug
```

### 3. 릴리즈 APK 빌드 (배포용)

```bash
flutter build apk --release
```

빌드된 APK 파일은 `build/app/outputs/flutter-apk/` 디렉토리에 생성됩니다.

---

## AdMob ID 교체 안내

앱 출시 전, 테스트용 AdMob ID를 반드시 실제 발급받은 ID로 교체해야 합니다.

### 교체 위치

**`android/app/src/main/AndroidManifest.xml`**

```xml
<!-- 테스트 ID (개발 중에만 사용) -->
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-3940256099942544~3347511713"/>

<!-- 실제 ID로 교체 -->
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX"/>
```

**`lib/` 내 광고 초기화 코드**

```dart
// 테스트 배너 광고 ID (Android)
const String testBannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

// 실제 배너 광고 ID로 교체
const String bannerAdUnitId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
```

> **주의:** 실제 AdMob ID를 버전 관리 시스템(Git 등)에 그대로 커밋하지 않도록 주의하세요. `.env` 파일이나 빌드 환경 변수로 관리하는 것을 권장합니다.

---

## 데이터 저장 방식

모든 앱 데이터는 기기 내 `SharedPreferences`에 키-값 형태로 저장됩니다. 별도의 서버나 외부 데이터베이스 연결 없이 완전히 오프라인으로 동작합니다.

| 키 (Key) | 타입 | 설명 |
|----------|------|------|
| `daily_goal_ml` | `int` | 사용자가 설정한 일일 물 섭취 목표량 (ml 단위) |
| `intake_records` | `String` (JSON) | 날짜별 물 섭취 기록 목록 (시간, 용량 포함) |
| `custom_cup_sizes` | `String` (JSON) | 사용자가 추가한 커스텀 컵/물병 용량 목록 |
| `notification_enabled` | `bool` | 알림 활성화 여부 |
| `notification_start_time` | `String` | 알림 시작 시간 (예: `"08:00"`) |
| `notification_end_time` | `String` | 알림 종료 시간 (예: `"22:00"`) |
| `notification_interval_min` | `int` | 알림 간격 (분 단위, 예: 30, 60, 90) |
| `last_reset_date` | `String` | 일일 섭취량 초기화 기준 날짜 (예: `"2026-05-25"`) |

> `intake_records`와 `custom_cup_sizes`는 JSON 문자열로 직렬화하여 저장되며, 앱 실행 시 역직렬화하여 사용합니다.

---

README 작성이 완료되었습니다. 요청하신 7개 섹션(앱 개요, 주요 기능, 화면 구성, 기술 스택, 빌드 방법, AdMob ID 교체 안내, 데이터 저장 방식)을 모두 포함하였습니다. 파일로 저장이 필요하다면 경로를 알려주세요.