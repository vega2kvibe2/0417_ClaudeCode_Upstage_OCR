#!/bin/bash
# PostToolUse hook: backend/ 또는 frontend/ 파일 변경을 로그에 기록

INPUT=$(cat)

# 실제로 동작하는 Python 명령 탐색 (Windows Store 리다이렉트 우회)
PYTHON_CMD=""
for cmd in python python3 py; do
    if "$cmd" -c "print('ok')" > /dev/null 2>&1; then
        PYTHON_CMD="$cmd"
        break
    fi
done
if [[ -z "$PYTHON_CMD" ]]; then
    exit 0
fi

FILE_PATH=$(echo "$INPUT" | "$PYTHON_CMD" -c "
import sys, json
try:
    data = json.load(sys.stdin)
    print(data.get('tool_input', {}).get('file_path', ''))
except Exception:
    print('')
" 2>/dev/null || echo "")

if [[ -z "$FILE_PATH" ]]; then
    exit 0
fi

# 경로 정규화 (백슬래시 → 슬래시)
NORMALIZED_PATH="${FILE_PATH//\\//}"

# backend/ 또는 frontend/ 경로인지 확인
if [[ "$NORMALIZED_PATH" != *"/backend/"* ]] && \
   [[ "$NORMALIZED_PATH" != *"/frontend/"* ]] && \
   [[ "$NORMALIZED_PATH" != */backend/* ]] && \
   [[ "$NORMALIZED_PATH" != */frontend/* ]]; then
    exit 0
fi

# 변경 로그에 기록 (프로젝트 루트 기준)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LOG_FILE="$PROJECT_ROOT/.prd_pending_updates.log"

TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")
echo "${TIMESTAMP}|${NORMALIZED_PATH}" >> "$LOG_FILE"

echo "[PRD Hook] 변경 감지 → $NORMALIZED_PATH" >&2
