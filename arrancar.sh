#!/bin/bash
# Arranca todos los servicios del Arnés Inteligente

DIR="$(cd "$(dirname "$0")" && pwd)"
SERVIDOR="$DIR/servidor"
VENV="$SERVIDOR/venv/bin/python"
LOG="$DIR/logs"

mkdir -p "$LOG"

echo "=============================="
echo "  Arnés Inteligente - Inicio  "
echo "=============================="

# 1. Docker (InfluxDB + MQTT)
echo "[1/4] Arrancando Docker (InfluxDB + MQTT)..."
docker compose -f "$SERVIDOR/docker-compose.yml" up -d
sleep 3

# 2. Ollama (systemd service, arranca solo con el sistema)
echo "[2/4] Comprobando Ollama..."
if curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
    echo "      Ollama disponible."
else
    echo "      Ollama no responde. Comprueba: sudo systemctl status ollama"
fi

# 3. Ingesta MQTT -> InfluxDB
echo "[3/4] Arrancando ingesta MQTT..."
"$VENV" "$SERVIDOR/ingesta.py" > "$LOG/ingesta.log" 2>&1 &
echo "      Ingesta arrancada (log: logs/ingesta.log)"

# 4. Backend FastAPI
echo "[4/4] Arrancando backend FastAPI..."
cd "$SERVIDOR"
"$SERVIDOR/venv/bin/uvicorn" api:app --host 0.0.0.0 --port 8000
