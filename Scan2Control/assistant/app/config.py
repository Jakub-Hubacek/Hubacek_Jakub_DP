from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    app_name: str = "Scan2Control-Assistant"
    env: str = "dev"

    jwt_secret: str = "change_me"
    jwt_alg: str = "HS256"

    database_url: str = "postgresql+asyncpg://assistant:assistant@assistant-db:5432/assistant"

    ollama_url: str = "http://ollama:11434"
    ollama_embed_model: str = "nomic-embed-text"

    anthropic_api_key: str = ""
    claude_model: str = "claude-haiku-4-5-20251001"

    chroma_persist_dir: str = "/data/chromadb"

    class Config:
        env_file = ".env"


settings = Settings()
