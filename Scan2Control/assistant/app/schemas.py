from pydantic import BaseModel
from datetime import datetime


class ChatMessageItem(BaseModel):
    role: str
    content: str

class ChatRequest(BaseModel):
    message: str
    language: str = "sk"
    device_aruco_id: int | None = None
    device_name: str | None = None
    user_name: str | None = None
    user_role: str | None = None
    history: list[ChatMessageItem] = []


class ChatResponse(BaseModel):
    reply: str


class KBEntryCreate(BaseModel):
    title: str
    content: str
    device_aruco_id: int | None = None
    device_name: str | None = None


class KBEntryUpdate(BaseModel):
    title: str | None = None
    content: str | None = None
    device_aruco_id: int | None = None
    device_name: str | None = None


class KBEntryRead(BaseModel):
    id: int
    title: str
    content: str
    device_aruco_id: int | None = None
    device_name: str | None = None
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True
