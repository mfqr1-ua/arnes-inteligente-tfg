"""
ingesta.py  (versión mejorada)
------------------------------
Escucha MQTT y guarda en InfluxDB. Cambios respecto a la versión anterior:

  - Usa la marca de tiempo del mensaje (ts) como tiempo del dato, para que las
    lecturas queden bien espaciadas (necesario para el ventaneo de la CNN).
  - Escribe por LOTES (batching), de modo que aguanta el ritmo rápido del
    simulador (25 Hz) sin atascarse.
  - Guarda también las etiquetas 'estado_real' y 'tamano' como tags.

Ejecutar (con el broker e InfluxDB levantados):  python ingesta.py
Parar: Ctrl + C
"""

import json
from datetime import datetime, timezone
import paho.mqtt.client as mqtt
from influxdb_client import InfluxDBClient, Point, WritePrecision

# --- MQTT ---
BROKER = "localhost"
PORT = 1883
TOPIC = "arnes/telemetria"

# --- InfluxDB (coincide con docker-compose.yml) ---
INFLUX_URL = "http://localhost:8086"
INFLUX_TOKEN = "token-dev-arnes-0001"
INFLUX_ORG = "arnes"
INFLUX_BUCKET = "telemetria"

influx = InfluxDBClient(url=INFLUX_URL, token=INFLUX_TOKEN, org=INFLUX_ORG)
# write_api por defecto: agrupa los puntos en lotes y los envía de forma
# eficiente (ideal para muchos mensajes por segundo).
write_api = influx.write_api()


def on_connect(client, userdata, flags, reason_code, properties):
    if reason_code == 0:
        print("Conectado al broker MQTT. Escuchando:", TOPIC)
        client.subscribe(TOPIC)
    else:
        print("No se pudo conectar al broker. Código:", reason_code)


def on_message(client, userdata, msg):
    try:
        d = json.loads(msg.payload.decode())
    except Exception as e:
        print("Mensaje descartado (no es JSON):", e)
        return

    try:
        # El acelerometro es obligatorio (es la entrada del clasificador).
        punto = (
            Point("telemetria")
            .tag("dispositivo", d.get("dispositivo", "desconocido"))
            .field("ax", float(d["ax"]))
            .field("ay", float(d["ay"]))
            .field("az", float(d["az"]))
        )
        # Campos opcionales: el dispositivo real puede no enviar pulso
        # (pulsometro descartado) o no tener fix de GPS todavia.
        if "bpm" in d and d["bpm"] is not None:
            punto = punto.field("bpm", float(d["bpm"]))
        if "lat" in d and d["lat"] is not None:
            punto = punto.field("lat", float(d["lat"]))
        if "lon" in d and d["lon"] is not None:
            punto = punto.field("lon", float(d["lon"]))
        if "estado_real" in d:
            punto = punto.tag("estado_real", d["estado_real"])
        if "tamano" in d:
            punto = punto.tag("tamano", d["tamano"])
        if "ts" in d:
            # usar la marca de tiempo del propio mensaje
            t = datetime.fromtimestamp(float(d["ts"]), tz=timezone.utc)
            punto = punto.time(t, WritePrecision.NS)

        write_api.write(bucket=INFLUX_BUCKET, record=punto)
    except KeyError as e:
        print("Falta un campo en el mensaje:", e)


def main():
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    client.on_connect = on_connect
    client.on_message = on_message
    client.connect(BROKER, PORT, 60)
    print("Ingesta en marcha. Pulsa Ctrl + C para parar.")
    try:
        client.loop_forever()
    except KeyboardInterrupt:
        print("\nParando la ingesta...")
    finally:
        # vaciar el último lote y cerrar limpiamente
        write_api.close()
        influx.close()
        print("Datos guardados.")


if __name__ == "__main__":
    main()