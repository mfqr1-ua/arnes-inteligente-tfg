# Contexto del proyecto — Arnés inteligente para perros (TFG)

> Documento de traspaso para continuar el desarrollo (p. ej. en Claude Code).
> Resume QUÉ es el proyecto, QUÉ está hecho, QUÉ falta, las DECISIONES tomadas
> y los DETALLES técnicos que evitan repetir errores. Última actualización: junio 2026.

---

## 1. Qué es el proyecto

TFG de Ingeniería Informática (itinerario de Computación, orientado a IA). Un **arnés inteligente para perros** que mide **actividad** y **ubicación** en tiempo real, clasifica el comportamiento con una **red neuronal** y permite consultarlo desde una **app móvil** con un **agente conversacional** (modelo de lenguaje local). Todo **local-first** (sin nube), por privacidad.

**Título de trabajo:** "Arnés Inteligente para Seguimiento de Salud y Actividad Canina".

### Dos inteligencias SEPARADAS (idea clave para la defensa)
- **CNN (clasificador):** la aportación de ML. *Analiza* la señal del acelerómetro y la convierte en una etiqueta de actividad. Medible con F1 / matriz de confusión.
- **Agente (LLM local):** NO clasifica. *Consulta* la base de datos (actividad, ubicación, datos del perro) y responde en lenguaje natural. Es la capa de interacción.

### Flujo de datos
```
Sensores -> ESP32 -> (WiFi) -> MQTT (Mosquitto) -> InfluxDB -> { CNN: etiqueta actividad
                                                                 Agente: consulta y responde } -> App
```
El ESP32 y la app NUNCA se hablan directo: siempre a través del servidor (la app habla con un backend/API que consulta InfluxDB y llama al agente).

---

## 2. Estado actual (qué funciona YA)

- **Hardware 100% validado** en protoboard (cada sensor probado por separado).
- **Alimentación soldada y funcionando**: batería LiPo + módulo TP4056 con protección. **El ESP32 ya funciona de forma autónoma solo con batería.**
- **Pipeline de datos de extremo a extremo CON DATOS REALES**: el ESP32 lee acelerómetro + GPS, se conecta al WiFi, publica por MQTT y los datos se guardan en InfluxDB. Verificado en el Data Explorer (dispositivo `arnes-perro-real`).
- **Clasificador (CNN) construido** y validado con datos simulados (notebook). Falta entrenarlo con datos reales.
- **Memoria del TFG avanzada** (docx + pdf) y repositorio versionado.

### Firmware por fases (todas las de hardware, OK)
- paso1 placa, paso2 escáner I²C, paso3 acelerómetro, paso4 pulsómetro, paso5 GPS → **validados**.
- **paso6** integración (acelerómetro + GPS a la vez, 25 Hz estables) → **validado**.
- **paso7** WiFi + MQTT (publica datos reales) → **funcionando** (incluso solo con batería).

---

## 3. Qué falta (en orden)

1. **Recoger datos reales del perro**: grabar en vídeo + etiquetar por tiempo (opción elegida por el usuario). ES EL CUELLO DE BOTELLA. Pendiente: script de etiquetado (poner `estado_real` a los datos de InfluxDB según tramos de hora) + guía de grabación.
2. **Reentrenar y evaluar la CNN** con esos datos reales.
3. **Backend / API** (recomendado FastAPI) entre InfluxDB/agente y la app.
4. **Agente conversacional** (LangChain + Ollama, local) conectado a la API.
5. **App móvil** que consume la API (mapa, resumen, chat).
6. **Caja y montaje final** (USB-C accesible para carga, interruptor opcional).
7. **Cerrar la memoria** (conclusiones, bibliografía completa, resultados reales).

---

## 4. Decisiones tomadas (NO reabrir sin motivo)

- **Entrada de la CNN = SOLO acelerómetro** (ax, ay, az). NO entran pulso (ruido en movimiento), GPS (ubicación, no movimiento) ni edad. El **peso/tamaño** es *contexto opcional* (flag `USAR_PESO_CONTEXTO`, desactivado por defecto; solo aporta con muchos perros variados).
- **Salida CNN = 4 clases**: durmiendo, quieto, caminando, corriendo.
- **Pulsómetro DESCARTADO del producto final** (queda como prueba de concepto validada). Razones: dentro de la caja no toca piel, fotopletismografía inviable en perro en movimiento, y una unidad se calentaba. → El firmware de integración (paso 6/7) ya NO incluye pulso.
- **Agente solo consulta la base de datos propia**, SIN internet (coherente con local-first, fiable, sin riesgos en salud animal).
- **Dataset objetivo: 2-4 perros** variados y bien etiquetados (calidad > cantidad). Empezar por uno y ampliar.
- **Alcance acotado**: conectividad WiFi (casa/jardín). Rastreo por red móvil (SIM/4G), cámara y comedero = trabajo futuro.
- **Ventaneo CNN**: 25 Hz, ventana 2 s (50 muestras), solapamiento 50%. Baseline = Random Forest. Evaluación reservando un perro NO visto.

