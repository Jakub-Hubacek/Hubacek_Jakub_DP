from fastapi import APIRouter, WebSocket, Depends
from fastapi.responses import JSONResponse
from ..services.line import LineService
from ..services.auth import get_line_operator
from ..models import User
import asyncio


router = APIRouter(prefix="/line", tags=["line"])


@router.get("/state")
async def get_state():
    return JSONResponse(LineService.get_state())


@router.post("/cmd/{action}")
async def command(
    action: str,
    user: User = Depends(get_line_operator),
):
    state = LineService.cmd(action)
    return JSONResponse(state)


@router.websocket("/ws")
async def ws_state(ws: WebSocket):
    await ws.accept()
    try:
        while True:
            await ws.send_json(LineService.get_state())
            await asyncio.sleep(0.5)
    except Exception:
        await ws.close()
