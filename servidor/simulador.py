"""
simulador.py  (versión mejorada)
--------------------------------
Hace de "ESP32 falso", pero ahora de forma realista para poder entrenar la IA:

  - Muestrea a 25 Hz (25 lecturas por segundo), como hará el MPU6050 real.
  - Genera señales con forma de verdad: al caminar/correr el acelerómetro
    oscila (el "vaivén" del paso); durmiendo está casi plano.
  - Simula VARIOS perros distintos (pequeño, mediano, grande), que se mueven
    con distinta intensidad. Así el modelo aprende a generalizar.
  - Cada muestra lleva su marca de tiempo (ts) para que las ventanas de la
    CNN queden bien espaciadas, aunque publiquemos rápido.

Cada perro recorre varios ciclos de los 4 estados. Cuando termina con todos
los perros, el simulador se para solo.

Ejecutar (con el broker levantado y la ingesta corriendo):  python simulador.py
"""

import json
import time
import math
import random
import paho.mqtt.client as mqtt

# --- MQTT ---
BROKER = "localhost"
PORT = 1883
TOPIC = "arnes/telemetria"

# --- Parámetros de muestreo (deben coincidir con el notebook) ---
FS = 25                      # muestras por segundo
DT = 1.0 / FS                # tiempo entre muestras (0.04 s)
SEG_POR_ESTADO = 15          # segundos en cada estado
CICLOS = 2                   # cuántas veces repetir la ronda de 4 estados por perro
FACTOR_VELOCIDAD = 8         # publica más rápido que el tiempo real para no esperar
                             # (las marcas de tiempo ts siguen siendo de 25 Hz)

ESTADOS = ["durmiendo", "quieto", "caminando", "corriendo"]

# Punto de partida aproximado (zona de Elche).
BASE_LAT, BASE_LON = 38.2655, -0.6985

# Definición de los perros: cada uno se mueve distinto.
#   amp  = cuánto vibra/oscila (perro grande se zarandea más)
#   freq = factor de frecuencia del paso (perro pequeño da pasos más rápidos)
#   bpm  = ajuste de pulso base
PERROS = [
    {"id": "perro-pequeno", "tamano": "pequeno", "amp": 0.8, "freq": 1.25, "bpm": +12},
    {"id": "perro-mediano", "tamano": "mediano", "amp": 1.0, "freq": 1.00, "bpm": 0},
    {"id": "perro-grande",  "tamano": "grande",  "amp": 1.3, "freq": 0.85, "bpm": -8},
]

# Pulso base por estado (se le suma el ajuste del perro).
PULSO = {"durmiendo": 55, "quieto": 75, "caminando": 100, "corriendo": 145}


def generar_muestra(estado, t, perro):
    """Devuelve (ax, ay, az) en m/s^2 para un instante t segundos."""
    amp = perro["amp"]
    fr = perro["freq"]
    if estado == "durmiendo":
        return (random.gauss(0, 0.03), random.gauss(0, 0.03), 9.8 + random.gauss(0, 0.03))
    if estado == "quieto":
        return (random.gauss(0, 0.15), random.gauss(0, 0.15), 9.8 + random.gauss(0, 0.15))
    if estado == "caminando":
        f = 2.0 * fr            # ~2 pasos por segundo
        A = 2.5 * amp
        ax = A * math.sin(2 * math.pi * f * t) + random.gauss(0, 0.3)
        ay = 0.6 * A * math.sin(2 * math.pi * f * t + 1.0) + random.gauss(0, 0.3)
        az = 9.8 + A * math.sin(2 * math.pi * f * t + 0.5) + random.gauss(0, 0.3)
        return (ax, ay, az)
    # corriendo
    f = 3.8 * fr
    A = 6.0 * amp
    ax = A * math.sin(2 * math.pi * f * t) + random.gauss(0, 0.6)
    ay = 0.7 * A * math.sin(2 * math.pi * f * t + 1.0) + random.gauss(0, 0.6)
    az = 9.8 + A * math.sin(2 * math.pi * f * t + 0.5) + random.gauss(0, 0.6)
    return (ax, ay, az)


def main():
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    client.connect(BROKER, PORT, 60)
    client.loop_start()

    total = len(PERROS) * CICLOS * len(ESTADOS) * SEG_POR_ESTADO * FS
    print(f"Generando ~{total} muestras de {len(PERROS)} perros a {FS} Hz.")
    print("Pulsa Ctrl + C para parar antes de tiempo.\n")

    enviados = 0
    try:
        for perro in PERROS:
            ts = time.time()           # reloj propio de este perro
            t = 0.0                     # tiempo dentro del estado (para las ondas)
            lat, lon = BASE_LAT, BASE_LON
            print(f"--- Simulando {perro['id']} ({perro['tamano']}) ---")
            for _ciclo in range(CICLOS):
                for estado in ESTADOS:
                    n = SEG_POR_ESTADO * FS
                    t = 0.0
                    for _ in range(n):
                        ax, ay, az = generar_muestra(estado, t, perro)
                        bpm = round(PULSO[estado] + perro["bpm"] + random.gauss(0, 3), 1)
                        if estado in ("caminando", "corriendo"):
                            lat += random.gauss(0, 0.00002)
                            lon += random.gauss(0, 0.00002)
                        mensaje = {
                            "dispositivo": perro["id"],
                            "tamano": perro["tamano"],
                            "ts": ts,
                            "ax": round(ax, 4), "ay": round(ay, 4), "az": round(az, 4),
                            "bpm": bpm,
                            "lat": round(lat, 6), "lon": round(lon, 6),
                            "estado_real": estado,
                        }
                        client.publish(TOPIC, json.dumps(mensaje))
                        enviados += 1
                        ts += DT
                        t += DT
                        time.sleep(DT / FACTOR_VELOCIDAD)
                    print(f"   {estado}: hecho ({enviados} muestras en total)")
        print("\nSimulación completa. Datos enviados:", enviados)
    except KeyboardInterrupt:
        print("\nParado por el usuario. Muestras enviadas:", enviados)
    finally:
        time.sleep(1)          # deja que se vacíe la cola de envío
        client.loop_stop()
        client.disconnect()


if __name__ == "__main__":
    main()