---

## 5. Hardware real (verificado)

- **MCU**: ESP32-PICO-KIT-1 (chip PICO-D4). OJO: GPIO16/17 reservados.
- **Acelerómetro**: el módulo vendido como "MPU-6050" resultó ser un **MPU6500** (clon, WHO_AM_I = 0x70). Se usa la librería **FastIMU** (no la de Adafruit MPU6050). La aceleración sale en **g** (no m/s²); en reposo un eje marca ~1.0.
- **GPS**: NEO-6M + antena cerámica (conector u.FL a presión, **cara blanca al cielo**). Primer enganche en frío tarda minutos; mejor cerca de ventana/exterior.
- **Pulsómetro**: MAX30102 (descartado, ver decisiones).
- **Batería**: LiPo 3,7 V 2000 mAh con JST.
- **Carga**: módulo **TP4056 CON protección** (USB-C; pines B+/B−/OUT+/OUT−; lleva 2 chips = el TP4056 + el de protección DW01). El regulador verde con potenciómetro que el usuario tenía NO se usa (el ESP32 ya regula).

### Pinout definitivo
| Señal | Pin ESP32 | Notas |
|-------|-----------|-------|
| I²C SDA | GPIO21 | acelerómetro |
| I²C SCL | GPIO22 | acelerómetro |
| GPS TX → | GPIO26 | TX del GPS al RX del ESP32 |
| GPS RX → | GPIO27 | RX del GPS al TX del ESP32 (cruzado) |
| Aliment. sensores | 3V3 | NUNCA 5V (ESP32 no tolera 5V en GPIO) |

### Cadena de alimentación
Batería → **B+/B−** del TP4056 (carga por USB-C). **OUT+ → pin 5V/VIN** del ESP32 (NUNCA al 3V3). **OUT− → GND**. Sensores del pin **3V3** del ESP32. Cargar con el arnés apagado/reposo (estos módulos no tienen power-path real). I²C a 100 kHz (`Wire.setClock(100000)`) por cables largos al aire.

---

## 6. Servidor / pipeline (carpeta `servidor/`)

- **Docker Compose** levanta **Mosquitto** (MQTT, puerto 1883) e **InfluxDB 2.7** (puerto 8086).
- InfluxDB: org `arnes`, bucket `telemetria`, token `token-dev-arnes-0001`, user `admin` / pass `arnes12345`.
- Topic MQTT: `arnes/telemetria`.
- **ingesta.py**: suscrito al topic, guarda en InfluxDB. IMPORTANTE: ya hace `bpm`, `lat` y `lon` OPCIONALES (el dispositivo real no manda pulso ni siempre tiene fix GPS). Solo ax/ay/az son obligatorios.
- **simulador.py**: 3 perros (perro-pequeno/mediano/grande) con `tamano`, 25 Hz, ~9000 muestras/run. Útil para probar sin hardware.
- **consulta.py**: comprobador rápido. OJO: la versión actual aún mira el campo `bpm` (heredado), por lo que con datos reales dice "no hay datos" aunque sí los haya. CONVIENE actualizarlo para que consulte `ax`. (Tarea menor pendiente.)

### Formato JSON que publica el ESP32 (paso 7)
```json
{"dispositivo":"arnes-perro-real","tamano":"mediano","estado_real":"desconocido",
 "ax":0.61,"ay":0.40,"az":-0.72,"lat":38.266,"lon":-0.713}
```
`estado_real` va como "desconocido" a propósito (la etiqueta real la pone el usuario al etiquetar, o la CNN). El simulador sí incluye `estado_real` real y `bpm`.

### Arrancar
```bash
cd servidor
docker compose up -d
source venv/bin/activate         # entorno virtual (sin él: ModuleNotFoundError influxdb_client)
python ingesta.py                # terminal 1
python simulador.py              # terminal 2 (o el ESP32 real publicando)
```
Empezar de cero: `docker compose down -v && docker compose up -d` (BORRA los datos).
Espiar el broker en vivo: `docker exec -it $(docker ps -qf "ancestor=eclipse-mosquitto:2") mosquitto_sub -t "arnes/telemetria" -v`

