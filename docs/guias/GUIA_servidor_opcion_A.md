# Opción A — Montar el servidor con datos simulados (guía para novatos)

El objetivo de esta parte es tener **todo el camino de los datos funcionando sin necesidad del hardware**: un programa hace de "arnés falso" y manda lecturas inventadas; esas lecturas viajan por MQTT, se guardan en una base de datos, y puedes verlas. Cuando el ESP32 real esté soldado, solo sustituirás el "arnés falso" por el de verdad y **todo lo demás ya estará hecho**.

No hace falta saber nada previo. Sigue los pasos en orden.

---

## 1. Qué vamos a montar (en cristiano)

Cuatro piezas:

- **El simulador** (`simulador.py`): hace de ESP32 falso. Inventa datos de aceleración, pulso y GPS y los "publica".
- **El broker MQTT** (Mosquitto): es como una **oficina de correos**. Recibe los mensajes que publica el simulador y se los entrega a quien esté suscrito.
- **La ingesta** (`ingesta.py`): está suscrita a la oficina de correos. Cada mensaje que llega, lo **guarda** en la base de datos.
- **La base de datos** (InfluxDB): es el **archivo** donde quedan guardadas todas las lecturas, ordenadas por tiempo. Tiene además una página web para mirarlas.

El flujo es: **simulador → MQTT → ingesta → InfluxDB**. Es exactamente el principio del dibujo de arquitectura.

---

## 2. Qué necesitas instalar (una sola vez)

### 2.1. Docker Desktop
Para no pelearte instalando Mosquitto e InfluxDB a mano, usamos **Docker**, que los arranca ya preparados dentro de "cajas" (contenedores).

1. Entra en la web oficial de Docker y descarga **Docker Desktop** para tu sistema (Windows, Mac o Linux).
2. Instálalo con las opciones por defecto.
3. En Windows, si te pide activar **WSL 2**, acepta y sigue lo que indique (puede pedir reiniciar).
4. Abre Docker Desktop y espera a que el icono indique que está **"running"** (en marcha). Déjalo abierto.

Para comprobar que funciona, abre una terminal (en Windows, "PowerShell"; en Mac/Linux, "Terminal") y escribe:
```
docker --version
```
Si te responde con un número de versión, vas bien.

### 2.2. Python
1. Descarga **Python 3** de su web oficial (sirve la versión 3.10 o superior).
2. En Windows, en el instalador **marca la casilla "Add Python to PATH"** antes de instalar. Esto es importante.
3. Comprueba en la terminal:
```
python --version
```
(en algunos sistemas es `python3 --version`). Si responde con un número, listo.

---

## 3. Preparar la carpeta del proyecto

1. Crea una carpeta para el servidor, por ejemplo `arnes_servidor`, en un sitio fácil (el Escritorio vale).
2. Copia dentro **todos los archivos que te he dado**, respetando esta estructura:
```
arnes_servidor/
├── docker-compose.yml
├── requirements.txt
├── simulador.py
├── ingesta.py
├── consulta.py
└── mosquitto/
    └── config/
        └── mosquitto.conf
```
   Fíjate en que `mosquitto.conf` va **dentro** de `mosquitto/config/`. Crea esas dos subcarpetas si no existen.
3. Abre una terminal **dentro de esa carpeta**:
   - Windows: abre la carpeta en el Explorador, escribe `cmd` en la barra de dirección y pulsa Enter.
   - Mac/Linux: clic derecho en la carpeta → "Abrir terminal aquí" (o usa `cd ruta/a/arnes_servidor`).

Para saber que estás en el sitio correcto, escribe `dir` (Windows) o `ls` (Mac/Linux) y comprueba que ves `docker-compose.yml`.

---

## 4. Arrancar el broker y la base de datos

Con Docker Desktop abierto y en marcha, en la terminal (dentro de la carpeta) escribe:
```
docker compose up -d
```
- La primera vez **tardará un poco**: Docker descarga Mosquitto e InfluxDB de internet.
- Cuando termine, verás que ha creado `arnes-mosquitto` y `arnes-influxdb`.
- El `-d` significa que se quedan corriendo en segundo plano.

Comprueba que están vivos:
```
docker compose ps
```
Deben aparecer los dos con estado "running" o "Up".

---

## 5. Comprobar InfluxDB por su página web

1. Abre el navegador y entra en:
```
http://localhost:8086
```
2. Te pedirá usuario y contraseña. Usa los que pusimos en el `docker-compose.yml`:
   - Usuario: **admin**
   - Contraseña: **arnes12345**
3. Ya dentro, verás el panel de InfluxDB. Más adelante volveremos aquí para ver los datos. De momento, solo confirma que cargas la página y entras.

