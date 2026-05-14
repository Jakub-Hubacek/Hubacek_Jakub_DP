from enum import Enum as PyEnum

from sqlalchemy.orm import relationship, Mapped, mapped_column
from sqlalchemy import String, Integer, DateTime, ForeignKey, Boolean, Text, Float, JSON
from datetime import datetime
from .database import Base


class UserRole(str, PyEnum):
    operator = "operator"
    admin = "admin"
    manager = "manager"
    maintenance = "maintenance"


class User(Base):
    __tablename__ = "users"
    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    email: Mapped[str] = mapped_column(String(255), unique=True, index=True)
    name: Mapped[str | None] = mapped_column(String(100), nullable=True)
    surname: Mapped[str | None] = mapped_column(String(100), nullable=True)
    password_hash: Mapped[str] = mapped_column(String(255))
    role: Mapped[str] = mapped_column(String(32), default=UserRole.operator.value)
    is_approved: Mapped[bool] = mapped_column(Boolean, default=False)
    must_change_password: Mapped[bool] = mapped_column(Boolean, default=False)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow)
    last_seen: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)


class PLCDevice(Base):
    """
    PLC zariadenie identifikované ArUco kódom (5x5, rozsah 0-249)
    """
    __tablename__ = "plc_devices"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    aruco_id: Mapped[int] = mapped_column(Integer, unique=True, index=True)
    name: Mapped[str] = mapped_column(String(100))
    description: Mapped[str | None] = mapped_column(String(500), nullable=True)
    location: Mapped[str | None] = mapped_column(String(200), nullable=True)

    # MQTT topic prefix pre toto zariadenie (napr. "plc/device_42")
    mqtt_topic: Mapped[str] = mapped_column(String(100))

    # Stav zariadenia
    is_online: Mapped[bool] = mapped_column(Boolean, default=False)
    last_seen: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)

    # Konfigurácia - aké premenné má toto PLC
    # JSON: {"temperature": {"unit": "°C", "min": 0, "max": 100}, "pressure": {...}}
    variables_config: Mapped[dict | None] = mapped_column(JSON, nullable=True)

    created_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    data_points = relationship("PLCDataPoint", back_populates="device", cascade="all, delete-orphan")


class PLCDataPoint(Base):
    """
    Aktuálne hodnoty premenných z PLC
    """
    __tablename__ = "plc_data_points"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    device_id: Mapped[int] = mapped_column(ForeignKey("plc_devices.id"), index=True)

    variable_name: Mapped[str] = mapped_column(String(64), index=True)
    value: Mapped[float | None] = mapped_column(Float, nullable=True)
    value_string: Mapped[str | None] = mapped_column(String(255), nullable=True)  # Pre non-numeric hodnoty
    value_bool: Mapped[bool | None] = mapped_column(Boolean, nullable=True)

    timestamp: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow, index=True)

    device = relationship("PLCDevice", back_populates="data_points")


class DeviceSession(Base):
    """
    Aktívne prihlásenie používateľa na zariadenie.
    Len jeden aktívny session per device.
    """
    __tablename__ = "device_sessions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    device_id: Mapped[int] = mapped_column(ForeignKey("plc_devices.id"), index=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    started_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow)
    ended_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)

    device = relationship("PLCDevice")
    user = relationship("User")


class CommandLog(Base):
    """Log všetkých príkazov odoslaných na PLC zariadenia"""
    __tablename__ = "command_logs"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    device_id: Mapped[int] = mapped_column(ForeignKey("plc_devices.id"), index=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    command: Mapped[str] = mapped_column(String(100))
    payload: Mapped[str | None] = mapped_column(Text, nullable=True)
    source: Mapped[str] = mapped_column(String(20), default="rest")
    success: Mapped[bool] = mapped_column(Boolean, default=True)
    timestamp: Mapped[datetime] = mapped_column(DateTime, default=datetime.utcnow, index=True)

    device = relationship("PLCDevice")
    user = relationship("User")
