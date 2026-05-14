from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from ..database import get_db
from ..models import KnowledgeBaseEntry
from ..schemas import KBEntryCreate, KBEntryUpdate, KBEntryRead
from ..services.auth import get_current_admin, TokenPayload
from ..services.rag_service import rag_service

router = APIRouter(prefix="/kb", tags=["knowledge-base"])


@router.get("", response_model=list[KBEntryRead])
async def list_kb(
    db: AsyncSession = Depends(get_db),
    admin: TokenPayload = Depends(get_current_admin),
):
    result = await db.execute(
        select(KnowledgeBaseEntry).order_by(KnowledgeBaseEntry.updated_at.desc())
    )
    return result.scalars().all()


@router.post("", response_model=KBEntryRead, status_code=201)
async def create_kb_entry(
    data: KBEntryCreate,
    db: AsyncSession = Depends(get_db),
    admin: TokenPayload = Depends(get_current_admin),
):
    entry = KnowledgeBaseEntry(
        title=data.title,
        content=data.content,
        device_aruco_id=data.device_aruco_id,
        device_name=data.device_name,
    )
    db.add(entry)
    await db.commit()
    await db.refresh(entry)
    rag_service.upsert_entry(
        entry.id, entry.title, entry.content, entry.device_aruco_id,
    )
    return entry


@router.post("/upload", response_model=KBEntryRead, status_code=201)
async def upload_kb_entry(
    title: str = Form(...),
    device_aruco_id: int | None = Form(None),
    device_name: str | None = Form(None),
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_db),
    admin: TokenPayload = Depends(get_current_admin),
):
    if not file.filename or not file.filename.endswith(".txt"):
        raise HTTPException(400, "Only .txt files are supported")
    raw = await file.read()
    content = raw.decode("utf-8")

    entry = KnowledgeBaseEntry(
        title=title,
        content=content,
        device_aruco_id=device_aruco_id,
        device_name=device_name,
    )
    db.add(entry)
    await db.commit()
    await db.refresh(entry)
    rag_service.upsert_entry(
        entry.id, entry.title, entry.content, entry.device_aruco_id,
    )
    return entry


@router.put("/{entry_id}", response_model=KBEntryRead)
async def update_kb_entry(
    entry_id: int,
    data: KBEntryUpdate,
    db: AsyncSession = Depends(get_db),
    admin: TokenPayload = Depends(get_current_admin),
):
    result = await db.execute(
        select(KnowledgeBaseEntry).where(KnowledgeBaseEntry.id == entry_id)
    )
    entry = result.scalar_one_or_none()
    if entry is None:
        raise HTTPException(404, "Knowledge base entry not found")

    if data.title is not None:
        entry.title = data.title
    if data.content is not None:
        entry.content = data.content
    if data.device_aruco_id is not None:
        entry.device_aruco_id = data.device_aruco_id
    if data.device_name is not None:
        entry.device_name = data.device_name

    await db.commit()
    await db.refresh(entry)
    rag_service.upsert_entry(
        entry.id, entry.title, entry.content, entry.device_aruco_id,
    )
    return entry


@router.delete("/{entry_id}", status_code=204)
async def delete_kb_entry(
    entry_id: int,
    db: AsyncSession = Depends(get_db),
    admin: TokenPayload = Depends(get_current_admin),
):
    result = await db.execute(
        select(KnowledgeBaseEntry).where(KnowledgeBaseEntry.id == entry_id)
    )
    entry = result.scalar_one_or_none()
    if entry is None:
        raise HTTPException(404, "Knowledge base entry not found")

    await db.delete(entry)
    await db.commit()
    rag_service.delete_entry(entry_id)
