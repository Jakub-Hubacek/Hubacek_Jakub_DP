"""
MQTT Service pre komunikáciu s viacerými PLC zariadeniami
Prijíma real-time dáta z PLC cez MQTT broker
Každé zariadenie je identifikované ArUco ID (0-249)
"""

import paho.mqtt.client as mqtt
import json
from datetime import datetime
from typing import Dict, List, Callable, Any
from loguru import logger

from ..config import settings


ONLINE_THRESHOLD_SECONDS = 90


class DeviceData:
    """Trieda pre uloženie dát jedného PLC zariadenia"""
    def __init__(self, aruco_id: int):
        self.aruco_id = aruco_id
        self.timestamp: str | None = None
        self.last_seen: datetime | None = None
        # Dynamické premenné - name -> value
        self.variables: Dict[str, Any] = {}

    def update_variable(self, name: str, value: Any):
        """Aktualizuj hodnotu premennej"""
        self.variables[name] = value
        self.timestamp = datetime.now().isoformat()
        self.last_seen = datetime.now()

    @property
    def is_online(self) -> bool:
        if self.last_seen is None:
            return False
        return (datetime.now() - self.last_seen).total_seconds() < ONLINE_THRESHOLD_SECONDS

    def to_dict(self) -> Dict:
        return {
            "aruco_id": self.aruco_id,
            "timestamp": self.timestamp,
            "is_online": self.is_online,
            "last_seen": self.last_seen.isoformat() if self.last_seen else None,
            "variables": self.variables,
        }


