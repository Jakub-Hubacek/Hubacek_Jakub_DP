from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from datetime import datetime

from ..database import get_db
from ..models import User
from ..schemas import UserRead, UserCreate, UserRoleUpdate, UserApprove, PasswordResetByAdmin, UserUpdate
from ..services.auth import AuthService, get_manager_or_admin

router = APIRouter(prefix="/users", tags=["users"])


@router.get("/", response_model=list[UserRead])
async def list_users(
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_manager_or_admin),
):
    res = await db.execute(select(User).where(User.is_deleted == False))
    return res.scalars().all()


@router.post("/", response_model=UserRead, status_code=status.HTTP_201_CREATED)
async def create_user(
    payload: UserCreate,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_manager_or_admin),
):
    res = await db.execute(select(User).where(User.email == payload.email))
    if res.scalar_one_or_none():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="User with this email already exists",
        )

    user = User(
        email=payload.email,
        name=payload.name,
        surname=payload.surname,
        password_hash=AuthService.hash_password(payload.password),
        role=payload.role.value,
        is_approved=True,
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)
    return user


@router.get("/pending", response_model=list[UserRead])
async def list_pending_users(
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_manager_or_admin),
):
    """Zoznam neschválených používateľov."""
    res = await db.execute(select(User).where(User.is_approved == False, User.is_deleted == False))
    return res.scalars().all()


@router.post("/{user_id}/approve", response_model=UserRead)
async def approve_user(
    user_id: int,
    payload: UserApprove,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_manager_or_admin),
):
    """Schválenie používateľa + priradenie role."""
    res = await db.execute(select(User).where(User.id == user_id))
    user = res.scalar_one_or_none()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )
    if user.is_approved:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="User is already approved",
        )
    user.is_approved = True
    user.role = payload.role.value
    await db.commit()
    await db.refresh(user)
    return user


@router.put("/{user_id}", response_model=UserRead)
async def update_user(
    user_id: int,
    payload: UserUpdate,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_manager_or_admin),
):
    """Admin aktualizuje údaje používateľa (meno, priezvisko, email)."""
    res = await db.execute(select(User).where(User.id == user_id))
    user = res.scalar_one_or_none()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )
    if payload.name is not None:
        user.name = payload.name
    if payload.surname is not None:
        user.surname = payload.surname
    if payload.email is not None:
        existing = await db.execute(
            select(User).where(User.email == payload.email, User.id != user_id)
        )
        if existing.scalar_one_or_none():
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="User with this email already exists",
            )
        user.email = payload.email
    await db.commit()
    await db.refresh(user)
    return user


@router.put("/{user_id}/role", response_model=UserRead)
async def update_user_role(
    user_id: int,
    payload: UserRoleUpdate,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_manager_or_admin),
):
    res = await db.execute(select(User).where(User.id == user_id))
    user = res.scalar_one_or_none()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )
    user.role = payload.role.value
    await db.commit()
    await db.refresh(user)
    return user


@router.post("/{user_id}/reset-password", response_model=UserRead)
async def reset_user_password(
    user_id: int,
    payload: PasswordResetByAdmin,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_manager_or_admin),
):
    """Admin resetuje heslo používateľa. Používateľ si musí následne zmeniť heslo."""
    res = await db.execute(select(User).where(User.id == user_id))
    user = res.scalar_one_or_none()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )
    user.password_hash = AuthService.hash_password(payload.new_password)
    user.must_change_password = True
    await db.commit()
    await db.refresh(user)
    return user


@router.delete("/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_user(
    user_id: int,
    db: AsyncSession = Depends(get_db),
    _: User = Depends(get_manager_or_admin),
):
    res = await db.execute(select(User).where(User.id == user_id))
    user = res.scalar_one_or_none()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )
    user.is_deleted = True
    user.deleted_at = datetime.utcnow()
    await db.commit()
    return
