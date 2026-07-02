"""
Uso: python etiquetar.py <estado> <inicio_UTC> <fin_UTC>
Ejemplo: python etiquetar.py caminando 2026-06-27T10:25:00Z 2026-06-27T10:32:00Z
Estados válidos: descansando  caminando  corriendo
"""

import sys
from influxdb_client import InfluxDBClient, Point, WritePrecision
from influxdb_client.domain.write_precision import WritePrecision

INFLUX_URL   = "http://localhost:8086"
INFLUX_TOKEN = "token-dev-arnes-0001"
INFLUX_ORG   = "arnes"
INFLUX_BUCKET = "telemetria"

ESTADOS_VALIDOS = {"descansando", "caminando", "corriendo"}

CAMPOS = ["ax", "ay", "az", "lat", "lon", "bpm"]


def main():
    if len(sys.argv) != 4:
        print(__doc__)
        sys.exit(1)

    estado, inicio, fin = sys.argv[1], sys.argv[2], sys.argv[3]

    if estado not in ESTADOS_VALIDOS:
        print(f"Estado '{estado}' no válido. Usa uno de: {sorted(ESTADOS_VALIDOS)}")
        sys.exit(1)

    client    = InfluxDBClient(url=INFLUX_URL, token=INFLUX_TOKEN, org=INFLUX_ORG)
    query_api = client.query_api()
    write_api = client.write_api()
    delete_api = client.delete_api()

    # 1. Leer todos los puntos del rango (pivot: un campo por columna)
    query = f"""
    from(bucket: "{INFLUX_BUCKET}")
      |> range(start: {inicio}, stop: {fin})
      |> filter(fn: (r) => r._measurement == "telemetria")
      |> pivot(
           rowKey:      ["_time", "dispositivo", "tamano", "estado_real"],
           columnKey:   ["_field"],
           valueColumn: "_value"
         )
    """
    tables = query_api.query(query)

    puntos = []
    for table in tables:
        for r in table.records:
            p = (
                Point("telemetria")
                .tag("dispositivo", r.values.get("dispositivo", "desconocido"))
                .tag("tamano",      r.values.get("tamano",      "desconocido"))
                .tag("estado_real", estado)
                .time(r.get_time(), WritePrecision.NS)
            )
            for campo in CAMPOS:
                if r.values.get(campo) is not None:
                    p = p.field(campo, float(r.values[campo]))
            puntos.append(p)

    if not puntos:
        print("No se encontraron puntos en ese rango. Comprueba las horas (UTC).")
        client.close()
        return

    print(f"  {len(puntos)} puntos encontrados.")

    # 2. Borrar el rango original
    delete_api.delete(inicio, fin, '_measurement="telemetria"',
                      bucket=INFLUX_BUCKET, org=INFLUX_ORG)
    print(f"  Puntos originales eliminados.")

    # 3. Reescribir con la nueva etiqueta
    write_api.write(bucket=INFLUX_BUCKET, record=puntos)
    write_api.close()
    print(f"  Guardados con estado_real='{estado}'. Listo.")

    client.close()


if __name__ == "__main__":
    main()
