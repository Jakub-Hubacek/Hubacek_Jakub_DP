from enum import Enum as PyEnum

from pydantic import BaseModel, EmailStr
from datetime import datetime


class UserRoleEnum(str, PyEnum):
    operator = "operator"
    admin = "admin"
    manager = "manager"
    maintenance = "maintenance"


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"
    must_change_password: bool = False


class Login(BaseModel):
    email: str
    password: str


class UserBase(BaseModel):
    email: EmailStr
    name: str | None = None
    surname: str | None = None
    role: UserRoleEnum = UserRoleEnum.operator


class UserCreate(UserBase):
    password: str


class UserRoleUpdate(BaseModel):
    role: UserRoleEnum


class UserUpdate(BaseModel):
    name: str | None = None
    surname: str | None = None
    email: EmailStr | None = None


class UserApprove(BaseModel):
    role: UserRoleEnum = UserRoleEnum.operator


class UserRegisterPublic(BaseModel):
    email: EmailStr
    password: str
    name: str
    surname: str


class PasswordResetByAdmin(BaseModel):
    new_password: str


class PasswordChange(BaseModel):
    old_password: str | None = None
    new_password: str


class UserRead(UserBase):
    id: int
    is_approved: bool
    must_change_password: bool = False
    created_at: datetime

    class Config:
        from_attributes = True


class VariableType(str, PyEnum):
    bool_input = "bool_input"
    bool_output = "bool_output"
    float_input = "float_input"
    int_output = "int_output"
    enum_input = "enum_input"
    enum_output = "enum_output"


class DeviceVariableConfig(BaseModel):
    name: str
    label: str
    type: VariableType
    group: str = "default"
    order: int = 0
    unit: str | None = None
    min_value: float | None = None
    max_value: float | None = None
    enum_values: dict[str, str] | None = None
    color_map: dict[str, str] | None = None
    command_name: str | None = None
    true_label: str | None = None
    false_label: str | None = None
    enabled_when: dict | None = None
    invert: bool = False


class PLCDeviceBase(BaseModel):
    aruco_id: int
    name: str
    description: str | None = None
    location: str | None = None
    mqtt_topic: str
    variables_config: list[DeviceVariableConfig] | None = None


class PLCDeviceCreate(PLCDeviceBase):
    pass


class PLCDeviceUpdate(BaseModel):
    name: str | None = None
    description: str | None = None
    location: str | None = None
    mqtt_topic: str | None = None
    variables_config: list[DeviceVariableConfig] | None = None


class PLCDeviceRead(PLCDeviceBase):
    id: int
    is_online: bool
    last_seen: datetime | None
    active_user_name: str | None = None
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class PLCDataPointBase(BaseModel):
    variable_name: str
    value: float | None = None
    value_string: str | None = None
    value_bool: bool | None = None


class PLCDataPointCreate(PLCDataPointBase):
    device_id: int


class PLCDataPointRead(PLCDataPointBase):
    id: int
    device_id: int
    timestamp: datetime

    class Config:
        from_attributes = True


class PLCDeviceWithData(PLCDeviceRead):
    data_points: list[PLCDataPointRead] = []


class DeviceSessionRead(BaseModel):
    id: int
    device_id: int
    user_id: int
    user_email: str
    user_role: str
    started_at: datetime
    is_active: bool

    class Config:
        from_attributes = True


class DeviceOccupancy(BaseModel):
    is_occupied: bool
    session: DeviceSessionRead | None = None


class CommandLogRead(BaseModel):
    id: int
    device_id: int
    user_id: int
    user_email: str
    user_name: str
    device_name: str
    aruco_id: int
    command: str
    payload: str | None = None
    source: str
    success: bool
    timestamp: datetime

    class Config:
        from_attributes = True
