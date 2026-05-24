import pytest
from src.validator import validate_dart_code, strip_code_fences, strip_dart_preamble


class TestValidateDartCode:
    def test_valid_code_passes(self):
        code = "import 'package:flutter/material.dart';\n" * 15
        code += "void main() { runApp(const MyApp()); }\n" * 5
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
        code = "\n".join(["line"] * 50)
        is_valid, errors = validate_dart_code(code)
        assert is_valid is False
        assert any("짧음" in e for e in errors)

    def test_detects_code_fence(self):
        code = "\n".join(["line"] * 250) + "\n```dart\ncode\n```\n"
        is_valid, errors = validate_dart_code(code)
        assert is_valid is False
        assert any("코드블록" in e for e in errors)

    def test_multiple_errors_reported(self):
        code = "\n".join(["line"] * 50) + "\nTODO\n"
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


class TestStripDartPreamble:
    def test_strips_claude_preamble(self):
        code = "Here is the complete main.dart:\n\nimport 'package:flutter/material.dart';\nvoid main() {}"
        result = strip_dart_preamble(code)
        assert result.startswith("import 'package:flutter/material.dart';")

    def test_no_preamble_unchanged(self):
        code = "import 'package:flutter/material.dart';\nvoid main() {}"
        assert strip_dart_preamble(code) == code

    def test_strips_multiline_preamble(self):
        code = "Let me write the code.\nHere it is:\n\nvoid main() {\n  runApp(const MyApp());\n}"
        result = strip_dart_preamble(code)
        assert result.startswith("void main()")

    def test_preserves_comment_start(self):
        code = "// Flutter app\nimport 'package:flutter/material.dart';"
        assert strip_dart_preamble(code) == code
