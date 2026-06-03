/*
 * PASO 4 - Pulsometro MAX30102
 * ----------------------------
 * Objetivo: leer el sensor optico y obtener una estimacion de
 * pulsaciones por minuto (BPM). Empezamos con lecturas en crudo
 * para entender la senal y luego calculamos el ritmo cardiaco.
 *
 * LIBRERIA NECESARIA (Gestor de Librerias):
 *   "SparkFun MAX3010x Pulse and Proximity Sensor Library"
 *
 * Conexiones:
 *   MAX30102  VIN -> 3V3   GND -> GND   SDA -> GPIO21   SCL -> GPIO22
 *
 * IMPORTANTE (limitacion conocida del TFG):
 * Este sensor optico esta pensado para piel humana sin pelo (dedo,
 * muneca). En un perro solo dara lecturas creibles con MUY buen
 * contacto, en zona de poco pelo y con el animal en reposo. Para
 * probar el sensor AHORA, apoya suavemente la yema de tu dedo sobre
 * el sensor (sin aplastar) y manten la mano quieta unos segundos.
 *
 * Resultado esperado: al poner el dedo, "IR" sube mucho (decenas de
 * miles). Con el dedo quieto, el BPM se estabiliza en un valor
 * plausible (~60-100 en una persona en reposo). Sin dedo, IR es bajo
 * y el BPM no tiene sentido (por eso filtramos por presencia).
 */

#include <Wire.h>
#include "MAX30105.h"
#include "heartRate.h"

#define SDA_PIN 21
#define SCL_PIN 22

MAX30105 sensor;

// Promedio movil simple de los ultimos latidos para suavizar el BPM.
const byte N = 8;
byte tasas[N];
byte idx = 0;
long ultimoLatido = 0;
float bpm = 0;
int bpmPromedio = 0;

void setup() {
  Serial.begin(115200);
  delay(500);
  Wire.begin(SDA_PIN, SCL_PIN);

  Serial.println("\nPaso 4: iniciando MAX30102...");
  if (!sensor.begin(Wire, I2C_SPEED_FAST)) {
    Serial.println("No se encuentra el MAX30102. Revisa el cableado (paso 2).");
    while (true) delay(10);
  }

  // Configuracion suave: LED rojo a intensidad media.
  sensor.setup();
  sensor.setPulseAmplitudeRed(0x1F);
  sensor.setPulseAmplitudeGreen(0);   // este sensor usa rojo e IR

  Serial.println("MAX30102 listo. Apoya el dedo sobre el sensor.");
}

void loop() {
  long ir = sensor.getIR();

  // Si no hay dedo/piel, el valor IR es bajo: no calculamos pulso.
  if (ir < 5000) {
    Serial.println("Sin contacto (acerca el dedo o la piel al sensor)");
    delay(300);
    return;
  }

  // checkForBeat detecta un latido a partir de la senal IR.
  if (checkForBeat(ir)) {
    long ahora = millis();
    long delta = ahora - ultimoLatido;
    ultimoLatido = ahora;

    bpm = 60.0 / (delta / 1000.0);
    if (bpm > 20 && bpm < 255) {
      tasas[idx++] = (byte)bpm;
      idx %= N;
      int suma = 0;
      for (byte i = 0; i < N; i++) suma += tasas[i];
      bpmPromedio = suma / N;
    }
  }

  Serial.print("IR=");        Serial.print(ir);
  Serial.print("  BPM=");     Serial.print(bpm, 1);
  Serial.print("  BPM_prom="); Serial.println(bpmPromedio);
}
