"""
simulador.py
------------
Hace de "ESP32 falso": cada 2 segundos inventa una lectura de los sensores
(aceleración, pulso y posición) y la publica por MQTT, igual que hará el
arnés real más adelante. Así puedes montar y probar TODO el sistema sin
tener el hardware soldado.

Para que los datos parezcan reales, el perro va pasando por distintos
estados (durmiendo, quieto, caminando, corriendo) y la aceleración y el
pulso cambian en consecuencia.

Ejecutar (con el broker ya levantado):  python simulador.py
Parar: Ctrl + C
"""

import json
import time
import random
import paho.mqtt.client as mqtt

# --- Configuración del broker MQTT ---
BROKER = "localhost"     # el broker corre en tu propio ordenador
PORT = 1883
TOPIC = "arnes/telemetria"   # "canal" donde publicamos. La ingesta escucha aquí.

# Punto de partida aproximado (zona de Elche). El perro se moverá un poco.
BASE_LAT = 38.2655
BASE_LON = -0.6985

# Para cada estado: cuánto "vibra" el acelerómetro y cuál es el pulso típico.
ESTADOS = ["durmiendo", "quieto", "caminando", "corriendo"]
AMPLITUD = {"durmiendo": 0.05, "quieto": 0.25, "caminando": 1.5, "corriendo": 4.0}
PULSO    = {"durmiendo": 55,   "quieto": 75,   "caminando": 100, "corriendo": 140}


def main():
    # paho-mqtt 2.x exige indicar la versión de la API de callbacks.
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    client.connect(BROKER, PORT, 60)
    client.loop_start()

    print(f"Publicando telemetría simulada en {BROKER}:{PORT}, topic '{TOPIC}'.")
    print("Pulsa Ctrl + C para parar.\n")

    paso = 0
    lat, lon = BASE_LAT, BASE_LON

    try:
        while True:
            # El estado cambia cada ~20 segundos (10 pasos de 2 s).
            estado = ESTADOS[(paso // 10) % len(ESTADOS)]
            amp = AMPLITUD[estado]

            # Aceleración en m/s^2. El eje Z lleva la gravedad (~9.8).
            ax = round(random.gauss(0, amp), 3)
            ay = round(random.gauss(0, amp), 3)
            az = round(9.8 + random.gauss(0, amp), 3)

            # Pulso con algo de ruido.
            bpm = round(PULSO[estado] + random.gauss(0, 3), 1)

            # Si se mueve, cambia un poco la posición.
            if estado in ("caminando", "corriendo"):
                lat += random.gauss(0, 0.00002)
                lon += random.gauss(0, 0.00002)

            mensaje = {
                "dispositivo": "arnes-01",
                "ts": time.time(),
                "ax": ax, "ay": ay, "az": az,
                "bpm": bpm,
                "lat": round(lat, 6),
                "lon": round(lon, 6),
                "estado_real": estado,   # "verdad" útil para validar la IA luego
            }

            client.publish(TOPIC, json.dumps(mensaje))
            print("enviado:", mensaje)

            paso += 1
            time.sleep(2)

    except KeyboardInterrupt:
        print("\nParando el simulador.")
        client.loop_stop()
        client.disconnect()


if __name__ == "__main__":
    main()
