# Lista de componentes

Componentes utilizados en el prototipo del arnés inteligente.

| Componente | Modelo / referencia | Función | Conexión | Notas |
|-----------|---------------------|---------|----------|-------|
| Microcontrolador | ESP32-PICO-KIT-1 (ESP32-PICO-D4) | Cerebro del nodo: lee sensores y envía por WiFi | USB / WiFi | GPIO16 y GPIO17 reservados internamente (no usar) |
| Acelerómetro/giroscopio | MPU6050 (GY-521) | Detectar actividad, sueño y posibles caídas | I²C (0x68), pines 21/22 | Señal de entrada para la CNN |
| Pulsómetro óptico | MAX30102 (GY-MAX30102) | Frecuencia cardíaca | I²C (0x57), pines 21/22 | Fiable solo en reposo y con buen contacto |
| GPS | u-blox NEO-6M (GY-GPS6MV2) + antena cerámica | Ubicación | UART, pines 26/27 (TX/RX cruzados) | No engancha en interiores; tarda en el primer *fix* |
| Batería | LiPo 1S 3,7 V 2000 mAh | Alimentación autónoma | — | Solo en la fase de autonomía |
| Módulo de carga | eletechsup DD07CRTA (basado en TP4056) | Carga y protección de la LiPo | BAT → 5V/VIN del ESP32 | NO regula a 3,3 V; nunca conectar su salida al pin 3V3 |
| Protoboard | 400 puntos | Prototipado | — | El ESP32 se monta a caballo del canal central |
| Cables jumper | macho-macho y macho-hembra | Conexiones | — | Los macho-hembra permiten colgar los sensores sin ocupar la protoboard |
| Tiras de pines | — | Soldar a los sensores | — | Hay que soldarlas antes de montar |

## Alimentación (resumen de seguridad)

- Durante el desarrollo, alimentar el ESP32 **por USB**.
- El ESP32 trabaja a **3,3 V** y **no tolera 5 V** en sus pines.
- Todos los sensores se alimentan desde el pin **3V3** de la placa (o desde el raíl de 3,3 V de la protoboard).
- En la fase de batería: LiPo → módulo de carga; la salida **BAT** del módulo va al pin **5V/VIN**, nunca al **3V3**.

## Pendiente / posibles ampliaciones

- Migración a una placa ESP32 con cargador LiPo y regulación integrados (mejor autonomía).
- Sensor de peso para el comedero (control de alimentación) — trabajo futuro.
- Cámara para vídeo en tiempo real — trabajo futuro.
- Módulo celular (GSM/LTE) para rastreo en exteriores — trabajo futuro.