class MQTTService:
    """
    MQTT Service singleton pre komunikáciu s viacerými PLC zariadeniami
    Topic formát: {prefix}/device_{aruco_id}/{variable_name}
    Napr: plc/device_42/temperature
    """
    _instance = None
    _initialized = False

    def __new__(cls):
        if cls._instance is None:
            cls._instance = super().__new__(cls)
        return cls._instance

    def __init__(self):
        if MQTTService._initialized:
            return

        self.client: mqtt.Client | None = None
        self.connected: bool = False
        # Slovník zariadení: aruco_id -> DeviceData
        self._devices: Dict[int, DeviceData] = {}
        self._subscribers: List[Callable[[int, Dict], None]] = []
        MQTTService._initialized = True

    def _get_or_create_device(self, aruco_id: int) -> DeviceData:
        """Získaj alebo vytvor DeviceData pre dané aruco_id"""
        if aruco_id not in self._devices:
            self._devices[aruco_id] = DeviceData(aruco_id)
            logger.info(f"MQTT: Created new device data for ArUco ID {aruco_id}")
        return self._devices[aruco_id]

    def _on_connect(self, client, userdata, flags, rc, properties=None):
        """Callback pri pripojení k MQTT brokeru"""
        if rc == 0:
            logger.info("MQTT: Connected to broker")
            self.connected = True

            # Subscribe na všetky PLC topics
            topic = f"{settings.mqtt_topic_prefix}/#"
            client.subscribe(topic)
            logger.info(f"MQTT: Subscribed to {topic}")
        else:
            logger.error(f"MQTT: Connection failed, return code {rc}")

    def _on_disconnect(self, client, userdata, disconnect_flags, rc, properties=None):
        """Callback pri odpojení od MQTT brokera"""
        logger.warning(f"MQTT: Disconnected from broker (rc={rc})")
        self.connected = False

    def _on_message(self, client, userdata, msg):
        """
        Callback pri prijatí MQTT správy
        Očakávaný formát topicu: {prefix}/device_{aruco_id}/{variable_name}
        Alebo: {prefix}/device_{aruco_id}/data (pre hromadné dáta)
        """
        try:
            topic = msg.topic
            payload = json.loads(msg.payload.decode())

            logger.info(f"MQTT: Received {topic} = {payload}")

            prefix = settings.mqtt_topic_prefix
            topic_parts = topic.replace(f"{prefix}/", "").split("/")

            if len(topic_parts) >= 2:
                device_part = topic_parts[0]

                # Extrahuj aruco_id z device_XX
                if device_part.startswith("device_"):
                    try:
                        aruco_id = int(device_part.replace("device_", ""))

                        # Validuj rozsah ArUco ID (5x5 dictionary: 0-249)
                        if 0 <= aruco_id <= 249:
                            device = self._get_or_create_device(aruco_id)
                            variable_name = "/".join(topic_parts[1:])

                            # Ignoruj command echo — príkazy odoslané backendom
                            if variable_name.startswith("commands/"):
                                logger.debug(f"MQTT: Ignoring command echo: {variable_name}")
                                return
                            if variable_name == "status" and isinstance(payload, dict):
                                # Online/offline status z Node-RED — only update last_seen on explicit online
                                if payload.get("online") is not False:
                                    device.last_seen = datetime.now()
                            elif variable_name == "data" and isinstance(payload, dict):
                                # Hromadná aktualizácia viacerých premenných
                                for var_name, var_value in payload.items():
                                    if var_name != "timestamp":
                                        device.update_variable(var_name, var_value)
                            else:
                                # Jednotlivá premenná
                                value = payload.get("value", payload)
                                device.update_variable(variable_name, value)

                            # Notifikuj subscribers
                            self._notify_subscribers(aruco_id, device.to_dict())
                        else:
                            logger.warning(f"MQTT: ArUco ID {aruco_id} out of range (0-249)")
                    except ValueError:
                        logger.warning(f"MQTT: Invalid device format: {device_part}")
            else:
                # Legacy formát - single device (spätná kompatibilita)
                logger.debug(f"MQTT: Legacy topic format: {topic}")

        except json.JSONDecodeError as e:
            logger.error(f"MQTT: JSON decode error: {e}")
        except Exception as e:
            logger.error(f"MQTT: Error processing message: {e}")

    def _notify_subscribers(self, aruco_id: int, data: Dict):
        """Notifikuj všetkých subscribers o zmene dát zariadenia"""
        for callback in self._subscribers:
            try:
                callback(aruco_id, data)
            except Exception as e:
                logger.error(f"MQTT: Subscriber callback error: {e}")

    def subscribe_to_updates(self, callback: Callable[[int, Dict], None]):
        """Pridaj callback pre real-time updates (aruco_id, data)"""
        self._subscribers.append(callback)

    def unsubscribe_from_updates(self, callback: Callable[[int, Dict], None]):
        """Odstráň callback"""
        if callback in self._subscribers:
            self._subscribers.remove(callback)

    def start(self):
        """Spusti MQTT klienta"""
        try:
            # Vytvor MQTT klienta (verzia 2.x API)
            self.client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
            self.client.on_connect = self._on_connect
            self.client.on_disconnect = self._on_disconnect
            self.client.on_message = self._on_message

            # Pripoj sa k brokeru
            logger.info(f"MQTT: Connecting to {settings.mqtt_broker_host}:{settings.mqtt_broker_port}")
            self.client.connect(
                settings.mqtt_broker_host,
                settings.mqtt_broker_port,
                settings.mqtt_keepalive
            )
            self.client.loop_start()
            logger.info("MQTT: Client started")

        except Exception as e:
            logger.error(f"MQTT: Failed to start client: {e}")

    def stop(self):
        """Zastav MQTT klienta"""
        if self.client:
            logger.info("MQTT: Stopping client...")
            self.client.loop_stop()
            self.client.disconnect()
            self.connected = False
            logger.info("MQTT: Client stopped")

    def publish(self, topic: str, payload: Dict) -> bool:
        """
        Publikuj správu na MQTT topic

        Args:
            topic: MQTT topic (bez prefixu)
            payload: Dict s dátami

        Returns:
            True ak sa podarilo publikovať
        """
        if not self.client:
            logger.error("MQTT: Client not initialized")
            return False

        try:
            full_topic = f"{settings.mqtt_topic_prefix}/{topic}"
            payload["timestamp"] = datetime.now().isoformat()

            result = self.client.publish(full_topic, json.dumps(payload))

            if result.rc == mqtt.MQTT_ERR_SUCCESS:
                logger.debug(f"MQTT: Published to {full_topic}")
                return True
            else:
                logger.error(f"MQTT: Publish failed (rc={result.rc})")
                return False

        except Exception as e:
            logger.error(f"MQTT: Publish error: {e}")
            return False

    def publish_to_device(self, aruco_id: int, variable: str, payload: Dict) -> bool:
        """
        Publikuj správu pre konkrétne zariadenie

        Args:
            aruco_id: ArUco ID zariadenia (0-249)
            variable: Názov premennej / sub-topic
            payload: Dict s dátami

        Returns:
            True ak sa podarilo publikovať
        """
        topic = f"device_{aruco_id}/{variable}"
        return self.publish(topic, payload)

    def get_device_data(self, aruco_id: int) -> Dict | None:
        """Získaj dáta konkrétneho zariadenia"""
        if aruco_id in self._devices:
            return self._devices[aruco_id].to_dict()
        return None

    def get_all_devices_data(self) -> Dict[int, Dict]:
        """Získaj dáta všetkých zariadení"""
        return {
            aruco_id: device.to_dict()
            for aruco_id, device in self._devices.items()
        }

    def get_online_devices(self) -> List[int]:
        """Získaj zoznam online zariadení (seen within ONLINE_THRESHOLD_SECONDS)"""
        return [
            aruco_id for aruco_id, device in self._devices.items()
            if device.is_online
        ]

    def is_connected(self) -> bool:
        """Je MQTT pripojené?"""
        return self.connected

    # Spätná kompatibilita - pre starý kód
    def get_data(self) -> Dict:
        """Získaj všetky dáta (spätná kompatibilita)"""
        return {
            "connected": self.connected,
            "devices": self.get_all_devices_data(),
            "device_count": len(self._devices),
            "online_count": len(self.get_online_devices()),
            "timestamp": datetime.now().isoformat()
        }


mqtt_service = MQTTService()
