/*
 * PASO 6 - Integracion de sensores (acelerometro + GPS)
 * -----------------------------------------------------
 * Objetivo: leer el ACELEROMETRO (MPU6500) y el GPS (NEO-6M) a la vez,
 * en un mismo programa, y sacarlo por el Monitor Serie. Es el paso
 * previo a anadir WiFi + MQTT (paso 7).
 *
 * El pulsometro NO se incluye (descartado del producto final; queda
 * como prueba de concepto validada en los pasos anteriores).
 *
 * LIBRERIAS NECESARIAS (Gestor de Librerias):
 *   - "FastIMU"      -> acelerometro MPU6500
 *   - "TinyGPSPlus"  -> parser del GPS NEO-6M
 *
 * Conexiones:
 *   MPU6500  VCC->3V3  GND->GND  SDA->GPIO21  SCL->GPIO22
 *   GPS      VCC->3V3  GND->GND  TX->GPIO26   RX->GPIO27
 *   (Antena del GPS conectada, cara blanca al cielo / pegada a una ventana.)
 *
 * Salida (una linea por segundo):
 *   - ultima lectura del acelerometro en g (ax, ay, az)
 *   - "Hz": numero de muestras tomadas en el ultimo segundo (deberia ser ~25)
 *   - estado del GPS: satelites y, si hay senal, latitud/longitud
 *
 * Que comprobar:
 *   - Los valores del acelerometro cambian al mover la placa.
 *   - "Hz" se mantiene cerca de 25 (el muestreo va fino aunque el GPS este activo).
 *   - Con la antena al cielo, tras unos minutos suben los satelites y aparece lat/lon.
 */

#include <FastIMU.h>
#include <Wire.h>
#include <TinyGPSPlus.h>

// ---------- Acelerometro (MPU6500) ----------
#define SDA_PIN 21
#define SCL_PIN 22
#define IMU_ADDR 0x68
MPU6500 IMU;
calData calib = { 0 };
AccelData accel;

// ---------- GPS (NEO-6M) ----------
#define GPS_RX_PIN 26   // pin del ESP32 que RECIBE  -> va al TX del GPS
#define GPS_TX_PIN 27   // pin del ESP32 que TRANSMITE -> va al RX del GPS
#define GPS_BAUD 9600
TinyGPSPlus gps;
HardwareSerial GPSserial(2);   // UART2 del ESP32

// ---------- Muestreo ----------
const unsigned long PERIODO_MS = 40;   // 40 ms = 25 Hz (frecuencia del acelerometro)
unsigned long ultimoMuestreo = 0;
unsigned long ultimoResumen = 0;
unsigned int  muestras = 0;            // cuenta muestras por segundo (para medir Hz real)

// ultimos valores leidos del acelerometro
float ax = 0, ay = 0, az = 0;

void setup() {
  Serial.begin(115200);
  delay(1000);

  // --- Acelerometro ---
  Wire.begin(SDA_PIN, SCL_PIN);
  Wire.setClock(100000);
  Serial.println("\nPaso 6: iniciando sensores (acelerometro + GPS)...");

  int err = IMU.init(calib, IMU_ADDR);
  if (err != 0) {
    Serial.print("Error al iniciar el MPU6500, codigo: ");
    Serial.println(err);
    while (true) delay(10);
  }
  Serial.println("Acelerometro MPU6500 listo.");

  // --- GPS ---
  GPSserial.begin(GPS_BAUD, SERIAL_8N1, GPS_RX_PIN, GPS_TX_PIN);
  Serial.println("GPS NEO-6M iniciado (el primer enganche puede tardar minutos).");
  Serial.println("-------------------------------------------------------------");
}

void loop() {
  // 1) Alimentar el parser del GPS con todo lo que llegue por el puerto serie
  while (GPSserial.available() > 0) {
    gps.encode(GPSserial.read());
  }

  unsigned long ahora = millis();

  // 2) Muestrear el acelerometro a 25 Hz
  if (ahora - ultimoMuestreo >= PERIODO_MS) {
    ultimoMuestreo = ahora;
    IMU.update();
    IMU.getAccel(&accel);
    ax = accel.accelX;
    ay = accel.accelY;
    az = accel.accelZ;
    muestras++;
  }

  // 3) Cada segundo, sacar un resumen por el Monitor
  if (ahora - ultimoResumen >= 1000) {
      ultimoResumen = ahora;

    Serial.print("ACEL g: ");
    Serial.print(ax, 3); Serial.print(", ");
    Serial.print(ay, 3); Serial.print(", ");
    Serial.print(az, 3);

    Serial.print("  | Hz: ");
    Serial.print(muestras);
    muestras = 0;

    Serial.print("  | GPS sat: ");
    Serial.print(gps.satellites.isValid() ? gps.satellites.value() : 0);
    if (gps.location.isValid()) {
      Serial.print("  lat: "); Serial.print(gps.location.lat(), 6);
      Serial.print("  lon: "); Serial.print(gps.location.lng(), 6);
    } else {
      Serial.print("  (sin fix todavia)");
    }
    Serial.println();
  }
}
