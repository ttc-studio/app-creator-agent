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