---

## 7. Clasificador (carpeta `analisis/`)

- **entrenar_clasificador.ipynb**: carga InfluxDB → ventaneo → baseline RF → 1D-CNN (Keras) → evaluación (reserva un perro no visto) → guarda `modelo_actividad.keras` + `preprocesado.joblib` → celda 11 de inferencia para "probar" el modelo.
- Entrada `(50, 3)` (ventana 2 s × 3 ejes). Salida 4 clases. Flag `USAR_PESO_CONTEXTO` (off).
- Consulta Flux: usa `valueColumn: "_value"` (SINGULAR) — InfluxDB 2.7 rechaza `valueColumns` (plural). Ya corregido.
- Con datos simulados la exactitud es muy alta (valida la tubería, no la calidad real).
- TensorFlow/Keras en CPU es suficiente. Python 3.10–3.12.

---

## 8. Documentación (carpeta `docs/`)

- `memoria/Memoria_TFG.docx` y `.pdf` (25 págs). Generada por código (`build_memoria.js`, Node + librería `docx`). IMPORTANTE: Word es estricto con docx generados por código → tras generar, NORMALIZAR con LibreOffice (`soffice --convert-to docx`) y generar PDF, si no Word puede decir "no es legible". Las figuras se incrustan desde PNG hi-res (regenerar con soffice + pdftoppm -r 200 antes de cada build).
  - Pendiente en la memoria: actualizar la sección del pulso a "descartado del producto final"; conclusiones (placeholder); verificar referencias bibliográficas.
- `guias/`: montaje paso a paso, mapa de conexiones protoboard, guía servidor, guía clasificador.
- `figuras/`: arquitectura, esquema_conexiones, esquema_definitivo, bocetos_app (SVG + PNG).

---

## 9. Detalles que han causado problemas (para no repetir)

- **El código vive en el flash del ESP32**: una vez subido (paso 7), arranca solo al recibir corriente (USB o batería). El USB solo sirve para subir y ver el Monitor Serie.
- **WiFi fijo en el código**: al cambiar de red (otra casa, hotspot del móvil) hay que editar `WIFI_SSID`, `WIFI_PASS` y `MQTT_HOST` (IP del servidor con `hostname -I`) y resubir. Mejora futura propuesta: **WiFiManager** (configurar WiFi sin reprogramar).
- **El ESP32 solo conecta a WiFi de 2,4 GHz**, no 5 GHz (causa típica de quedarse en "Conectando a WiFi...").
- **Para usar el hotspot del móvil** hay que llevar también el ordenador-servidor a esa misma red (el ESP32 publica al ordenador, no a internet).
- **Monitor Serie a 115200**. Si salen "cuadraditos", es velocidad incorrecta.
- **InfluxDB guarda en UTC** (2 h menos que hora local España en verano). En el Data Explorer se puede cambiar a "Local". Ampliar el rango de tiempo ("Past 24h") si el Data Explorer dice "No Results".
- **Activar el venv** antes de los scripts Python del servidor (`source venv/bin/activate`).
- **Subir el ESP32**: si se queda en "Connecting...", mantener BOOT, pulsar/soltar EN, soltar BOOT, y subir.

---

## 10. Estructura del repositorio

```
.
├── firmware/
│   ├── paso1_prueba_placa/ ... paso5_gps_neo6m/   (validación por sensor)
│   ├── paso6_integracion_sensores/                (acelerómetro + GPS)
│   └── paso7_wifi_mqtt/                            (publica datos reales)
├── servidor/   docker-compose.yml, mosquitto/, ingesta.py, simulador.py, consulta.py, requirements.txt
├── analisis/   entrenar_clasificador.ipynb, requirements.txt
├── app/        (pendiente)
├── docs/       memoria/, guias/, figuras/
├── hardware/   lista_componentes.md
├── README.md
└── CONTEXTO_PROYECTO.md   (este archivo)
```

---

## 11. Próxima tarea concreta sugerida

Crear el **script de etiquetado** (`servidor/etiquetar.py` o similar): que reciba tramos de hora local + actividad y actualice el tag `estado_real` de los puntos de InfluxDB de ese rango. Más una **guía de grabación** (grabar al perro en vídeo apuntando las horas de cada actividad, varios minutos por clase). Con eso el usuario podrá pasar de datos simulados a datos reales etiquetados y reentrenar la CNN.
