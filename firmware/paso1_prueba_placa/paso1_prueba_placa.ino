/*
 * PASO 1 - Prueba de placa (ESP32-PICO-KIT-1 V1.0)
 * ------------------------------------------------
 * Objetivo: confirmar que la placa programa, que el USB funciona
 * y que el monitor serie muestra texto. Parpadea ademas el LED
 * de a bordo si esta presente.
 *
 * Como usarlo:
 *  1. Selecciona la placa "ESP32 PICO-D4" (o "ESP32 Dev Module").
 *  2. Sube este sketch.
 *  3. Abre el Monitor Serie a 115200 baudios.
 *  4. Debes ver "Hola desde la ESP32-PICO-KIT" cada segundo.
 *
 * Si no ves nada: revisa el cable USB (que sea de datos, no solo
 * de carga), el puerto COM seleccionado y la velocidad del monitor.
 */

// En muchas ESP32-PICO-KIT el LED de usuario esta en GPIO2.
// Si tu placa no tiene LED, no pasa nada: solo veras el texto.
#define LED_PIN 2

void setup() {
  Serial.begin(115200);
  delay(500);              // pequena espera para que el puerto se estabilice
  pinMode(LED_PIN, OUTPUT);
  Serial.println();
  Serial.println("=================================");
  Serial.println(" Paso 1: la placa funciona :)");
  Serial.println("=================================");
}

void loop() {
  digitalWrite(LED_PIN, HIGH);
  Serial.println("Hola desde la ESP32-PICO-KIT");
  delay(500);
  digitalWrite(LED_PIN, LOW);
  delay(500);
}
