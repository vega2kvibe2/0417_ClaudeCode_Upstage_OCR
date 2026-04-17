import os
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from dotenv import load_dotenv

load_dotenv()

# Vercel 서버리스 환경에서는 /tmp를 데이터 경로로 사용
if os.environ.get("VERCEL"):
    DATA_FILE_PATH = "/tmp/expenses.json"
else:
    DATA_FILE_PATH = os.path.join(os.path.dirname(__file__), "data", "expenses.json")

os.makedirs(os.path.join(os.path.dirname(__file__), "uploads"), exist_ok=True)

app = FastAPI(title="Receipt Expense Tracker API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

from routers import upload, expenses, summary  # noqa: E402

app.include_router(upload.router, prefix="/api")
app.include_router(expenses.router, prefix="/api")
app.include_router(summary.router, prefix="/api")


@app.get("/")
def root():
    return {"message": "Receipt Expense Tracker API is running"}
