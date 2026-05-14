"""
PLC Router - REST a WebSocket endpointy pre komunikáciu s viacerými PLC zariadeniami
Každé zariadenie je identifikované ArUco ID (0-249)
"""

from fastapi import APIRouter, WebSocket, WebSocketDisconnect, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from datetime import datetime, timedelta
from typing import List
import asyncio
import json
from loguru import logger

from ..database import get_session, get_db
from ..models import PLCDevice, PLCDataPoint, CommandLog, DeviceSession
from ..schemas import (
    PLCDeviceCreate, PLCDeviceUpdate, PLCDeviceRead, PLCDeviceWithData,
    PLCDataPointRead,
)
from ..services.mqtt_service import mqtt_service
from ..services.auth import get_current_user, get_line_operator, get_admin_or_maintenance, AuthService
from ..models import User

router = APIRouter(prefix="/plc", tags=["PLC"])

# Aktívne WebSocket connections
active_ws_connections: List[WebSocket] = []


@router.get("/devices", response_model=List[PLCDeviceRead])
async def list_devices(session: AsyncSession = Depends(get_session)):
    """Získaj zoznam všetkých PLC zariadení"""
    result = await session.execute(select(PLCDevice).order_by(PLCDevice.aruco_id))
    devices = result.scalars().all()

    sessions_result = await session.execute(
        select(DeviceSession)
        .where(DeviceSession.is_active == True)
        .options(selectinload(DeviceSession.user))
    )
    active_sessions = {s.device_id: s for s in sessions_result.scalars().all()}

    for device in devices:
        mqtt_data = mqtt_service.get_device_data(device.aruco_id)
        device.is_online = bool(mqtt_data and mqtt_data.get("is_online"))
        active = active_sessions.get(device.id)
        if active:
            name = f"{active.user.name or ''} {active.user.surname or ''}".strip()
            device.active_user_name = name or active.user.email
        else:
            device.active_user_name = None

    return devices


@router.post("/devices", response_model=PLCDeviceRead)
async def create_device(
    device: PLCDeviceCreate,
    session: AsyncSession = Depends(get_session),
    _: User = Depends(get_admin_or_maintenance),
):
    """Vytvor nové PLC zariadenie"""
    # Validuj ArUco ID rozsah
    if not 0 <= device.aruco_id <= 249:
        raise HTTPException(
            status_code=400,
            detail="ArUco ID musí byť v rozsahu 0-249 (5x5 dictionary)"
        )

    # Skontroluj či ArUco ID už neexistuje
    existing = await session.execute(
        select(PLCDevice).where(PLCDevice.aruco_id == device.aruco_id)
    )
    if existing.scalar_one_or_none():
        raise HTTPException(
            status_code=400,
            detail=f"Zariadenie s ArUco ID {device.aruco_id} už existuje"
        )

    device_data = device.model_dump()
    if device_data.get("variables_config"):
        device_data["variables_config"] = [
            v.model_dump() if hasattr(v, 'model_dump') else v
            for v in device_data["variables_config"]
        ]

    db_device = PLCDevice(**device_data)
    session.add(db_device)
    await session.commit()
    await session.refresh(db_device)

    logger.info(f"Created PLC device: {db_device.name} (ArUco ID: {db_device.aruco_id})")
    return db_device


@router.get("/devices/{aruco_id}", response_model=PLCDeviceWithData)
async def get_device(
    aruco_id: int,
    session: AsyncSession = Depends(get_session)
):
    """Získaj detail zariadenia podľa ArUco ID vrátane dát"""
    result = await session.execute(
        select(PLCDevice)
        .where(PLCDevice.aruco_id == aruco_id)
        .options(selectinload(PLCDevice.data_points))
    )
    device = result.scalar_one_or_none()

    if not device:
        raise HTTPException(status_code=404, detail="Zariadenie nenájdené")

    mqtt_data = mqtt_service.get_device_data(aruco_id)
    device.is_online = bool(mqtt_data and mqtt_data.get("is_online"))

    return device


