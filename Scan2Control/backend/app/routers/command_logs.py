"""
Command Logs Router - história príkazov odoslaných na PLC zariadenia
Prístupné pre admin, manager, maintenance (nie operator)
"""

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import joinedload
from datetime import datetime, timedelta
from typing import List

from ..database import get_session
from ..models import CommandLog, PLCDevice, User
from ..schemas import CommandLogRead
from ..services.auth import get_current_user

router = APIRouter(prefix="/command-logs", tags=["Command Logs"])


def _can_view_logs(user: User):
    """Admin, manager, maintenance môžu vidieť logy"""
    if user.role == "operator":
        raise HTTPException(
            status_code=403,
            detail="Operátor nemá prístup k logom príkazov",
        )
    return user


@router.get("", response_model=List[CommandLogRead])
async def get_command_logs(
    aruco_id: int | None = None,
    user_id: int | None = None,
    command: str | None = None,
    hours: int | None = Query(default=None, ge=1, le=2160),
    limit: int = Query(default=100, ge=1, le=1000),
    offset: int = Query(default=0, ge=0),
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
):
    """Získaj logy príkazov s filtrami"""
    _can_view_logs(current_user)

    query = (
        select(CommandLog)
        .options(joinedload(CommandLog.user), joinedload(CommandLog.device))
    )
    if hours is not None:
        since = datetime.utcnow() - timedelta(hours=hours)
        query = query.where(CommandLog.timestamp >= since)

    if aruco_id is not None:
        device_result = await session.execute(
            select(PLCDevice.id).where(PLCDevice.aruco_id == aruco_id)
        )
        device_db_id = device_result.scalar_one_or_none()
        if device_db_id is None:
            raise HTTPException(status_code=404, detail="Zariadenie nenájdené")
        query = query.where(CommandLog.device_id == device_db_id)

    if user_id is not None:
        query = query.where(CommandLog.user_id == user_id)

    if command is not None:
        query = query.where(CommandLog.command == command)

    query = query.order_by(CommandLog.timestamp.desc()).offset(offset).limit(limit)
    result = await session.execute(query)
    logs = result.scalars().all()

    return [
        CommandLogRead(
            id=log.id,
            device_id=log.device_id,
            user_id=log.user_id,
            user_email=log.user.email if log.user else "unknown",
            user_name=f"{log.user.name or ''} {log.user.surname or ''}".strip() if log.user else "unknown",
            device_name=log.device.name if log.device else "unknown",
            aruco_id=log.device.aruco_id if log.device else 0,
            command=log.command,
            payload=log.payload,
            source=log.source,
            success=log.success,
            timestamp=log.timestamp,
        )
        for log in logs
    ]


@router.get("/device/{aruco_id}", response_model=List[CommandLogRead])
async def get_device_command_logs(
    aruco_id: int,
    hours: int | None = Query(default=None, ge=1, le=2160),
    limit: int = Query(default=100, ge=1, le=1000),
    current_user: User = Depends(get_current_user),
    session: AsyncSession = Depends(get_session),
):
    """Získaj logy príkazov pre konkrétne zariadenie"""
    _can_view_logs(current_user)

    device_result = await session.execute(
        select(PLCDevice).where(PLCDevice.aruco_id == aruco_id)
    )
    device = device_result.scalar_one_or_none()
    if not device:
        raise HTTPException(status_code=404, detail="Zariadenie nenájdené")

    query = (
        select(CommandLog)
        .options(joinedload(CommandLog.user), joinedload(CommandLog.device))
        .where(CommandLog.device_id == device.id)
    )
    if hours is not None:
        since = datetime.utcnow() - timedelta(hours=hours)
        query = query.where(CommandLog.timestamp >= since)
    query = query.order_by(CommandLog.timestamp.desc()).limit(limit)
    result = await session.execute(query)
    logs = result.scalars().all()

    return [
        CommandLogRead(
            id=log.id,
            device_id=log.device_id,
            user_id=log.user_id,
            user_email=log.user.email if log.user else "unknown",
            user_name=f"{log.user.name or ''} {log.user.surname or ''}".strip() if log.user else "unknown",
            device_name=device.name,
            aruco_id=device.aruco_id,
            command=log.command,
            payload=log.payload,
            source=log.source,
            success=log.success,
            timestamp=log.timestamp,
        )
        for log in logs
    ]
