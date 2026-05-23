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
