import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer

from ..config import settings

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")


class TokenPayload:
    def __init__(self, user_id: int, role: str | None = None):
        self.user_id = user_id
        self.role = role


def decode_token(token: str) -> TokenPayload:
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret,
            algorithms=[settings.jwt_alg],
        )
    except jwt.ExpiredSignatureError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Token expired")
    except jwt.PyJWTError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid token")

    user_id = payload.get("sub")
    if user_id is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid token payload")

    return TokenPayload(
        user_id=int(user_id),
        role=payload.get("role"),
    )


def get_current_user(token: str = Depends(oauth2_scheme)) -> TokenPayload:
    return decode_token(token)


def get_current_admin(user: TokenPayload = Depends(get_current_user)) -> TokenPayload:
    if user.role is not None and user.role != "admin":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Admin role required")
    return user
