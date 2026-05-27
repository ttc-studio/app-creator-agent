파일 쓰기 권한이 없어서 내용을 직접 출력합니다.

---

```markdown
# MealWise: 일일 식단 플래너

> 매일의 식사를 쉽고 체계적으로 계획하는 스마트 식단 관리 앱

---

## 앱 개요

MealWise는 주간 단위로 아침·점심·저녁·간식을 손쉽게 계획할 수 있도록 돕는 식단 관리 앱입니다. 등록한 레시피를 식단표에 연결하면 필요한 재료가 자동으로 쇼핑 목록으로 생성되어, 장보기부터 요리까지 번거로움 없이 식사 준비를 완성할 수 있습니다. 즐겨찾기 레시피와 사용자 정의 식사 카테고리를 통해 나만의 식습관에 맞는 체계적인 식단 루틴을 만들어 보세요.

---

## 주요 기능

- **주간 식단 계획** — 요일별·끼니별(아침, 점심, 저녁, 간식 등)로 식단표 작성
- **레시피 관리** — 재료, 조리법, 사진을 포함한 나만의 레시피 등록 및 편집
- **자동 쇼핑 목록 생성** — 계획된 식단에 포함된 레시피의 재료를 자동으로 집계
- **즐겨찾기 레시피** — 자주 먹는 레시피를 즐겨찾기로 등록하여 빠르게 접근
- **사용자 정의 식사 카테고리** — 기본 끼니 외에 원하는 카테고리를 직접 추가·관리
- **쇼핑 항목 체크** — 장을 보면서 구매 완료 항목을 실시간으로 체크
- **주간 단위 이동** — 좌우 스와이프로 이전·다음 주 식단 확인

---

## 화면 구성

### 1. MealPlanScreen — 주간 식단표

앱의 메인 화면으로, 한 주의 식단을 요일별·끼니별로 한눈에 확인할 수 있습니다. 상단 AppBar에는 현재 주의 날짜 범위가 표시되며, 달력 아이콘으로 특정 날짜로 빠르게 이동할 수 있습니다. 각 식사 슬롯을 탭하면 식사를 추가하거나 편집할 수 있고, 좌우 스와이프로 주간 단위 이동이 가능합니다. 우측 하단 FAB(+)를 통해 현재 선택된 요일에 새 식사를 빠르게 추가할 수 있습니다.

### 2. AddEditMealScreen — 식사 추가/편집

특정 날짜와 끼니에 식사를 등록하거나 수정하는 화면입니다. DatePicker로 날짜를 선택하고, Dropdown으로 끼니 유형을 지정합니다. 레시피를 연결하거나 직접 식사명을 입력할 수 있으며, 레시피를 선택하면 해당 레시피의 요약 정보가 자동으로 표시됩니다. 추가 메모 작성도 지원합니다.

### 3. RecipeListScreen — 레시피 목록

등록된 모든 레시피를 카드 형태로 탐색하고 관리하는 화면입니다. 검색 아이콘으로 레시피 이름 검색이 가능하며, 즐겨찾기 레시피만 필터링하여 볼 수 있습니다. 레시피 카드를 탭하면 상세 정보 및 편집 화면으로 이동하고, FAB(+)로 새 레시피를 추가할 수 있습니다.

### 4. AddEditRecipeScreen — 레시피 추가/편집

레시피 이름, 재료 목록, 조리 순서, 사진을 등록하고 편집하는 화면입니다. 재료는 항목별로 이름과 수량을 입력할 수 있으며, 이 데이터가 이후 쇼핑 목록 자동 생성에 활용됩니다.

### 5. ShoppingListScreen — 쇼핑 목록

계획된 식단에 포함된 레시피의 재료를 자동으로 집계하여 쇼핑 목록을 생성합니다. 각 항목 옆 체크박스로 구매 완료를 표시할 수 있으며, 수동으로 항목을 추가·편집·삭제하는 것도 가능합니다. 구매 완료 항목 일괄 삭제 및 레시피별·알파벳순 정렬을 지원합니다.

---

## 기술 스택

| 항목 | 내용 |
|---|---|
| **프레임워크** | Flutter 3.x (Dart) |
| **로컬 저장소** | `shared_preferences` |
| **광고** | Google Mobile Ads (`google_mobile_ads`) |
| **이미지 선택** | `image_picker` |
| **상태 관리** | `provider` 또는 `riverpod` |
| **지원 플랫폼** | Android, iOS |

---

## 빌드 방법

### 사전 요구사항

- Flutter SDK 3.0 이상
- Android Studio 또는 Xcode (iOS 빌드 시)
- Google AdMob 계정 (광고 기능 사용 시)

### 의존성 설치 및 빌드

```bash
# 의존성 패키지 설치
flutter pub get

