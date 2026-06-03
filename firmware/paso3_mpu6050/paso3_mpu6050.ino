/*
 * PASO 3 - Acelerometro/giroscopio MPU6050
 * ----------------------------------------
 * Objetivo: leer aceleracion (3 ejes) y giro (3 ejes) y ver que
 * cambian al mover la placa. Esta es la senal mas importante del
 * TFG: es la que luego alimentara el clasificador de actividad.
 *
 * LIBRERIA NECESARIA (instalar desde el Gestor de Librerias):
 *   "Adafruit MPU6050"  (instala tambien Adafruit Unified Sensor
 *    y Adafruit BusIO cuando lo pida).
 *
 * Conexiones:
 *   MPU6050  VCC -> 3V3   GND -> GND   SDA -> GPIO21   SCL -> GPIO22
 *   (INT -> GPIO25 es opcional; lo usaremos mas adelante para
 *    despertar la placa por movimiento.)
 *
 * Resultado esperado: filas con ax, ay, az en m/s^2 y gx, gy, gz
 * en rad/s. En reposo, una de las componentes de aceleracion debe
 * marcar cerca de 9.8 (la gravedad). Al mover/girar la placa, los
 * valores cambian.
 *
 * Nota: muestreamos a unos 50 Hz (cada 20 ms). En el TFG fijaremos
 * la frecuencia definitiva al construir el dataset.
 */

#include <Adafruit_MPU6050.h>
#include <Adafruit_Sensor.h>
#include <Wire.h>

#define SDA_PIN 21
#define SCL_PIN 22

Adafruit_MPU6050 mpu;

void setup() {
  Serial.begin(115200);
  delay(500);
  Wire.begin(SDA_PIN, SCL_PIN);

  Serial.println("\nPaso 3: iniciando MPU6050...");
  if (!mpu.begin()) {
    Serial.println("No se encuentra el MPU6050. Revisa el cableado (paso 2).");
    while (true) delay(10);   // se detiene aqui
  }
  Serial.println("MPU6050 listo.");

  // Rangos: +-8g de aceleracion y +-500 grados/s de giro son
  // razonables para un perro. Filtro a 21 Hz para reducir ruido.
  mpu.setAccelerometerRange(MPU6050_RANGE_8_G);
  mpu.setGyroRange(MPU6050_RANGE_500_DEG);
  mpu.setFilterBandwidth(MPU6050_BAND_21_HZ);
  delay(100);

  // Cabecera para que sea facil de leer (o de exportar como CSV).
  Serial.println("t_ms,ax,ay,az,gx,gy,gz");
}

void loop() {
  sensors_event_t a, g, temp;
  mpu.getEvent(&a, &g, &temp);

  Serial.print(millis());        Serial.print(",");
  Serial.print(a.acceleration.x, 3); Serial.print(",");
  Serial.print(a.acceleration.y, 3); Serial.print(",");
  Serial.print(a.acceleration.z, 3); Serial.print(",");
  Serial.print(g.gyro.x, 3);     Serial.print(",");
  Serial.print(g.gyro.y, 3);     Serial.print(",");
  Serial.println(g.gyro.z, 3);

  delay(20);   // ~50 Hz
}