> Si la página no carga, espera 20-30 segundos (InfluxDB tarda un poco en arrancar la primera vez) y recarga.

---

## 6. Instalar las librerías de Python

Vamos a crear un "entorno virtual" (una cajita para que las librerías de este proyecto no se mezclen con otras). En la terminal, dentro de la carpeta:

**En Windows:**
```
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
```

**En Mac/Linux:**
```
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

Sabrás que el entorno está activo porque al principio de la línea de la terminal aparece `(venv)`. La instalación descargará `paho-mqtt` e `influxdb-client`.

> Cada vez que abras una terminal nueva para este proyecto, tendrás que volver a activar el entorno con `venv\Scripts\activate` (Windows) o `source venv/bin/activate` (Mac/Linux).

---

## 7. Poner en marcha el sistema (¡el momento bueno!)

Necesitas **dos terminales abiertas a la vez**, las dos dentro de la carpeta y con el entorno `(venv)` activado.

### Terminal 1 — la ingesta (la que guarda)
```
python ingesta.py
```
Verás: `Ingesta en marcha...` y `Conectado al broker MQTT...`. Déjala abierta; se queda escuchando.

### Terminal 2 — el simulador (el arnés falso)
Abre **otra** terminal, ve a la carpeta, activa el entorno y escribe:
```
python simulador.py
```
Empezarás a ver líneas `enviado: {...}` cada 2 segundos.

Si todo va bien, en la **Terminal 1** (la ingesta) verás aparecer `guardado en InfluxDB: {...}` cada vez que el simulador manda algo. **Eso significa que el camino completo funciona.**

---

## 8. Ver los datos guardados

Tienes dos formas.

### Forma rápida (terminal)
Abre una **tercera** terminal (carpeta + entorno activado) y escribe:
```
python consulta.py
```
Te mostrará las últimas lecturas de pulso con su hora y el estado del perro.

### Forma visual (página web de InfluxDB)
1. Vuelve a `http://localhost:8086`.
2. En el menú lateral entra en **Data Explorer** (explorador de datos).
3. Elige el bucket **telemetria**.
4. Selecciona el measurement **telemetria** y algún campo (por ejemplo **bpm** o **az**).
5. Pulsa **Submit**. Verás la gráfica de los datos que está metiendo el simulador en tiempo real.

¡Enhorabuena! Ya tienes el pipeline de datos de extremo a extremo funcionando. Esta es una de las partes más sólidas y vendibles del TFG, y la tienes lista **antes** de soldar.

---

## 9. Parar todo cuando termines

1. En las terminales del simulador y la ingesta, pulsa **Ctrl + C** para pararlos.
2. Para apagar el broker y la base de datos:
```
docker compose down
```
   Los datos quedan guardados (gracias al volumen `influx-data`), así que la próxima vez que hagas `docker compose up -d` seguirán ahí.

---

## 10. Cómo encaja esto con el hardware real (cuando sueldes)

No habrá que rehacer nada de esto. El ESP32:
- Se conectará a tu WiFi.
- Publicará sus lecturas reales en el **mismo topic** `arnes/telemetria`, con el **mismo formato JSON** que usa el simulador.
- La ingesta y la base de datos ya están preparadas para recibirlas.

Es decir: el día que tengas los sensores funcionando, apagas el `simulador.py`, enciendes el ESP32, y los datos reales empiezan a entrar solos. Por eso montamos esto ahora.

---

## 11. Si algo no funciona (problemas típicos)

- **`docker` no se reconoce como comando:** Docker Desktop no está instalado o no está abierto. Ábrelo y espera a que esté "running".
- **La web de InfluxDB no carga:** espera 30 s tras `docker compose up -d` y recarga; InfluxDB tarda en arrancar la primera vez.
- **`pip` o `python` no se reconoce:** en Windows, reinstala Python marcando "Add Python to PATH".
- **La ingesta dice que no conecta al broker:** ¿hiciste `docker compose up -d`? Comprueba con `docker compose ps` que `arnes-mosquitto` está "Up".
- **El simulador manda pero la ingesta no guarda:** revisa que el token, la org y el bucket de `ingesta.py` coinciden con los del `docker-compose.yml` (vienen ya cuadrados; solo importa si cambiaste algo).
- **`consulta.py` dice que no hay datos:** asegúrate de que el simulador y la ingesta llevan al menos unos segundos corriendo a la vez.
- **Olvidaste activar el entorno:** si `python ingesta.py` falla diciendo que no encuentra un módulo, te falta `(venv)` activado; actívalo (paso 6) y reinstala con `pip install -r requirements.txt`.
