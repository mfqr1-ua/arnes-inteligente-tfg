/*
 * PASO 5 - GPS NEO-6M (GY-GPS6MV2)
 * --------------------------------
 * Objetivo: leer las tramas del GPS y obtener latitud, longitud,
 * numero de satelites y hora. Usamos el segundo puerto serie del
 * ESP32 (Serial2) para no interferir con el monitor (Serial).
 *
 * LIBRERIA NECESARIA (Gestor de Librerias):
 *   "TinyGPSPlus" (de Mikal Hart)
 *
 * Conexiones (el TX y el RX se CRUZAN):
 *   GPS VCC -> 3V3
 *   GPS GND -> GND
 *   GPS TX  -> GPIO26  (lo usamos como RX del ESP32)
 *   GPS RX  -> GPIO27  (lo usamos como TX del ESP32)
 *   Y conecta la ANTENA ceramica al conector del modulo.
 *
 * MUY IMPORTANTE:
 *  - El GPS NO funciona dentro de un edificio. Ponte junto a una
 *    ventana o, mejor, al aire libre.
 *  - El primer "fix" en frio puede tardar de 1 a varios minutos.
 *    Ten paciencia: el LED del modulo parpadea cuando ya tiene fix.
 *
 * Resultado esperado: al principio veras "Satelites: 0" y sin
 * posicion. Cuando enganche, apareceran latitud y longitud reales.
 */

#include <TinyGPSPlus.h>

#define GPS_RX_PIN 26   // recibe lo que envia el TX del GPS
#define GPS_TX_PIN 27   // envia hacia el RX del GPS
#define GPS_BAUD   9600 // velocidad por defecto del NEO-6M

TinyGPSPlus gps;
HardwareSerial GPSserial(2);   // usa UART2 del ESP32

void setup() {
  Serial.begin(115200);
  delay(500);
  GPSserial.begin(GPS_BAUD, SERIAL_8N1, GPS_RX_PIN, GPS_TX_PIN);
  Serial.println("\nPaso 5: leyendo GPS NEO-6M (ponte cerca de una ventana)...");
}

void loop() {
  // Vamos alimentando el parser con cada byte que llega del GPS.
  while (GPSserial.available() > 0) {
    gps.encode(GPSserial.read());
  }

  // Cada 2 s mostramos un resumen del estado.
  static unsigned long ultimo = 0;
  if (millis() - ultimo > 2000) {
    ultimo = millis();

    Serial.print("Satelites: ");
    Serial.print(gps.satellites.isValid() ? gps.satellites.value() : 0);

    if (gps.location.isValid()) {
      Serial.print("  Lat: ");
      Serial.print(gps.location.lat(), 6);
      Serial.print("  Lon: ");
      Serial.print(gps.location.lng(), 6);
    } else {
      Serial.print("  (aun sin posicion)");
    }

    if (gps.time.isValid()) {
      Serial.print("  Hora UTC: ");
      if (gps.time.hour() < 10) Serial.print("0");
      Serial.print(gps.time.hour());   Serial.print(":");
      if (gps.time.minute() < 10) Serial.print("0");
      Serial.print(gps.time.minute()); Serial.print(":");
      if (gps.time.second() < 10) Serial.print("0");
      Serial.print(gps.time.second());
    }
    Serial.println();

    // Aviso si tras 30 s no llega nada: suele ser cableado TX/RX
    // cruzado al reves o alimentacion.
    if (millis() > 30000 && gps.charsProcessed() < 10) {
      Serial.println(">> No llegan datos del GPS. Revisa que TX->26 y RX->27, y la alimentacion.");
    }
  }
}
