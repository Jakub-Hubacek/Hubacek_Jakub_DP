from datetime import datetime, timedelta, timezone
import jwt
import bcrypt

from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from ..config import settings
from ..database import get_db
from ..models import User

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")


class AuthService:
    @staticmethod
    def hash_password(pw: str) -> str:
        return bcrypt.hashpw(pw.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")

    @staticmethod
    def verify_password(pw: str, ph: str) -> bool:
        try:
            return bcrypt.checkpw(pw.encode("utf-8"), ph.encode("utf-8"))
        except (ValueError, TypeError):
            return False

    @staticmethod
    def create_token(sub: str) -> str:
        exp = datetime.utcnow() + timedelta(
            minutes=settings.access_token_expire_minutes
        )
        payload = {"sub": sub, "exp": exp}
        return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_alg)

    @staticmethod
    def decode_token(token: str) -> dict:
        try:
            payload = jwt.decode(
                token,
                settings.jwt_secret,
                algorithms=[settings.jwt_alg],
            )
            return payload
        except jwt.ExpiredSignatureError:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Token expired",
            )
        except jwt.PyJWTError:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid token",
            )

    @staticmethod
    async def authenticate(email: str, password: str, db: AsyncSession):
        result = await db.execute(select(User).where(User.email == email, User.is_deleted == False))
        user = result.scalar_one_or_none()
        if not user:
            return None
        if not AuthService.verify_password(password, user.password_hash):
            return None
        return user


async def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: AsyncSession = Depends(get_db),
) -> User:
    payload = AuthService.decode_token(token)
    user_id = payload.get("sub")

    if user_id is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token payload",
        )

    result = await db.execute(select(User).where(User.id == int(user_id), User.is_deleted == False))
    user = result.scalar_one_or_none()

    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found",
        )

    now = datetime.utcnow()
    if user.last_seen is None or (now - user.last_seen).total_seconds() > 5:
        user.last_seen = now
        await db.commit()

    return user


def _ensure_role(user: User, allowed_roles: set[str]):
    if user.role not in allowed_roles:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Insufficient role: required {allowed_roles}, have '{user.role}'",
        )


async def get_current_admin(user: User = Depends(get_current_user)) -> User:
    """Len admin"""
    _ensure_role(user, {"admin"})
    return user


async def get_line_operator(user: User = Depends(get_current_user)) -> User:
    """Kto smie ovládať linku: operator, admin, maintenance"""
    _ensure_role(user, {"operator", "admin", "maintenance"})
    return user


async def get_manager_or_admin(user: User = Depends(get_current_user)) -> User:
    """Kto smie vidieť históriu / stav: manager, admin"""
    _ensure_role(user, {"manager", "admin"})
    return user


async def get_admin_or_maintenance(user: User = Depends(get_current_user)) -> User:
    """Kto smie spravovať zariadenia (CRUD): admin, maintenance"""
    _ensure_role(user, {"admin", "maintenance"})
    return user
