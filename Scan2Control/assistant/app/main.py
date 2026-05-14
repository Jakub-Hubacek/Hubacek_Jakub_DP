from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .routers import chat, kb
from .config import settings
from .database import lifespan

app = FastAPI(
    title="Scan2Control Assistant",
    description="AI Assistant microservice — RAG + Ollama LLM",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(chat.router)
app.include_router(kb.router)


@app.get("/")
async def root():
    return {
        "app": settings.app_name,
        "status": "running",
    }


@app.get("/health")
async def health():
    from datetime import datetime
    return {
        "status": "healthy",
        "timestamp": datetime.now().isoformat(),
    }
