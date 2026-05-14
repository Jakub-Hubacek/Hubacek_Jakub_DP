from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
from sqlalchemy.orm import sessionmaker, declarative_base
from contextlib import asynccontextmanager
from loguru import logger

from .config import settings

Base = declarative_base()

engine = create_async_engine(
    settings.database_url, echo=True, future=True
)

async_session_factory = sessionmaker(
    bind=engine,
    class_=AsyncSession,
    expire_on_commit=False,
)


async def get_db():
    async with async_session_factory() as session:
        yield session


@asynccontextmanager
async def lifespan(app):
    from . import models  # noqa: F401
    from .services.rag_service import rag_service

    logger.info(">>> ASSISTANT LIFESPAN STARTED")

    async with engine.begin() as conn:
        logger.info(">>> CREATING KB TABLES")
        await conn.run_sync(Base.metadata.create_all)

    logger.info(">>> INITIALIZING CHROMADB")
    rag_service.init_chromadb()

    from .models import KnowledgeBaseEntry
    from sqlalchemy import select, func

    async with async_session_factory() as session:
        count_result = await session.execute(
            select(func.count()).select_from(KnowledgeBaseEntry)
        )
        entry_count = count_result.scalar() or 0

        if entry_count == 0:
            from .seed_kb import DEFAULT_KB_ENTRIES
            logger.info(">>> KB IS EMPTY — SEEDING DEFAULT ENTRIES")
            for title, content, device_aruco_id, device_name in DEFAULT_KB_ENTRIES:
                entry = KnowledgeBaseEntry(
                    title=title,
                    content=content,
                    device_aruco_id=device_aruco_id,
                    device_name=device_name,
                )
                session.add(entry)
            await session.commit()
            logger.info(f">>> SEEDED {len(DEFAULT_KB_ENTRIES)} DEFAULT KB ENTRIES")

    import asyncio
    import httpx

    ollama_url = settings.ollama_url
    embed_model = settings.ollama_embed_model

    logger.info(f">>> WAITING FOR OLLAMA ({ollama_url}) TO BE READY...")
    for attempt in range(1, 31):
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                r = await client.get(f"{ollama_url}/api/tags")
                if r.status_code == 200:
                    models = [m["name"] for m in r.json().get("models", [])]
                    if any(embed_model in m for m in models):
                        logger.info(f">>> OLLAMA READY — embed model '{embed_model}' available")
                        break
                    else:
                        logger.warning(
                            f">>> OLLAMA UP but model '{embed_model}' not found "
                            f"(available: {models}). Attempt {attempt}/30"
                        )
                else:
                    logger.warning(f">>> OLLAMA returned {r.status_code}. Attempt {attempt}/30")
        except Exception as e:
            logger.warning(f">>> OLLAMA NOT READY: {e}. Attempt {attempt}/30")
        if attempt == 30:
            logger.error(">>> OLLAMA NOT READY AFTER 30 ATTEMPTS — continuing without embeddings")
        else:
            await asyncio.sleep(5)

    max_retries = 10
    for attempt in range(1, max_retries + 1):
        try:
            async with async_session_factory() as session:
                result = await session.execute(select(KnowledgeBaseEntry))
                entries = result.scalars().all()
                for entry in entries:
                    rag_service.upsert_entry(
                        entry.id, entry.title, entry.content, entry.device_aruco_id,
                    )
                logger.info(f">>> SYNCED {len(entries)} KB ENTRIES TO CHROMADB")
            break
        except Exception as e:
            logger.warning(f">>> SYNC ATTEMPT {attempt}/{max_retries} FAILED: {e}")
            if attempt == max_retries:
                logger.error(">>> COULD NOT SYNC KB TO CHROMADB — continuing without embeddings")
            else:
                await asyncio.sleep(5)

    yield

    await engine.dispose()
    logger.info(">>> ASSISTANT LIFESPAN ENDED")