# 디버그 APK 빌드 (Android)
flutter build apk --debug

# 릴리즈 APK 빌드 (Android)
flutter build apk --release

# iOS 빌드
flutter build ios
```

### 디버그 실행

```bash
flutter run
```

---

## AdMob 광고 ID 교체 안내

현재 프로젝트에는 **테스트용 AdMob ID**가 설정되어 있습니다. 실제 배포 전에 반드시 아래 파일의 테스트 ID를 발급받은 실제 ID로 교체하세요.

### Android — `android/app/src/main/AndroidManifest.xml`

```xml
<!-- 교체 전 (테스트 ID) -->
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-3940256099942544~3347511713"/>

<!-- 교체 후 (실제 ID) -->
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX"/>
```

### iOS — `ios/Runner/Info.plist`

```xml
<!-- 교체 전 (테스트 ID) -->
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-3940256099942544~1458002511</string>

<!-- 교체 후 (실제 ID) -->
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX</string>
```

### Dart 코드 내 광고 유닛 ID — `lib/constants/ad_constants.dart`

```dart
// 교체 전 (테스트 배너 ID)
const String bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

// 교체 후 (실제 배너 ID)
const String bannerAdUnitId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
```

> **주의:** 테스트 ID로 실제 광고를 노출하면 Google 정책 위반으로 계정이 정지될 수 있습니다.

---

## 데이터 저장 방식

앱의 모든 데이터는 기기 내 `SharedPreferences`에 JSON 문자열로 직렬화하여 저장됩니다. 별도의 서버나 외부 데이터베이스를 사용하지 않으므로 인터넷 연결 없이도 완전히 동작합니다.

### SharedPreferences 키 목록

| 키 | 타입 | 설명 |
|---|---|---|
| `meal_plan_data` | `String` (JSON) | 주간 식단 계획 전체 데이터 (날짜별·끼니별 식사 목록) |
| `recipes` | `String` (JSON) | 사용자가 등록한 레시피 전체 목록 (재료, 조리법 포함) |
| `shopping_list` | `String` (JSON) | 현재 쇼핑 목록 항목 및 구매 완료 상태 |
| `favorite_recipe_ids` | `String` (JSON) | 즐겨찾기로 등록된 레시피 ID 배열 |
| `meal_categories` | `String` (JSON) | 사용자 정의 식사 카테고리 목록 |
| `app_settings` | `String` (JSON) | 앱 설정 (언어, 주 시작 요일, 알림 등) |
| `last_shopping_refresh` | `String` | 쇼핑 목록 마지막 자동 생성 일시 (ISO 8601) |

### 데이터 초기화

앱 내 설정 화면에서 각 데이터 항목을 개별 초기화하거나, 아래 키를 직접 삭제하여 전체 초기화할 수 있습니다.

```dart
final prefs = await SharedPreferences.getInstance();
await prefs.clear(); // 전체 초기화
```

---

## 라이선스

본 프로젝트는 MIT 라이선스를 따릅니다.
```

---

요청하신 7개 섹션을 모두 포함하여 작성했습니다. 파일로 저장이 필요하시면 앱 디렉터리 경로를 알려주시면 저장해 드리겠습니다.