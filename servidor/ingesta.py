"""
ingesta.py
----------
El "puente" del sistema: se queda escuchando el canal MQTT y, cada vez que
llega un mensaje (venga del simulador o, más adelante, del ESP32 real),
lo guarda en la base de datos InfluxDB.

No hay que cambiar nada cuando llegue el hardware real: el ESP32 publicará
en el mismo topic y este programa lo guardará igual.

Ejecutar (con el broker e InfluxDB ya levantados):  python ingesta.py
Parar: Ctrl + C
"""

import json
import paho.mqtt.client as mqtt
from influxdb_client import InfluxDBClient, Point
from influxdb_client.client.write_api import SYNCHRONOUS

# --- Configuración del broker MQTT ---
BROKER = "localhost"
PORT = 1883
TOPIC = "arnes/telemetria"

# --- Configuración de InfluxDB (coincide con docker-compose.yml) ---
INFLUX_URL = "http://localhost:8086"
INFLUX_TOKEN = "token-dev-arnes-0001"
INFLUX_ORG = "arnes"
INFLUX_BUCKET = "telemetria"

# Cliente de InfluxDB (se crea una vez y se reutiliza).
influx = InfluxDBClient(url=INFLUX_URL, token=INFLUX_TOKEN, org=INFLUX_ORG)
write_api = influx.write_api(write_options=SYNCHRONOUS)


def on_connect(client, userdata, flags, reason_code, properties):
    """Se llama al conectar con el broker."""
    if reason_code == 0:
        print("Conectado al broker MQTT. Escuchando el topic:", TOPIC)
        client.subscribe(TOPIC)
    else:
        print("No se pudo conectar al broker. Código:", reason_code)


def on_message(client, userdata, msg):
    """Se llama cada vez que llega un mensaje."""
    try:
        d = json.loads(msg.payload.decode())
    except Exception as e:
        print("Mensaje descartado (no es JSON válido):", e)
        return

    try:
        punto = (
            Point("telemetria")
            .tag("dispositivo", d.get("dispositivo", "desconocido"))
            .field("ax", float(d["ax"]))
            .field("ay", float(d["ay"]))
            .field("az", float(d["az"]))
            .field("bpm", float(d["bpm"]))
            .field("lat", float(d["lat"]))
            .field("lon", float(d["lon"]))
        )
        # Guardamos también el estado "real" si viene (lo manda el simulador).
        if "estado_real" in d:
            punto = punto.tag("estado_real", d["estado_real"])

        write_api.write(bucket=INFLUX_BUCKET, record=punto)
        print("guardado en InfluxDB:", d)
    except KeyError as e:
        print("Falta un campo en el mensaje:", e)


def main():
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    client.on_connect = on_connect
    client.on_message = on_message
    client.connect(BROKER, PORT, 60)
    print("Ingesta en marcha. Pulsa Ctrl + C para parar.")
    client.loop_forever()


if __name__ == "__main__":
    main()
