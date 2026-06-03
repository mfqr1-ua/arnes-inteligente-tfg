/*
 * PASO 2 - Escaner I2C
 * --------------------
 * Objetivo: detectar los dos sensores que hablan por I2C
 * (el acelerometro MPU6050 y el pulsometro MAX30102) y confirmar
 * que el cableado de datos es correcto.
 *
 * Conexiones (ambos sensores comparten SDA y SCL):
 *   MPU6050  VCC -> 3V3   GND -> GND   SDA -> GPIO21   SCL -> GPIO22
 *   MAX30102 VIN -> 3V3   GND -> GND   SDA -> GPIO21   SCL -> GPIO22
 *
 * En la protoboard: lleva 3V3 y GND de la placa a las dos lineas
 * de alimentacion (+ y -) y de ahi a cada sensor. SDA de los dos
 * sensores al mismo punto (GPIO21); SCL de los dos al mismo (GPIO22).
 *
 * Resultado esperado en el Monitor Serie (115200):
 *   Dispositivo encontrado en 0x57   <- MAX30102
 *   Dispositivo encontrado en 0x68   <- MPU6050
 *
 * Si no aparece ninguno: revisa alimentacion y que SDA/SCL no esten
 * cruzados. No necesitas resistencias extra: los modulos GY-* ya
 * llevan sus resistencias pull-up.
 */

#include <Wire.h>

#define SDA_PIN 21
#define SCL_PIN 22

void setup() {
  Serial.begin(115200);
  delay(500);
  Wire.begin(SDA_PIN, SCL_PIN);
  Serial.println("\nPaso 2: escaneando el bus I2C...");
}

void loop() {
  byte encontrados = 0;
  for (byte dir = 1; dir < 127; dir++) {
    Wire.beginTransmission(dir);
    byte error = Wire.endTransmission();
    if (error == 0) {
      Serial.print("Dispositivo encontrado en 0x");
      if (dir < 16) Serial.print("0");
      Serial.print(dir, HEX);
      if (dir == 0x68) Serial.print("  <- MPU6050");
      if (dir == 0x57) Serial.print("  <- MAX30102");
      Serial.println();
      encontrados++;
    }
  }
  if (encontrados == 0) {
    Serial.println("No se ha encontrado ningun dispositivo I2C. Revisa el cableado.");
  } else {
    Serial.print("Total encontrados: ");
    Serial.println(encontrados);
  }
  Serial.println("---");
  delay(3000);   // repite cada 3 s para que puedas ir probando cables
}
