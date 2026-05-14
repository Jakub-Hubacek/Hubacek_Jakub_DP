from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
from sqlalchemy.orm import sessionmaker, declarative_base
from contextlib import asynccontextmanager

from .config import settings
from sqlalchemy import select, text
from loguru import logger

DATABASE_URL = settings.database_url

Base = declarative_base()

engine = create_async_engine(
    DATABASE_URL, echo=True, future=True
)

async_session_factory = sessionmaker(
    bind=engine,
    class_=AsyncSession,
    expire_on_commit=False,
)


async def get_db():
    async with async_session_factory() as session:
        yield session


# Alias pre get_session (používané v niektorých routeroch)
get_session = get_db


@asynccontextmanager
async def lifespan(app):
    from . import models
    from .models import User
    from .services.auth import AuthService
    from .services.mqtt_service import mqtt_service

    logger.info(">>> LIFESPAN STARTED")

    async with engine.begin() as conn:
        logger.info(">>> CREATING TABLES")
        await conn.run_sync(Base.metadata.create_all)

    async with engine.begin() as conn:
        logger.info(">>> RUNNING MIGRATIONS")
        result = await conn.execute(text(
            "SELECT column_name FROM information_schema.columns "
            "WHERE table_name = 'users' AND column_name = 'is_approved'"
        ))
        if result.fetchone() is None:
            logger.info(">>> Adding 'is_approved' column to users table")
            await conn.execute(text(
                "ALTER TABLE users ADD COLUMN is_approved BOOLEAN DEFAULT false"
            ))
            await conn.execute(text("UPDATE users SET is_approved = true"))
            logger.info(">>> Existing users marked as approved")

        result = await conn.execute(text(
            "SELECT column_name FROM information_schema.columns "
            "WHERE table_name = 'users' AND column_name = 'name'"
        ))
        if result.fetchone() is None:
            logger.info(">>> Adding 'name' column to users table")
            await conn.execute(text(
                "ALTER TABLE users ADD COLUMN name VARCHAR(100)"
            ))

        result = await conn.execute(text(
            "SELECT column_name FROM information_schema.columns "
            "WHERE table_name = 'users' AND column_name = 'surname'"
        ))
        if result.fetchone() is None:
            logger.info(">>> Adding 'surname' column to users table")
            await conn.execute(text(
                "ALTER TABLE users ADD COLUMN surname VARCHAR(100)"
            ))

        result = await conn.execute(text(
            "SELECT column_name FROM information_schema.columns "
            "WHERE table_name = 'users' AND column_name = 'must_change_password'"
        ))
        if result.fetchone() is None:
            logger.info(">>> Adding 'must_change_password' column to users table")
            await conn.execute(text(
                "ALTER TABLE users ADD COLUMN must_change_password BOOLEAN DEFAULT false"
            ))

        result = await conn.execute(text(
            "SELECT column_name FROM information_schema.columns "
            "WHERE table_name = 'users' AND column_name = 'last_seen'"
        ))
        if result.fetchone() is None:
            logger.info(">>> Adding 'last_seen' column to users table")
            await conn.execute(text(
                "ALTER TABLE users ADD COLUMN last_seen TIMESTAMP"
            ))

    seed_users = [
        {
            "email": settings.admin_email,
            "name": settings.admin_name,
            "surname": settings.admin_surname,
            "password": settings.admin_password,
            "role": "admin",
        },
        {
            "email": "operator@operator.com",
            "name": "Operátor",
            "surname": "Demo",
            "password": "operator",
            "role": "operator",
        },
        {
            "email": "udrzbar@udrzbar.com",
            "name": "Údržbár",
            "surname": "Demo",
            "password": "udrzbar",
            "role": "maintenance",
        },
        {
            "email": "manazer@manazer.com",
            "name": "Manažér",
            "surname": "Demo",
            "password": "manazer",
            "role": "manager",
        },
    ]

    if settings.admin_seed_enabled:
        logger.info(">>> USER SEED CHECK")
        async with async_session_factory() as session:
            for u in seed_users:
                result = await session.execute(
                    select(User).where(User.email == u["email"])
                )
                if result.scalar_one_or_none() is None:
                    user = User(
                        email=u["email"],
                        name=u["name"],
                        surname=u["surname"],
                        password_hash=AuthService.hash_password(u["password"]),
                        role=u["role"],
                        is_approved=True,
                    )
                    session.add(user)
                    logger.info(f">>> CREATED USER: {u['email']} ({u['role']})")
                else:
                    logger.info(f">>> USER {u['email']} ALREADY EXISTS, SKIPPING")
            await session.commit()

    async with async_session_factory() as session:
        from .models import PLCDevice
        _conveyor_config = [
            {"name": "modeAuto", "label": "Auto/Manual", "type": "bool_output",
             "group": "mode", "order": 0, "command_name": "set_mode_auto",
             "color_map": {"true": "green", "false": "amber"}},
            {"name": "state", "label": "Stav", "type": "enum_input",
             "group": "status", "order": 0,
             "enum_values": {"0": "Idle", "10": "Forward", "20": "Dwell", "30": "Backward", "40": "Eject"},
             "color_map": {"0": "grey", "10": "green", "20": "blue", "30": "amber", "40": "orange"}},
            {"name": "movingForward", "label": "Pohyb vpred", "type": "bool_input",
             "group": "belt", "order": 0,
             "color_map": {"true": "green", "false": "grey"},
             "true_label": "Beží", "false_label": "Stojí"},
            {"name": "movingBackward", "label": "Pohyb vzad", "type": "bool_input",
             "group": "belt", "order": 1,
             "color_map": {"true": "green", "false": "grey"},
             "true_label": "Beží", "false_label": "Stojí"},
            {"name": "gate1", "label": "Brána 1", "type": "bool_input",
             "group": "sensors", "order": 0,
             "color_map": {"true": "green", "false": "amber"},
             "true_label": "Voľná", "false_label": "Obsadená"},
            {"name": "gate2", "label": "Brána 2", "type": "bool_input",
             "group": "sensors", "order": 1,
             "color_map": {"true": "green", "false": "amber"},
             "true_label": "Voľná", "false_label": "Obsadená"},
            {"name": "movingForward", "label": "Vpred", "type": "bool_output",
             "group": "control", "order": 0, "command_name": "move_forward",
             "color_map": {"true": "green", "false": "grey"},
             "enabled_when": {"variable": "modeAuto", "equals": False}},
            {"name": "movingBackward", "label": "Vzad", "type": "bool_output",
             "group": "control", "order": 1, "command_name": "move_backward",
             "color_map": {"true": "green", "false": "grey"},
             "enabled_when": {"variable": "modeAuto", "equals": False}},
            {"name": "stopLatched", "label": "Stop", "type": "bool_output",
             "group": "control", "order": 2, "command_name": "stop",
             "color_map": {"true": "red", "false": "grey"}},
            {"name": "_action_start", "label": "Štart", "type": "bool_output",
             "group": "control", "order": 3, "command_name": "start_cycle",
             "color_map": {"true": "green", "false": "grey"}},
        ]

        result = await session.execute(
            select(PLCDevice).where(PLCDevice.aruco_id == 1)
        )
        existing_device = result.scalar_one_or_none()
        if existing_device is None:
            logger.info(">>> SEEDING PLC DEVICE: Dopravník (ArUco ID 1)")
            device = PLCDevice(
                aruco_id=1,
                name="Dopravník",
                description="Dopravníkový pás s dvoma senzormi",
                location="Linka 1",
                mqtt_topic="plc/device_1",
                variables_config=_conveyor_config,
            )
            session.add(device)
            await session.commit()
            logger.info(">>> PLC DEVICE CREATED WITH CONFIG")
        else:
            existing_device.variables_config = _conveyor_config
            await session.commit()
            logger.info(">>> PLC DEVICE ArUco ID 1 CONFIG UPDATED")

    logger.info(">>> STARTING MQTT SERVICE")
    mqtt_service.start()

    yield

    logger.info(">>> STOPPING MQTT SERVICE")
    mqtt_service.stop()

    await engine.dispose()
    logger.info(">>> LIFESPAN ENDED")
