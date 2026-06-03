"""
consulta.py
-----------
Comprueba desde la terminal que los datos están llegando a InfluxDB,
sin tener que abrir la interfaz web. Muestra las últimas lecturas de pulso.

Ejecutar:  python consulta.py
"""

from influxdb_client import InfluxDBClient

INFLUX_URL = "http://localhost:8086"
INFLUX_TOKEN = "token-dev-arnes-0001"
INFLUX_ORG = "arnes"
INFLUX_BUCKET = "telemetria"

# Consulta en lenguaje Flux (el de InfluxDB 2.x): últimas lecturas de bpm.
consulta = f'''
from(bucket: "{INFLUX_BUCKET}")
  |> range(start: -15m)
  |> filter(fn: (r) => r._measurement == "telemetria")
  |> filter(fn: (r) => r._field == "bpm")
  |> sort(columns: ["_time"], desc: true)
  |> limit(n: 10)
'''


def main():
    with InfluxDBClient(url=INFLUX_URL, token=INFLUX_TOKEN, org=INFLUX_ORG) as c:
        tablas = c.query_api().query(consulta)
        encontrados = 0
        print("Últimas lecturas de pulso (bpm):")
        for t in tablas:
            for r in t.records:
                estado = r.values.get("estado_real", "-")
                print(f"  {r.get_time()}  bpm={r.get_value()}  estado={estado}")
                encontrados += 1
        if encontrados == 0:
            print("  (no hay datos todavía: ¿están corriendo ingesta.py y simulador.py?)")


if __name__ == "__main__":
    main()
