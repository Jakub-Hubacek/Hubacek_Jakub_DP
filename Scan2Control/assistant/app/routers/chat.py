from fastapi import APIRouter, Depends

from ..schemas import ChatRequest, ChatResponse
from ..services.auth import get_current_user, TokenPayload
from ..services.rag_service import rag_service

router = APIRouter(tags=["chat"])


@router.post("/chat", response_model=ChatResponse)
async def chat(
    req: ChatRequest,
    user: TokenPayload = Depends(get_current_user),
):
    reply = await rag_service.chat(
        message=req.message,
        language=req.language,
        device_aruco_id=req.device_aruco_id,
        device_name=req.device_name,
        user_name=req.user_name,
        user_role=req.user_role,
        history=[(m.role, m.content) for m in req.history],
    )
    return ChatResponse(reply=reply)
