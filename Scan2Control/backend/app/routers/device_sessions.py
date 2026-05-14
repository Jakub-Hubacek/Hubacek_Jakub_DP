"""
Prihlásenie / odhlásenie používateľa z PLC zariadenia.
Maintenance rola nemôže byť odpojená iným používateľom.
"""
from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, and_
from sqlalchemy.orm import selectinload

from ..database import get_db
from ..models import User, PLCDevice, DeviceSession
from ..schemas import DeviceSessionRead, DeviceOccupancy
from ..services.auth import get_current_user, get_line_operator

router = APIRouter(prefix="/devices", tags=["device-sessions"])


def _session_to_read(session: DeviceSession) -> DeviceSessionRead:
    return DeviceSessionRead(
        id=session.id,
        device_id=session.device_id,
        user_id=session.user_id,
        user_email=session.user.email,
        user_role=session.user.role,
        started_at=session.started_at,
        is_active=session.is_active,
    )


@router.get("/{aruco_id}/occupancy", response_model=DeviceOccupancy)
async def check_occupancy(
    aruco_id: int,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_current_user),
):
    """Skontroluj kto je prihlásený na zariadenie."""
    device = await _get_device(db, aruco_id)
    session = await _get_active_session(db, device.id)

    if session is None:
        return DeviceOccupancy(is_occupied=False)

    return DeviceOccupancy(
        is_occupied=True,
        session=_session_to_read(session),
    )


@router.post("/{aruco_id}/login", response_model=DeviceSessionRead)
async def login_to_device(
    aruco_id: int,
    force: bool = False,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_line_operator),
):
    """
    Prihlásenie na zariadenie.
    - Ak je voľné → prihlás.
    - Ak je obsadené maintenance → 409 (nemôže byť odpojený).
    - Ak je obsadené iným a force=True → odpoj predošlého a prihlás.
    - Ak je obsadené iným a force=False → 409 s info kto je prihlásený.
    """
    device = await _get_device(db, aruco_id)
    active = await _get_active_session(db, device.id)

    if active is not None:
        if active.user_id == user.id:
            return _session_to_read(active)

        if active.user.role == "maintenance":
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="maintenance_locked",
            )

        if not force:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="occupied",
                headers={
                    "X-Occupant-Email": active.user.email,
                    "X-Occupant-Role": active.user.role,
                },
            )

        active.is_active = False
        active.ended_at = datetime.utcnow()

    new_session = DeviceSession(
        device_id=device.id,
        user_id=user.id,
    )
    db.add(new_session)
    await db.commit()

    result = await db.execute(
        select(DeviceSession)
        .where(DeviceSession.id == new_session.id)
        .options(
            selectinload(DeviceSession.user),
            selectinload(DeviceSession.device),
        )
    )
    new_session = result.scalar_one()
    return _session_to_read(new_session)


@router.post("/{aruco_id}/logout", response_model=DeviceSessionRead)
async def logout_from_device(
    aruco_id: int,
    db: AsyncSession = Depends(get_db),
    user: User = Depends(get_current_user),
):
    """Odhlásenie z zariadenia."""
    device = await _get_device(db, aruco_id)
    active = await _get_active_session(db, device.id)

    if active is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No active session on this device",
        )

    if active.user_id != user.id and user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Cannot logout another user (admin only)",
        )

    active.is_active = False
    active.ended_at = datetime.utcnow()
    await db.commit()
    await db.refresh(active)
    return _session_to_read(active)


async def _get_device(db: AsyncSession, aruco_id: int) -> PLCDevice:
    result = await db.execute(
        select(PLCDevice).where(PLCDevice.aruco_id == aruco_id)
    )
    device = result.scalar_one_or_none()
    if not device:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Device not found",
        )
    return device


async def _get_active_session(db: AsyncSession, device_id: int) -> DeviceSession | None:
    result = await db.execute(
        select(DeviceSession)
        .where(and_(
            DeviceSession.device_id == device_id,
            DeviceSession.is_active == True,
        ))
        .options(
            selectinload(DeviceSession.user),
            selectinload(DeviceSession.device),
        )
        .limit(1)
    )
    return result.scalar_one_or_none()
