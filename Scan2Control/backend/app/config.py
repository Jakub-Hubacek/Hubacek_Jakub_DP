from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    app_name: str = "S71200-backend"
    env: str = "dev"
    api_host: str = "0.0.0.0"
    api_port: int = 8000
    jwt_secret: str = "change_me"
    jwt_alg: str = "HS256"
    access_token_expire_minutes: int = 1440
    database_url: str = "postgresql+asyncpg://S71200:S71200@db:5432/S71200"
    redis_url: str = "redis://localhost:6379/0"
    tls_cert_path: str | None = None
    tls_key_path: str | None = None
    admin_seed_enabled: bool = True
    admin_email: str = "admin@local.sk"
    admin_password: str = "admin123"
    admin_name: str = "Jakub"
    admin_surname: str = "Hubáček"

    # MQTT konfigurácia
    mqtt_broker_host: str = "localhost"
    mqtt_broker_port: int = 1883
    mqtt_keepalive: int = 60
    mqtt_topic_prefix: str = "plc"

    class Config:
        env_file = ".env"


settings = Settings()
