# Guía — Entrenar y probar el clasificador (CNN)

Esta guía te lleva de "tengo el servidor funcionando" a "tengo una red neuronal entrenada y probada". Cubre tres cosas que sueles preguntar: **qué entra y sale de la red**, **cuántos datos subir a InfluxDB**, y **cómo probar el modelo**.

---

## 1. Qué entra y qué sale de la red (importante)

- **Entrada:** SOLO el acelerómetro (`ax`, `ay`, `az`), en ventanas de 2 s (50 muestras a 25 Hz). Forma `(50, 3)`.
- **Salida:** la actividad: *durmiendo, quieto, caminando o corriendo*.

Lo que **no** entra y por qué:
- **Pulso:** solo fiable en reposo; en movimiento es ruido. Se muestra en la app, no entra en la red.
- **GPS:** dice dónde está, no qué hace. No ayuda a clasificar actividad.
- **Edad:** no es señal de movimiento; no aporta.
- **Peso/tamaño:** no va dentro de la ventana, pero se puede añadir como **dato de contexto** (opción `USAR_PESO_CONTEXTO` en el notebook, desactivada por defecto). Solo aporta con muchos perros de pesos variados; con pocos perros, déjalo desactivado.

---

## 2. Subir datos a InfluxDB (y cuántos)

Los datos los genera el simulador y los guarda la ingesta, igual que antes.

### Cómo subirlos
Con Docker en marcha (`docker compose up -d` en `servidor/`), abre dos terminales en `servidor/` con el entorno activado:

```
# Terminal 1
python ingesta.py
# Terminal 2
python simulador.py
```

El simulador genera 3 perros a 25 Hz y se para solo (alrededor de un minuto).

### ¿Cuántos datos hacen falta?
- **Una ejecución** del simulador produce unas **9000 muestras** (3 perros × ~3000), que tras el ventaneo dan del orden de **300 ventanas**. Con eso **ya puedes entrenar y ver funcionar la red** (es suficiente para validar la tubería).
- Para un resultado más estable, **ejecuta el simulador 2 o 3 veces** (los datos se acumulan en InfluxDB): llegarás a ~1000 ventanas.
- No necesitas más para la fase de simulación: el objetivo aquí es la tubería, no la nota.

### Comprobar cuántos datos tienes
Rápido, desde la terminal (en `servidor/`):
```
python consulta.py
```
O en la web `http://localhost:8086` → **Data Explorer** → bucket `telemetria`: deberías ver los 3 perros (`perro-pequeno`, `perro-mediano`, `perro-grande`).

### Cuando lleguen los datos REALES del perro (futuro)
Aquí sí importa la cantidad y, sobre todo, la **variedad y el etiquetado**:
- Apunta a **varios minutos de cada actividad por perro** (por ejemplo, 5–10 min de cada una: dormir, quieto, caminar, correr).
- Mejor **varios perros de distinto tamaño** que muchísimos datos de uno solo.
- Lo que más cuesta es **etiquetar** (marcar en el vídeo qué hacía el perro en cada momento). Es el cuello de botella; planifica tiempo.

---

## 3. Preparar el entorno de la IA (una vez)

En la carpeta `analisis/`:
```
cd analisis
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```
La descarga de TensorFlow es grande la primera vez; es normal. No necesitas GPU. Usa Python 3.10–3.12.

---

## 4. Abrir y ejecutar el notebook

```
jupyter notebook
```
Abre **`entrenar_clasificador.ipynb`** y ejecuta las celdas **en orden** (Shift + Enter). Qué hace cada bloque:

1. **Parámetros** — define la ventana (2 s) y las entradas. Aquí está el interruptor `USAR_PESO_CONTEXTO` (déjalo en `False` para empezar).
2. **Cargar datos** — trae las señales de InfluxDB. Si dice que no hay datos, vuelve al punto 2 de esta guía.
3. **Explorar** — cuántas muestras hay de cada estado/perro y una gráfica de la señal.
4. **Ventaneo** — corta la señal en ventanas. Verás `Ventanas: (N, 50, 3)`.
5. **Separar/normalizar** — reserva el `perro-grande` para probar (no se entrena con él).
6. **Baseline (Random Forest)** — modelo de referencia + su precisión.
7. **1D-CNN** — la red: entrada `(50,3)`, salida 4 clases. Entrena 30 épocas.
8. **Curvas** — pérdida y precisión por época.
9. **Evaluación** — compara CNN vs baseline, informe por clase y **matriz de confusión** (se guarda `matriz_confusion.png`).
10. **Guardar** — crea `modelo_actividad.keras` y `preprocesado.joblib`.

---

## 5. Probar la red (inferencia)

La **celda 11** del notebook es la prueba: carga el modelo guardado y predice la actividad de una ventana del conjunto de prueba, mostrando la actividad predicha, la real y las probabilidades. Cambia el índice `i` (0, 1, 2, …) para probar distintas ventanas.

Esto es exactamente lo que hará el servidor en producción: coger una ventana de señal nueva y preguntarle al modelo "¿qué está haciendo el perro?".

Qué esperar con datos simulados: la predicha y la real coincidirán casi siempre y con confianza alta (los estados simulados son muy distintos). Con datos reales será más interesante y la matriz de confusión mostrará dónde se confunde (por ejemplo, "quieto" con "durmiendo").

---

## 6. Activar el peso como contexto (opcional)

Si más adelante tienes datos de perros de varios tamaños y quieres probar la mejora:
1. En la celda de parámetros, pon `USAR_PESO_CONTEXTO = True`.
2. Vuelve a ejecutar todo el notebook.

El modelo pasará a tener dos entradas: la señal del acelerómetro y el peso del perro (un número). Aviso honesto: con pocos perros (como el simulador) esto no mejora nada e incluso puede ser irrelevante; solo aporta con un dataset variado. Por eso viene desactivado.

---

## 7. Qué obtienes

En `analisis/`: `modelo_actividad.keras` (el modelo), `preprocesado.joblib` (parámetros para preparar datos nuevos igual que en el entrenamiento) y `matriz_confusion.png` (figura para la memoria). Y, sobre todo, la tubería de entrenamiento lista para los datos reales.

---

## 8. Problemas típicos
- **"No hay datos en InfluxDB":** no ejecutaste simulador + ingesta, o Docker no está arrancado.
- **Error instalando TensorFlow:** usa Python 3.10–3.12.
- **El notebook no encuentra un módulo:** falta activar el entorno (`source venv/bin/activate`) o instalar `requirements.txt`.
- **La CNN da 100 %:** esperado con datos simulados; no es señal de nada malo.
- **Activaste el contexto de peso y no cambia nada:** es normal con pocos perros; déjalo en `False`.