@router.put("/devices/{aruco_id}", response_model=PLCDeviceRead)
async def update_device(
    aruco_id: int,
    device_update: PLCDeviceUpdate,
    session: AsyncSession = Depends(get_session),
    _: User = Depends(get_admin_or_maintenance),
):
    """Aktualizuj PLC zariadenie"""
    result = await session.execute(
        select(PLCDevice).where(PLCDevice.aruco_id == aruco_id)
    )
    device = result.scalar_one_or_none()

    if not device:
        raise HTTPException(status_code=404, detail="Zariadenie nenájdené")

    # Aktualizuj len poskytnuté hodnoty
    update_data = device_update.model_dump(exclude_unset=True)
    if "variables_config" in update_data and update_data["variables_config"]:
        update_data["variables_config"] = [
            v if isinstance(v, dict) else v.model_dump()
            for v in update_data["variables_config"]
        ]
    for key, value in update_data.items():
        setattr(device, key, value)

    device.updated_at = datetime.utcnow()
    await session.commit()
    await session.refresh(device)

    logger.info(f"Updated PLC device: {device.name} (ArUco ID: {aruco_id})")
    return device


@router.delete("/devices/{aruco_id}")
async def delete_device(
    aruco_id: int,
    session: AsyncSession = Depends(get_session),
    _: User = Depends(get_admin_or_maintenance),
):
    """Vymaž PLC zariadenie"""
    result = await session.execute(
        select(PLCDevice).where(PLCDevice.aruco_id == aruco_id)
    )
    device = result.scalar_one_or_none()

    if not device:
        raise HTTPException(status_code=404, detail="Zariadenie nenájdené")

    await session.delete(device)
    await session.commit()

    logger.info(f"Deleted PLC device: ArUco ID {aruco_id}")
    return {"message": f"Zariadenie s ArUco ID {aruco_id} bolo vymazané"}


@router.get("/devices/{aruco_id}/data")
async def get_device_data(aruco_id: int):
    """Získaj aktuálne MQTT dáta pre zariadenie"""
    if not 0 <= aruco_id <= 249:
        raise HTTPException(status_code=400, detail="ArUco ID musí byť v rozsahu 0-249")

    data = mqtt_service.get_device_data(aruco_id)

    if not data:
        return {
            "aruco_id": aruco_id,
            "warning": "Žiadne dáta - zariadenie ešte nekomunikovalo",
            "mqtt_connected": mqtt_service.is_connected()
        }

    return {
        "data": data,
        "mqtt_connected": mqtt_service.is_connected()
    }


@router.get("/devices/{aruco_id}/history", response_model=List[PLCDataPointRead])
async def get_device_history(
    aruco_id: int,
    limit: int = 100,
    session: AsyncSession = Depends(get_session)
):
    """Získaj históriu dát zariadenia"""
    result = await session.execute(
        select(PLCDevice).where(PLCDevice.aruco_id == aruco_id)
    )
    device = result.scalar_one_or_none()

    if not device:
        raise HTTPException(status_code=404, detail="Zariadenie nenájdené")

    result = await session.execute(
        select(PLCDataPoint)
        .where(PLCDataPoint.device_id == device.id)
        .order_by(PLCDataPoint.timestamp.desc())
        .limit(limit)
    )
    return result.scalars().all()


@router.post("/devices/{aruco_id}/command/{command}")
async def send_device_command(
    aruco_id: int,
    command: str,
    value: dict = None,
    user: User = Depends(get_line_operator),
    session: AsyncSession = Depends(get_session),
):
    """Pošli príkaz konkrétnemu zariadeniu cez MQTT"""
    if not 0 <= aruco_id <= 249:
        raise HTTPException(status_code=400, detail="ArUco ID musí byť v rozsahu 0-249")

    payload = value or {}
    payload["command"] = command

    success = mqtt_service.publish_to_device(aruco_id, f"commands/{command}", payload)

    device_result = await session.execute(
        select(PLCDevice).where(PLCDevice.aruco_id == aruco_id)
    )
    device = device_result.scalar_one_or_none()
    if device:
        log_entry = CommandLog(
            device_id=device.id,
            user_id=user.id,
            command=command,
            payload=json.dumps(value) if value else None,
            source="rest",
            success=success,
        )
        session.add(log_entry)
        await session.commit()

    return {
        "success": success,
        "aruco_id": aruco_id,
        "command": command,
        "message": f"Command '{command}' {'odoslaný' if success else 'zlyhal'}",
        "timestamp": datetime.now().isoformat()
    }


