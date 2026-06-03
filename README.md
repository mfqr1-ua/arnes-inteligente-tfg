# Arnés inteligente para la monitorización de salud y actividad canina

Trabajo Fin de Grado — sistema embebido de bajo coste, integrado en un arnés para perros, que adquiere datos de actividad, ubicación y frecuencia cardíaca en tiempo real, clasifica el comportamiento del animal mediante aprendizaje profundo y los presenta en una aplicación móvil con un asistente conversacional ejecutado sobre un modelo de lenguaje **local** (enfoque *local-first*, respetuoso con la privacidad).

> Proyecto en desarrollo. Este repositorio recoge el código, la documentación y la memoria del TFG.

## Arquitectura

![Arquitectura del sistema](docs/figuras/arquitectura.png)

El flujo de datos va de los sensores al ESP32, de ahí por MQTT a una base de datos de series temporales (InfluxDB), y sobre esos datos actúan dos piezas de inteligencia con funciones distintas: un **clasificador (CNN)** que etiqueta el comportamiento a partir del acelerómetro, y un **agente** que consulta los datos y responde en lenguaje natural. La aplicación móvil presenta toda la información.

## Estructura del repositorio

```
.
├── firmware/      Código del ESP32 (Arduino). Un sketch por fase de prueba.
├── servidor/      Pipeline de datos: MQTT (Mosquitto) + InfluxDB + ingesta (Opción A).
├── analisis/      Clasificador de comportamiento (CNN). En desarrollo.
├── app/           Aplicación móvil multiplataforma. En desarrollo.
├── docs/          Memoria, guías y figuras.
└── hardware/      Lista de componentes y montaje.
```

## Estado de los módulos

| Módulo | Estado | Dónde |
|--------|--------|-------|
| Adquisición (hardware + firmware de prueba) | Montado y verificado en protoboard | `firmware/` |
| Pipeline de datos (MQTT → InfluxDB) con simulador | Funcional | `servidor/` |
| Clasificador de comportamiento (CNN) | Pendiente | `analisis/` |
| Agente conversacional (LangChain + Ollama) | Pendiente | — |
| Aplicación móvil | Diseño (bocetos) | `docs/figuras/`, `app/` |

## Puesta en marcha rápida del servidor (Opción A)

Requisitos: Docker y Python 3. Guía detallada para novatos en `docs/guias/GUIA_servidor_opcion_A.md`.

```bash
cd servidor
docker compose up -d           # levanta Mosquitto e InfluxDB
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
python ingesta.py              # en una terminal (guarda los datos)
python simulador.py            # en otra terminal (envía datos simulados)
python consulta.py             # comprueba que se están guardando
```

InfluxDB queda accesible en `http://localhost:8086` (usuario `admin`, contraseña en `docker-compose.yml`).

## Firmware (ESP32)

Cada sketch valida una parte del hardware por separado, en este orden: prueba de placa, escáner I²C, acelerómetro (MPU6050), pulsómetro (MAX30102) y GPS (NEO-6M). Cada `.ino` está en su propia carpeta (lo exige el IDE de Arduino). Las conexiones están documentadas en `docs/guias/`.

## Hardware

Lista de componentes en `hardware/lista_componentes.md`. Esquema de conexiones en `docs/figuras/esquema_conexiones.png`.

## Documentación

- Memoria del TFG: `docs/memoria/Memoria_TFG.docx`
- Guía de montaje paso a paso: `docs/guias/guia_montaje_paso_a_paso.md`
- Mapa de conexiones (agujero por agujero): `docs/guias/mapa_conexiones_protoboard.md`

## Licencia

Publicado bajo licencia MIT. Ver `LICENSE`.
