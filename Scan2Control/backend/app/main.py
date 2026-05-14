from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from .routers import auth, users, plc, aruco, device_sessions, command_logs
from .config import settings
from .database import lifespan

app = FastAPI(
    title="PLC MQTT Backend",
    description="FastAPI backend s MQTT pre komunikáciu s PLC",
    version="1.0.0",
    lifespan=lifespan
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(users.router)
app.include_router(plc.router)
app.include_router(aruco.router)
app.include_router(device_sessions.router)
app.include_router(command_logs.router)


@app.get("/")
async def root():
    from .services.mqtt_service import mqtt_service
    return {
        "app": "PLC MQTT Backend",
        "status": "running",
        "env": settings.env,
        "mqtt_connected": mqtt_service.is_connected()
    }


@app.get("/health")
async def health():
    from datetime import datetime
    from .services.mqtt_service import mqtt_service
    return {
        "status": "healthy",
        "mqtt_connected": mqtt_service.is_connected(),
        "timestamp": datetime.now().isoformat()
    }
