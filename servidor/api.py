# api.py — backend FastAPI del Arnés Inteligente
# Arrancar: uvicorn api:app --host 0.0.0.0 --port 8000 --reload

from __future__ import annotations
import datetime
import time
from collections import deque
from typing import Optional

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import requests as http_requests
from influxdb_client import InfluxDBClient

import agente
import inferencia

# InfluxDB
INFLUX_URL    = "http://localhost:8086"
INFLUX_TOKEN  = "token-dev-arnes-0001"
INFLUX_ORG    = "arnes"
INFLUX_BUCKET = "telemetria"

influx    = InfluxDBClient(url=INFLUX_URL, token=INFLUX_TOKEN, org=INFLUX_ORG)
query_api = influx.query_api()

# Buffer deslizante para inferencia
_ventana: deque = deque(maxlen=inferencia.VENTANA)
_ultima_prediccion: dict = {"estado": "desconocido", "confianza": 0.0,
                             "probabilidades": {}, "timestamp": None}
_ultima_escritura: float = 0.0   # throttle: máximo 1 escritura/segundo a InfluxDB

# App
app = FastAPI(title="Arnés Inteligente API", version="1.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# Helpers InfluxDB

def _query(flux: str):
    try:
        return query_api.query(flux, org=INFLUX_ORG)
    except Exception as e:
        raise HTTPException(status_code=503, detail=f"InfluxDB no disponible: {e}")


def _filtro_disp(dispositivo: Optional[str]) -> str:
    if dispositivo:
        return f'|> filter(fn: (r) => r["dispositivo"] == "{dispositivo}")'
    return ""


class InfluxHelpers:

    def get_actividad_actual(self) -> dict:
        return _ultima_prediccion

    def get_resumen_horas(self, horas: int = 24,
                          dispositivo: Optional[str] = None) -> dict:
        """Minutos en cada actividad en las últimas N horas."""
        flux = f"""
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: -{horas}h)
  |> filter(fn: (r) => r._measurement == "predicciones" and r._field == "estado")
  |> aggregateWindow(every: 1m, fn: last, createEmpty: false)
"""
        tablas = _query(flux)
        conteo: dict[str, int] = {}
        for t in tablas:
            for r in t.records:
                estado = r.get_value() or "desconocido"
                conteo[estado] = conteo.get(estado, 0) + 1
        return {k: round(v, 1) for k, v in conteo.items()
                if k != "desconocido"}

    def get_resumen_dia(self, fecha: str,
                        dispositivo: Optional[str] = None) -> dict:
        """Minutos en cada actividad para un día concreto (YYYY-MM-DD)."""
        inicio = f"{fecha}T00:00:00Z"
        fin    = f"{fecha}T23:59:59Z"
        flux = f"""
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: {inicio}, stop: {fin})
  |> filter(fn: (r) => r._measurement == "predicciones" and r._field == "estado")
  |> aggregateWindow(every: 1m, fn: last, createEmpty: false)
"""
        tablas = _query(flux)
        conteo: dict[str, int] = {}
        for t in tablas:
            for r in t.records:
                estado = r.get_value() or "desconocido"
                conteo[estado] = conteo.get(estado, 0) + 1
        return {k: round(v, 1) for k, v in conteo.items()
                if k != "desconocido"}

    def get_historial(self, desde: str, hasta: str,
                      dispositivo: Optional[str] = None) -> list:
        """Predicciones CNN entre dos fechas, agregadas a 1 punto por minuto."""
        flux = f"""
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: {desde}, stop: {hasta})
  |> filter(fn: (r) => r._measurement == "predicciones" and r._field == "estado")
  |> aggregateWindow(every: 1m, fn: last, createEmpty: false)
  |> sort(columns: ["_time"])
"""
        tablas = _query(flux)
        rows = []
        for t in tablas:
            for r in t.records:
                rows.append({
                    "timestamp":   r.get_time().isoformat(),
                    "estado":      r.get_value() or "desconocido",
                    "dispositivo": r.values.get("dispositivo", ""),
                })
        return rows

    def get_ubicacion_actual(self,
                             dispositivo: Optional[str] = None) -> dict:
        """Última posición GPS con fix válido."""
        fd = _filtro_disp(dispositivo)
        flux_lat = f"""
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: -1h)
  |> filter(fn: (r) => r._measurement == "telemetria" and r._field == "lat")
  |> filter(fn: (r) => r._value != 0.0)
  {fd}
  |> last()
"""
        flux_lon = flux_lat.replace('r._field == "lat"', 'r._field == "lon"')
        lat, lon, ts = 0.0, 0.0, None
        for t in _query(flux_lat):
            for r in t.records:
                lat = r.get_value(); ts = r.get_time().isoformat()
        for t in _query(flux_lon):
            for r in t.records:
                lon = r.get_value()
        if ts:
            return {"fix": True, "lat": lat, "lon": lon, "timestamp": ts}
        return {"fix": False, "lat": 0.0, "lon": 0.0, "timestamp": None}

    def listar_perros(self) -> list:
        """Devuelve la lista de perros con datos en InfluxDB."""
        flux = f"""
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: -30d)
  |> filter(fn: (r) => r._measurement == "telemetria" and r._field == "ax")
  |> keep(columns: ["dispositivo", "tamano"])
  |> distinct(column: "dispositivo")
"""
        tablas = _query(flux)
        perros = {}
        for t in tablas:
            for r in t.records:
                disp = r.values.get("dispositivo", "")
                tam  = r.values.get("tamano", "desconocido")
                if disp:
                    perros[disp] = tam
        return [{"dispositivo": d, "tamano": t} for d, t in sorted(perros.items())]


_helpers = InfluxHelpers()
agente.set_helpers(_helpers)


# Inferencia en tiempo real

def _actualizar_prediccion():
    global _ultima_prediccion, _ultima_escritura
    if len(_ventana) == inferencia.VENTANA:
        pred = inferencia.predict(list(_ventana))
        pred["timestamp"] = datetime.datetime.utcnow().isoformat() + "Z"
        _ultima_prediccion = pred
        ahora = time.time()
        if ahora - _ultima_escritura >= 1.0:
            _ultima_escritura = ahora
            try:
                estado = pred["estado"]
                confianza = pred["confianza"]
                ts_ns = time.time_ns()
                line = f'predicciones estado="{estado}",confianza={confianza} {ts_ns}'
                http_requests.post(
                    f"{INFLUX_URL}/api/v2/write",
                    params={"org": INFLUX_ORG, "bucket": INFLUX_BUCKET, "precision": "ns"},
                    headers={"Authorization": f"Token {INFLUX_TOKEN}"},
                    data=line,
                    timeout=0.5,
                )
            except Exception:
                pass


# Endpoints

class MuestraAcel(BaseModel):
    ax: float
    ay: float
    az: float


@app.post("/interno/muestra", include_in_schema=False)
def recibir_muestra(m: MuestraAcel):
    """ingesta.py puede llamar aquí para alimentar el buffer de inferencia."""
    _ventana.append([m.ax, m.ay, m.az])
    _actualizar_prediccion()
    return {"ok": True}


@app.get("/")
def raiz():
    """Health-check del servidor."""
    return {
        "dispositivo_activo": _ultima_prediccion["timestamp"] is not None,
        "agente_ok":          agente.esta_disponible(),
        "modelo_cnn_ok":      inferencia._modelo is not None,
    }


@app.get("/perros")
def listar_perros():
    """Lista todos los perros con datos en InfluxDB."""
    return _helpers.listar_perros()


@app.get("/actividad/actual")
def actividad_actual(dispositivo: Optional[str] = None):
    """Última actividad clasificada por la CNN en tiempo real."""
    if len(_ventana) < inferencia.VENTANA:
        fd = _filtro_disp(dispositivo)
        flux = f"""
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: -5m)
  |> filter(fn: (r) => r._measurement == "telemetria"
       and (r._field == "ax" or r._field == "ay" or r._field == "az"))
  {fd}
  |> pivot(rowKey:["_time"], columnKey:["_field"], valueColumn:"_value")
  |> sort(columns: ["_time"], desc: true)
  |> limit(n: {inferencia.VENTANA})
  |> sort(columns: ["_time"])
"""
        try:
            for t in query_api.query(flux, org=INFLUX_ORG):
                for r in t.records:
                    _ventana.append([r.values.get("ax", 0.0),
                                     r.values.get("ay", 0.0),
                                     r.values.get("az", 0.0)])
            _actualizar_prediccion()
        except Exception:
            pass
    return _ultima_prediccion


@app.get("/actividad/resumen")
def actividad_resumen(horas: int = 24, dispositivo: Optional[str] = None):
    """Minutos en cada actividad en las últimas N horas."""
    return _helpers.get_resumen_horas(horas, dispositivo)


@app.get("/actividad/dia")
def actividad_dia(fecha: Optional[str] = None,
                  dispositivo: Optional[str] = None):
    """Minutos en cada actividad para un día concreto (YYYY-MM-DD). Default: hoy."""
    if fecha is None:
        fecha = datetime.date.today().isoformat()
    return _helpers.get_resumen_dia(fecha, dispositivo)


@app.get("/actividad/historial")
def actividad_historial(desde: str = "-24h", hasta: str = "now()",
                        dispositivo: Optional[str] = None):
    """Historial de actividad. desde/hasta en ISO8601 o relativo (-1h, -24h…)."""
    return _helpers.get_historial(desde, hasta, dispositivo)


@app.get("/ubicacion/actual")
def ubicacion_actual(dispositivo: Optional[str] = None):
    """Última posición GPS con fix válido."""
    return _helpers.get_ubicacion_actual(dispositivo)


@app.get("/ubicacion/trayectoria")
def ubicacion_trayectoria(fecha: Optional[str] = None,
                          dispositivo: Optional[str] = None):
    """Lista de puntos GPS del día para pintar la ruta en el mapa."""
    if fecha is None:
        fecha = datetime.date.today().isoformat()
    inicio = f"{fecha}T00:00:00Z"
    fin    = f"{fecha}T23:59:59Z"
    fd     = _filtro_disp(dispositivo)
    flux = f"""
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: {inicio}, stop: {fin})
  |> filter(fn: (r) => r._measurement == "telemetria"
       and (r._field == "lat" or r._field == "lon"))
  |> filter(fn: (r) => r._value != 0.0)
  {fd}
  |> aggregateWindow(every: 1m, fn: last, createEmpty: false)
  |> pivot(rowKey:["_time"], columnKey:["_field"], valueColumn:"_value")
  |> sort(columns: ["_time"])
"""
    puntos = []
    for t in _query(flux):
        for r in t.records:
            lat = r.values.get("lat")
            lon = r.values.get("lon")
            if lat and lon:
                puntos.append({"lat": lat, "lon": lon,
                               "timestamp": r.get_time().isoformat()})
    return puntos


@app.get("/acelerometro/raw")
def acelerometro_raw(n: int = 50, dispositivo: Optional[str] = None):
    """Últimas N muestras crudas del acelerómetro."""
    fd = _filtro_disp(dispositivo)
    flux = f"""
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: -5m)
  |> filter(fn: (r) => r._measurement == "telemetria"
       and (r._field == "ax" or r._field == "ay" or r._field == "az"))
  {fd}
  |> pivot(rowKey:["_time"], columnKey:["_field"], valueColumn:"_value")
  |> sort(columns: ["_time"], desc: true)
  |> limit(n: {min(n, 500)})
  |> sort(columns: ["_time"])
"""
    muestras = []
    for t in _query(flux):
        for r in t.records:
            muestras.append({
                "timestamp": r.get_time().isoformat(),
                "ax": r.values.get("ax", 0.0),
                "ay": r.values.get("ay", 0.0),
                "az": r.values.get("az", 0.0),
            })
    return muestras


class ChatRequest(BaseModel):
    mensaje: str
    dispositivo: Optional[str] = None


@app.post("/chat")
def chat(req: ChatRequest):
    """Envía un mensaje al agente LLM y devuelve la respuesta en lenguaje natural."""
    if not req.mensaje.strip():
        raise HTTPException(status_code=400, detail="Mensaje vacío.")
    respuesta = agente.chat(req.mensaje, req.dispositivo)
    return {"respuesta": respuesta}
