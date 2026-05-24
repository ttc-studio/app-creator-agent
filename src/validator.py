import re

_PLACEHOLDER_PATTERNS = [
    (r'구현\s*예정', '구현 예정'),
    (r'\bTODO\b', 'TODO'),
    (r'\bstub\b', 'stub'),
    (r'\bplaceholder\b', 'placeholder'),
    (r'onPressed:\s*\(\)\s*\{\}', 'onPressed: () {}'),
    (r'onTap:\s*\(\)\s*\{\}', 'onTap: () {}'),
]

MIN_LINES = 200


_DART_START_PATTERNS = ('import ', 'void ', 'class ', 'enum ', 'typedef ', '//', '/*', '///')


def strip_dart_preamble(content: str) -> str:
    """Remove non-Dart preamble text before the first Dart line."""
    lines = content.splitlines()
    for i, line in enumerate(lines):
        stripped = line.strip()
        if any(stripped.startswith(p) for p in _DART_START_PATTERNS):
            return '\n'.join(lines[i:]).strip()
    return content


def strip_code_fences(content: str) -> str:
    content = content.strip()
    if content.startswith('```'):
        lines = content.splitlines()
        start = 1
        end = len(lines) - 1
        while end > start and lines[end].strip().startswith('```'):
            end -= 1
        return '\n'.join(lines[start:end + 1]).strip()
    return content


def validate_dart_code(code: str) -> tuple[bool, list[str]]:
    """(통과 여부, 오류 메시지 목록) 반환"""
    errors: list[str] = []

    line_count = len(code.splitlines())
    if line_count < MIN_LINES:
        errors.append(f"코드가 너무 짧음: {line_count}줄 (최소 {MIN_LINES}줄 필요)")

    for pattern, label in _PLACEHOLDER_PATTERNS:
        if re.search(pattern, code):
            errors.append(f"Placeholder 패턴 감지: '{label}'")

    if '```' in code:
        errors.append("마크다운 코드블록 잔재 감지")

    return len(errors) == 0, errors
