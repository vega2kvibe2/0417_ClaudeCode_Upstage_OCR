#!/bin/bash
# Stop hook: 세션 종료 시 변경된 소스 파일을 기반으로 PRD 자동 업데이트

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LOG_FILE="$PROJECT_ROOT/.prd_pending_updates.log"
PRD_FILE="$PROJECT_ROOT/PRD_영수증_지출관리앱.md"

# 로그 파일이 없거나 비어있으면 종료
if [[ ! -f "$LOG_FILE" ]] || [[ ! -s "$LOG_FILE" ]]; then
    exit 0
fi

# 변경된 파일 목록 (중복 제거)
CHANGED_FILES=$(sort -u "$LOG_FILE" | cut -d'|' -f2)

if [[ -z "$CHANGED_FILES" ]]; then
    rm -f "$LOG_FILE"
    exit 0
fi

# PRD 파일 존재 확인
if [[ ! -f "$PRD_FILE" ]]; then
    echo "[PRD Hook] PRD 파일을 찾을 수 없음: $PRD_FILE" >&2
    rm -f "$LOG_FILE"
    exit 0
fi

echo "[PRD Hook] 소스 변경 감지됨 — PRD 자동 업데이트 시작..." >&2
echo "[PRD Hook] 변경 파일 목록:" >&2
echo "$CHANGED_FILES" | while IFS= read -r f; do echo "  - $f" >&2; done

# 변경된 파일 내용 수집 (각 파일 최대 200줄)
FILE_CONTENTS_SECTION=""
while IFS= read -r filepath; do
    if [[ -f "$filepath" ]]; then
        RELATIVE=$(echo "$filepath" | sed "s|$PROJECT_ROOT/||g")
        CONTENT=$(head -200 "$filepath" 2>/dev/null)
        FILE_CONTENTS_SECTION="${FILE_CONTENTS_SECTION}
### ${RELATIVE}
\`\`\`
${CONTENT}
\`\`\`
"
    fi
done <<< "$CHANGED_FILES"

# claude CLI 존재 확인 (실제 실행 가능 여부 검증)
CLAUDE_CMD=""
for cmd in claude "claude.exe"; do
    if "$cmd" --version > /dev/null 2>&1; then
        CLAUDE_CMD="$cmd"
        break
    fi
done
if [[ -z "$CLAUDE_CMD" ]]; then
    echo "[PRD Hook] claude CLI를 찾을 수 없어 PRD 자동 업데이트를 건너뜁니다." >&2
    rm -f "$LOG_FILE"
    exit 0
fi

# 프롬프트 파일 생성 (긴 프롬프트를 파일로 전달)
PROMPT_FILE="$PROJECT_ROOT/.prd_update_prompt.tmp"

cat > "$PROMPT_FILE" << 'PROMPT_EOF'
이번 Claude Code 세션에서 다음 소스 파일들이 수정되었습니다.
변경된 파일의 현재 내용을 검토하고, PRD_영수증_지출관리앱.md 문서를 실제 구현 내용에 맞게 업데이트해 주세요.

PROMPT_EOF

echo "## 변경된 파일 목록" >> "$PROMPT_FILE"
echo "$CHANGED_FILES" >> "$PROMPT_FILE"
echo "" >> "$PROMPT_FILE"
echo "## 각 파일의 현재 내용" >> "$PROMPT_FILE"
echo "$FILE_CONTENTS_SECTION" >> "$PROMPT_FILE"

cat >> "$PROMPT_FILE" << 'PROMPT_EOF'

## PRD 업데이트 지침

아래 섹션 중 변경 내용과 관련된 부분만 선택적으로 업데이트하세요:

1. **섹션 8 (API 명세)**: 실제 구현된 엔드포인트/파라미터/응답이 PRD와 다른 경우 동기화
2. **섹션 11 (기술 스택)**: `requirements.txt` 또는 `package.json` 의존성 변경 시 반영
3. **섹션 12 (디렉토리 구조)**: 새 파일/디렉토리 추가 또는 구조 변경 시 반영
4. **섹션 13 (개발 일정 완료 기준)**: 구현 완료된 기능의 수락 기준 체크박스를 `[ ]` → `[x]`로 업데이트

주의사항:
- PRD의 전체 구조와 형식을 유지하세요
- 변경이 불필요한 섹션은 절대 수정하지 마세요
- 한국어로 작성하세요
- 파일 경로: PRD_영수증_지출관리앱.md
PROMPT_EOF

# claude -p 로 PRD 업데이트 실행
"$CLAUDE_CMD" -p "$(cat "$PROMPT_FILE")" \
    --allowedTools "Read,Edit,Write" \
    --model claude-sonnet-4-6 \
    2>/dev/null

UPDATE_EXIT_CODE=$?

# 임시 파일 정리
rm -f "$PROMPT_FILE"

if [[ $UPDATE_EXIT_CODE -eq 0 ]]; then
    echo "[PRD Hook] PRD 업데이트 완료" >&2
else
    echo "[PRD Hook] PRD 업데이트 중 오류 발생 (exit: $UPDATE_EXIT_CODE)" >&2
fi

# 변경 로그 초기화
rm -f "$LOG_FILE"
