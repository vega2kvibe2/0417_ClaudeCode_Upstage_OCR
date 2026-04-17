# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with this repository.

## 프로젝트 개요

Upstage Vision LLM으로 영수증 이미지/PDF를 자동 파싱하여 지출을 관리하는 1일 스프린트 MVP 웹앱. 현재 저장소는 상세 스펙 문서와 테스트용 샘플 영수증 이미지만 포함되어 있으며, 구현 코드는 아직 없음.

## 기술 스택

- **Frontend**: React 18 + Vite 5 + TailwindCSS 3 + Axios
- **Backend**: FastAPI + LangChain + Upstage Document AI (Vision LLM)
- **Storage**: JSON 파일 (`data/expenses.json`) — DB 없음
- **Deployment**: Vercel (frontend + Python serverless backend)
- **External API**: Upstage Vision LLM (`UPSTAGE_API_KEY` — `.env`에 존재)

## 개발 명령어

구현 후 예상 명령어:

```bash
# Backend
cd backend
pip install -r requirements.txt
uvicorn main:app --reload --port 8000

# Frontend
cd frontend
npm install
npm run dev        # 개발 서버 (localhost:5173)
npm run build      # 프로덕션 빌드
npm run preview    # 빌드 결과 로컬 확인

# 테스트
pytest             # 백엔드 테스트
npm test           # 프론트엔드 테스트
```

## 아키텍처

```
React (Vite) → Axios → FastAPI
                          ├── POST /api/upload  → LangChain → Upstage Vision LLM
                          ├── GET  /api/expenses (date filter: ?from=&to=)
                          ├── PUT  /api/expenses/{id}
                          ├── DELETE /api/expenses/{id}
                          └── GET  /api/summary (?month=)
                                    ↓
                             data/expenses.json
```

### 핵심 데이터 흐름

1. 사용자가 영수증 이미지/PDF 업로드
2. 백엔드에서 base64 인코딩 후 Upstage Vision LLM에 전달
3. LangChain이 구조화된 JSON 출력 강제 (store_name, date, items, total_amount 등)
4. 파싱 결과를 프론트에 반환 → 사용자 검토/수정
5. 확정 후 `expenses.json`에 append

### expenses.json 스키마

```json
{
  "id": "uuid-v4",
  "created_at": "ISO8601",
  "store_name": "string",
  "receipt_date": "YYYY-MM-DD",
  "receipt_time": "HH:MM",
  "category": "string",
  "items": [{"name": "string", "quantity": 1, "unit_price": 0, "total_price": 0}],
  "subtotal": 0,
  "discount": 0,
  "tax": 0,
  "total_amount": 0,
  "payment_method": "string",
  "raw_image_path": "uploads/..."
}
```

## 주요 제약사항

- **Vercel 서버리스**: 파일 시스템이 요청 간 유지되지 않으므로 `expenses.json` 영속성 전략 필요 (GitHub 푸시 또는 외부 스토리지 고려)
- **파일 크기**: 영수증 1개당 최대 10MB
- **지원 언어**: 한국어 및 영어 영수증만
- **인증 없음**: 단일 사용자 MVP

## 테스트 데이터

`images/` 디렉토리에 10종 이상의 샘플 영수증 이미지 및 PDF(`images/*.jpg`, `images/*.pdf`) 존재. Upstage OCR 연동 테스트에 활용.

## 참고 문서

- `PRD_영수증_지출관리앱.md` — 전체 요구사항 정의서 (수용 기준 포함)
- `프로그램개요서_영수증_지출관리앱.md` — 아키텍처, API 설계, UI 컴포넌트 트리, 개발 일정

### Commit & Push 규칙
* main branch commit 은 반드시 확인을 받은 후에 해야 합니다. 
* main branch Push도 반드시 확인을 받은 후에 해야 합니다. 알아서 마음대로 push 하면 안됩니다.