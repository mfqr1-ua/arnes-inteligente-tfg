# agente.py — agente conversacional usando Ollama + datos de InfluxDB

from __future__ import annotations
import datetime
import requests
from typing import Optional

OLLAMA_URL    = "http://localhost:11434/api/generate"
MODELO_OLLAMA = "llama3.2:3b"
TIMEOUT_S     = 60   # segundos máximo esperando respuesta del LLM

_influx_helpers = None  # inyectado desde api.py


def set_helpers(helpers):
    global _influx_helpers
    _influx_helpers = helpers


def esta_disponible() -> bool:
    """Comprueba que Ollama responde."""
    try:
        r = requests.get("http://localhost:11434/api/tags", timeout=3)
        return r.status_code == 200
    except Exception:
        return False


def _geocodificar(lat: float, lon: float) -> str:
    """Convierte coordenadas a nombre de lugar usando Nominatim (OSM)."""
    try:
        r = requests.get(
            "https://nominatim.openstreetmap.org/reverse",
            params={"lat": lat, "lon": lon, "format": "json", "zoom": 14},
            headers={"User-Agent": "ArnesInteligente-TFG/1.0"},
            timeout=3,
        )
        data = r.json()
        addr = data.get("address", {})
        partes = []
        for campo in ("neighbourhood", "suburb", "town", "city", "municipality"):
            if campo in addr:
                partes.append(addr[campo])
                break
        if "state" in addr:
            partes.append(addr["state"])
        return ", ".join(partes) if partes else f"{lat:.4f}, {lon:.4f}"
    except Exception:
        return f"{lat:.4f}, {lon:.4f}"


def _construir_contexto(dispositivo: Optional[str]) -> str:
    """Recopila datos de InfluxDB y los formatea como texto para el LLM."""
    if _influx_helpers is None:
        return "No hay datos disponibles."

    lineas = []

    act = _influx_helpers.get_actividad_actual()
    if act.get("estado") and act["estado"] != "desconocido":
        lineas.append(f"Actividad ahora mismo: {act['estado']} "
                      f"(confianza {act.get('confianza', 0):.0%})")

    fecha_hoy = datetime.date.today().isoformat()
    resumen = _influx_helpers.get_resumen_dia(fecha_hoy, dispositivo)
    if resumen:
        partes = [f"{estado}: {mins} min" for estado, mins in resumen.items()]
        lineas.append(f"Actividad hoy ({fecha_hoy}): {', '.join(partes)}")

    ultima_hora = _influx_helpers.get_resumen_horas(1, dispositivo)
    if ultima_hora:
        partes = [f"{estado}: {mins} min" for estado, mins in ultima_hora.items()]
        lineas.append(f"Última hora: {', '.join(partes)}")

    ubi = _influx_helpers.get_ubicacion_actual(dispositivo)
    if ubi.get("fix"):
        try:
            from datetime import timezone, timedelta
            ts_utc = datetime.datetime.fromisoformat(ubi['timestamp'].replace("Z", "+00:00"))
            ts_local = ts_utc.astimezone(timezone(timedelta(hours=2)))
            ts_str = ts_local.strftime("%H:%M hora local")
        except Exception:
            ts_str = ubi['timestamp'][:16]
        lugar = _geocodificar(ubi['lat'], ubi['lon'])
        lineas.append(f"Ubicación GPS actual: {lugar} "
                      f"(lat={ubi['lat']:.5f}, lon={ubi['lon']:.5f}, a las {ts_str})")
    else:
        lineas.append("GPS: sin fix disponible.")

    return "\n".join(lineas) if lineas else "No hay datos recientes."


def _system_prompt(contexto: str, dispositivo: Optional[str]) -> str:
    perro = dispositivo or "el perro"
    ahora = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    return f"""Eres el asistente inteligente del arnés canino para {perro}.
Respondes preguntas sobre la actividad y ubicación del perro en español, de forma amigable y concisa.
Las actividades posibles son: descansando, caminando, corriendo.
Fecha y hora actual: {ahora}

Datos actuales del perro:
{contexto}

Responde únicamente basándote en estos datos. Si no tienes información suficiente, dilo claramente.
Cuando menciones la ubicación, incluye siempre el nombre del lugar Y las coordenadas (lat, lon).
No inventes datos ni hagas suposiciones."""


def chat(mensaje: str, dispositivo: Optional[str] = None) -> str:
    if not esta_disponible():
        return ("El agente no está disponible. "
                "Asegúrate de que Ollama está corriendo:\n"
                "  ollama serve\n"
                "  ollama pull llama3.2:3b")
    try:
        contexto = _construir_contexto(dispositivo)
        system   = _system_prompt(contexto, dispositivo)

        r = requests.post(OLLAMA_URL, json={
            "model":  MODELO_OLLAMA,
            "system": system,
            "prompt": mensaje,
            "stream": False,
            "options": {"temperature": 0.2},
        }, timeout=TIMEOUT_S)
        r.raise_for_status()
        return r.json().get("response", "Sin respuesta del modelo.")

    except requests.exceptions.ConnectionError:
        return "No se puede conectar a Ollama. ¿Está corriendo? (ollama serve)"
    except requests.exceptions.Timeout:
        return "El modelo tardó demasiado en responder. Prueba con un modelo más pequeño."
    except Exception as e:
        return f"Error al procesar la consulta: {e}"
