from fastapi import APIRouter, HTTPException, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from fastapi.security import OAuth2PasswordRequestForm

from ..schemas import Token, UserRead, UserRegisterPublic, PasswordChange, UserUpdate
from ..services.auth import AuthService, get_current_user
from ..database import get_db
from ..models import User

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/login", response_model=Token)
async def login(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: AsyncSession = Depends(get_db),
):
    user = await AuthService.authenticate(form_data.username, form_data.password, db)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid credentials",
        )
    if not user.is_approved:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account not approved yet",
        )
    token = AuthService.create_token(str(user.id))
    return Token(
        access_token=token,
        must_change_password=user.must_change_password,
    )


@router.post("/change-password")
async def change_password(
    payload: PasswordChange,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Zmena hesla (používateľ si mení sám, napr. po resete adminom)."""
    if payload.old_password is not None:
        if not AuthService.verify_password(payload.old_password, current_user.password_hash):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid old password",
            )
    current_user.password_hash = AuthService.hash_password(payload.new_password)
    current_user.must_change_password = False
    await db.commit()
    return {"detail": "Password changed"}


@router.post("/register", response_model=UserRead, status_code=status.HTTP_201_CREATED)
async def register_user(
    payload: UserRegisterPublic,
    db: AsyncSession = Depends(get_db),
):
    """Verejná registrácia — účet čaká na schválenie adminom."""
    stmt = select(User).where(User.email == payload.email)
    res = await db.execute(stmt)
    existing = res.scalar_one_or_none()
    if existing:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="User with this email already exists",
        )

    user = User(
        email=payload.email,
        name=payload.name,
        surname=payload.surname,
        password_hash=AuthService.hash_password(payload.password),
        role="operator",  # default, admin zmení pri schválení
        is_approved=False,
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)
    return user


@router.post("/logout")
async def logout(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    current_user.last_seen = None
    await db.commit()
    return {"detail": "Logged out"}


@router.get("/me", response_model=UserRead)
async def get_me(current_user: User = Depends(get_current_user)):
    return current_user


@router.put("/me", response_model=UserRead)
async def update_me(
    payload: UserUpdate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    """Používateľ si mení vlastné meno a priezvisko."""
    if payload.name is not None:
        current_user.name = payload.name
    if payload.surname is not None:
        current_user.surname = payload.surname
    await db.commit()
    await db.refresh(current_user)
    return current_user
