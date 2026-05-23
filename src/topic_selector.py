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
