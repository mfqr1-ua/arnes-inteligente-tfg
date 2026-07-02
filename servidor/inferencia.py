# inferencia.py — carga el modelo CNN y expone predict(ventana)

import os
import numpy as np

VENTANA = 50   # muestras (2 s × 25 Hz)

_modelo  = None
_prep    = None


def _cargar():
    global _modelo, _prep
    base = os.path.dirname(__file__)
    modelo_path = os.path.abspath(os.path.join(base, "..", "analisis", "modelo_actividad.keras"))
    prep_path   = os.path.abspath(os.path.join(base, "..", "analisis", "preprocesado.joblib"))
    try:
        import tensorflow as tf
        import joblib
        _modelo = tf.keras.models.load_model(modelo_path)
        _prep   = joblib.load(prep_path)
        print(f"[inferencia] Modelo CNN cargado. Clases: {_prep['clases']}")
    except Exception as e:
        print(f"[inferencia] Modelo no disponible ({e}). Predicciones = 'desconocido'.")
        _modelo = None
        _prep   = None


_cargar()


def predict(ventana: list[list[float]]) -> dict:
    """
    ventana: lista de 50 listas [ax, ay, az] en g.
    Devuelve { "estado": str, "confianza": float, "probabilidades": dict }.
    """
    if _modelo is None or _prep is None:
        return {"estado": "desconocido", "confianza": 0.0, "probabilidades": {}}

    arr = np.array(ventana, dtype=np.float32)
    if arr.shape != (VENTANA, 3):
        return {"estado": "desconocido", "confianza": 0.0, "probabilidades": {}}

    mag = np.linalg.norm(arr, axis=1, keepdims=True)
    arr = np.concatenate([arr, mag], axis=1)  # (VENTANA, 4)

    mu = np.array(_prep["mu"], dtype=np.float32)
    sd = np.array(_prep["sd"], dtype=np.float32)
    arr = (arr - mu) / sd

    n_canales = arr.shape[1]
    X = arr.reshape(1, VENTANA, n_canales)
    probs = _modelo.predict(X, verbose=0)[0]
    idx = int(np.argmax(probs))
    clases = _prep["clases"]

    return {
        "estado":         clases[idx],
        "confianza":      round(float(probs[idx]), 3),
        "probabilidades": {c: round(float(p), 3) for c, p in zip(clases, probs)},
    }