@router.get("/stats")
async def get_stats(
    session: AsyncSession = Depends(get_session),
    _: User = Depends(get_current_user),
):
    """Dashboard štatistiky: stroje a používatelia"""
    total_result = await session.execute(select(func.count(PLCDevice.id)))
    machines_total = total_result.scalar() or 0
    online_ids = set(mqtt_service.get_online_devices())
    machines_online = len(online_ids)
    machines_offline = machines_total - machines_online

    five_min_ago = datetime.utcnow() - timedelta(seconds=10)
    users_total_result = await session.execute(
        select(func.count(User.id)).where(User.is_deleted == False, User.is_approved == True)
    )
    users_total = users_total_result.scalar() or 0
    users_online_result = await session.execute(
        select(func.count(User.id)).where(
            User.is_deleted == False,
            User.is_approved == True,
            User.last_seen >= five_min_ago,
        )
    )
    users_online = users_online_result.scalar() or 0

    return {
        "machines_total": machines_total,
        "machines_online": machines_online,
        "machines_offline": machines_offline,
        "users_total": users_total,
        "users_online": users_online,
        "users_offline": users_total - users_online,
    }


@router.get("/health")
async def plc_health():
    """Health check pre PLC/MQTT spojenie"""
    return {
        "status": "healthy" if mqtt_service.is_connected() else "disconnected",
        "mqtt_connected": mqtt_service.is_connected(),
        "device_count": len(mqtt_service.get_all_devices_data()),
        "online_devices": mqtt_service.get_online_devices(),
        "timestamp": datetime.now().isoformat()
    }


@router.get("/data")
async def get_all_plc_data():
    """Získaj dáta všetkých zariadení"""
    return mqtt_service.get_data()


@router.get("/online")
async def get_online_devices():
    """Získaj zoznam online zariadení"""
    online_ids = mqtt_service.get_online_devices()
    devices_data = mqtt_service.get_all_devices_data()

    return {
        "online_devices": [
            devices_data[aruco_id]
            for aruco_id in online_ids
            if aruco_id in devices_data
        ],
        "count": len(online_ids),
        "mqtt_connected": mqtt_service.is_connected()
    }


@router.websocket("/ws")
async def websocket_all_devices(websocket: WebSocket):
    """WebSocket pre real-time updates všetkých zariadení"""
    await websocket.accept()
    active_ws_connections.append(websocket)
    logger.info(f"WebSocket connected (all devices). Total: {len(active_ws_connections)}")

    try:
        await websocket.send_json(mqtt_service.get_data())

        while True:
            try:
                await websocket.send_json(mqtt_service.get_data())
                await asyncio.sleep(0.5)
            except Exception as e:
                logger.error(f"WebSocket send error: {e}")
                break

    except WebSocketDisconnect:
        if websocket in active_ws_connections:
            active_ws_connections.remove(websocket)
        logger.info(f"WebSocket disconnected. Total: {len(active_ws_connections)}")

    except Exception as e:
        logger.error(f"WebSocket error: {e}")
        if websocket in active_ws_connections:
            active_ws_connections.remove(websocket)


