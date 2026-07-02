# ingesta.py — suscriptor MQTT que guarda datos en InfluxDB
# Arrancar: python ingesta.py

import json
import time
from datetime import datetime, timezone
import paho.mqtt.client as mqtt
from influxdb_client import InfluxDBClient, Point, WritePrecision
import requests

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
        ts_ns = time.time_ns()
        punto = (
            Point("telemetria")
            .tag("dispositivo", d.get("dispositivo", "desconocido"))
            .field("ax", float(d["ax"]))
            .field("ay", float(d["ay"]))
            .field("az", float(d["az"]))
            .time(ts_ns, WritePrecision.NS)
        )
        # GPS y bpm son opcionales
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

        write_api.write(bucket=INFLUX_BUCKET, record=punto)

        try:
            requests.post("http://localhost:8000/interno/muestra",
                          json={"ax": float(d["ax"]),
                                "ay": float(d["ay"]),
                                "az": float(d["az"])},
                          timeout=0.5)
        except Exception:
            pass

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
        write_api.close()
        influx.close()
        print("Datos guardados.")


if __name__ == "__main__":
    main()