@router.websocket("/ws/{aruco_id}")
async def websocket_single_device(websocket: WebSocket, aruco_id: int, token: str = None):
    """WebSocket pre real-time updates konkrétneho zariadenia (event-driven)"""
    if not 0 <= aruco_id <= 249:
        await websocket.close(code=1008, reason="Invalid ArUco ID")
        return

    await websocket.accept()

    ws_user_id: int | None = None
    ws_device_db_id: int | None = None
    if token:
        try:
            payload = AuthService.decode_token(token)
            ws_user_id = int(payload.get("sub")) if payload.get("sub") else None
        except Exception:
            pass

    logger.info(f"WebSocket connected for device {aruco_id} (user_id={ws_user_id})")

    queue: asyncio.Queue = asyncio.Queue()

    def on_mqtt_update(updated_aruco_id: int, data: dict):
        if updated_aruco_id == aruco_id:
            queue.put_nowait(data)

    mqtt_service.subscribe_to_updates(on_mqtt_update)

    async def _log_ws_command(command: str, value, success: bool):
        if ws_user_id is None:
            return
        try:
            async for db in get_db():
                nonlocal ws_device_db_id
                if ws_device_db_id is None:
                    result = await db.execute(
                        select(PLCDevice.id).where(PLCDevice.aruco_id == aruco_id)
                    )
                    ws_device_db_id = result.scalar_one_or_none()
                if ws_device_db_id is not None:
                    log_entry = CommandLog(
                        device_id=ws_device_db_id,
                        user_id=ws_user_id,
                        command=command,
                        payload=json.dumps(value) if value is not None else None,
                        source="websocket",
                        success=success,
                    )
                    db.add(log_entry)
                    await db.commit()
                break
        except Exception as e:
            logger.warning(f"Failed to log WS command: {e}")

    _device_config = None
    try:
        async for db in get_db():
            result = await db.execute(
                select(PLCDevice).where(PLCDevice.aruco_id == aruco_id)
            )
            db_device = result.scalar_one_or_none()
            if db_device:
                _device_config = db_device.variables_config
                if ws_device_db_id is None:
                    ws_device_db_id = db_device.id
            break
    except Exception as e:
        logger.warning(f"WS: Failed to load device config: {e}")

    async def send_updates():
        """Task pre posielanie MQTT updatov klientovi"""
        data = mqtt_service.get_device_data(aruco_id)
        initial = data or {"aruco_id": aruco_id, "status": "waiting"}
        if _device_config is not None:
            initial["variables_config"] = _device_config
        await websocket.send_json(initial)

        while True:
            try:
                update = await asyncio.wait_for(queue.get(), timeout=5.0)
                await websocket.send_json(update)
            except asyncio.TimeoutError:
                await websocket.send_json({"heartbeat": True})

    _valid_commands: dict[str, dict] = {}
    if _device_config:
        for var_cfg in _device_config:
            if var_cfg.get("type", "").endswith("_output"):
                cmd = var_cfg.get("command_name") or var_cfg.get("name")
                if cmd:
                    _valid_commands[cmd] = var_cfg

    def _validate_command(command: str, value) -> str | None:
        if not _valid_commands:
            return None
        cfg = _valid_commands.get(command)
        if cfg is None:
            return f"Unknown command: {command}"
        var_type = cfg.get("type", "")
        if var_type == "int_output" and value is not None:
            try:
                v = float(value)
                min_v = cfg.get("min_value")
                max_v = cfg.get("max_value")
                if min_v is not None and v < min_v:
                    return f"Value {v} below min {min_v}"
                if max_v is not None and v > max_v:
                    return f"Value {v} above max {max_v}"
            except (TypeError, ValueError):
                return f"Invalid numeric value: {value}"
        if var_type == "enum_output" and value is not None:
            enum_vals = cfg.get("enum_values", {})
            if str(value) not in enum_vals:
                return f"Invalid enum value: {value}"
        return None

    async def receive_commands():
        """Task pre prijímanie príkazov od klienta"""
        while True:
            raw = await websocket.receive_text()
            try:
                msg = json.loads(raw)
                command = msg.get("command")
                if command:
                    value = msg.get("value")

                    error = _validate_command(command, value)
                    if error:
                        await websocket.send_json({
                            "command_ack": True,
                            "command": command,
                            "success": False,
                            "error": error,
                        })
                        logger.warning(f"WS command rejected for device {aruco_id}: {error}")
                        continue

                    payload = {"command": command}
                    if value is not None:
                        payload["value"] = value
                    success = mqtt_service.publish_to_device(
                        aruco_id, f"commands/{command}", payload
                    )
                    await websocket.send_json({
                        "command_ack": True,
                        "command": command,
                        "value": value,
                        "success": success,
                    })
                    logger.info(f"WS command '{command}' (value={value}) for device {aruco_id}: {'ok' if success else 'failed'}")
                    await _log_ws_command(command, value, success)
            except json.JSONDecodeError:
                logger.warning(f"WS: Invalid JSON from client: {raw}")

    try:
        send_task = asyncio.create_task(send_updates())
        recv_task = asyncio.create_task(receive_commands())
        done, pending = await asyncio.wait(
            [send_task, recv_task], return_when=asyncio.FIRST_COMPLETED
        )
        for task in pending:
            task.cancel()

    except WebSocketDisconnect:
        logger.info(f"WebSocket disconnected for device {aruco_id}")

    except Exception as e:
        logger.error(f"WebSocket error: {e}")

    finally:
        mqtt_service.unsubscribe_from_updates(on_mqtt_update)
