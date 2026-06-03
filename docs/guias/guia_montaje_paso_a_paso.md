# Guía paso a paso (sin prisa) — Montaje del arnés inteligente

Esta guía te lleva de la mano desde la caja de componentes hasta ver datos de los tres sensores en la pantalla del ordenador. Ve **una casilla cada vez** y no pases a la siguiente hasta que la anterior funcione. No hay paso "obvio": están todos escritos.

Material que vas a usar: la placa **ESP32-PICO-KIT**, el **MPU6050** (azul, acelerómetro), el **MAX30102** (morado, pulsómetro), el **GPS NEO-6M** (azul, con antena cuadrada), la **protoboard** (placa blanca con agujeros), los **cables jumper** (macho-macho y macho-hembra), las **tiras de pines** sueltas, el **soldador**, la **batería LiPo** y el **módulo de carga verde**. La batería y el módulo verde NO se usan hasta el final.

Ten al lado el dibujo `esquema_conexiones` que te pasé: esta guía es la versión "en palabras" de ese dibujo.

---

## PARTE A — Entender la protoboard (5 minutos de lectura, importante)

Antes de tocar nada, hay que entender cómo conectan los agujeros de la protoboard por dentro. Si esto lo tienes claro, no te equivocarás al cablear.

1. Coloca la protoboard delante de ti en horizontal (más ancha que alta).
2. Mira los **bordes de arriba y de abajo**: hay dos líneas largas, una marcada con **+** (y a veces raya roja) y otra con **−** (raya azul). Son los **raíles de alimentación**. Todos los agujeros de una misma línea horizontal están conectados entre sí a lo largo de toda la placa. Usaremos el **+** para los 3,3 V y el **−** para GND (tierra/negativo).
3. Mira la **zona central**: hay muchas columnas de agujeros y una **ranura/canal en el medio** que parte la placa en mitad de arriba y mitad de abajo.
4. Regla de oro de la zona central: los **5 agujeros de una misma columna vertical** (por ejemplo a, b, c, d, e de la columna 10) están conectados entre sí. Pero **no** están conectados con la columna de al lado, ni con la otra mitad que está al otro lado de la ranura.
5. Resumen: **raíles = horizontal y largos; columnas centrales = verticales y de 5 en 5; la ranura del medio separa**.

Por qué importa la ranura: los chips y placas alargadas (como tu ESP32) se colocan **montados a caballo sobre la ranura**, de forma que la fila de pines de un lado cae en una mitad y la del otro lado en la otra mitad. Así cada pin queda aislado de su pareja de enfrente y puedes usarlo por separado.

---

## PARTE B — Soldar las tiras de pines (sin esto nada encaja)

Tus tres sensores vienen con las tiras de pines **sueltas** (las tiritas negras con patas metálicas). Hay que soldarlas a cada sensor para poder pincharlos en la protoboard. Si ya vienen soldados de fábrica, sáltate esta parte.

**Qué necesitas:** soldador caliente, estaño, una esponja húmeda o latón para limpiar la punta, y la protoboard como "tercera mano".

1. Enchufa el soldador y deja que caliente del todo (unos minutos). Cuando esté listo, el estaño funde nada más tocarlo.
2. Corta (o parte por la ranura) una tira de pines con el número de pines que tenga el sensor. Cuenta los agujeros del sensor: el MPU6050 suele tener 8, el MAX30102 unos 5–7, el GPS 4 o 5.
3. **Truco para que queden rectos:** pincha la tira de pines en la protoboard con el lado **largo** de las patas hacia abajo (clavado en la placa) y el lado **corto** hacia arriba. Apoya el sensor encima, con los agujeros encajando en las patas cortas. La protoboard lo sujeta todo recto mientras sueldas.
4. Suelda **un solo pin** primero: toca a la vez la pata y el anillo metálico del sensor con la punta del soldador durante 1–2 segundos, y aplica un poquito de estaño. Debe formarse un cono brillante que moja pata y anillo. Retira el estaño y luego el soldador.
5. Comprueba que el sensor ha quedado recto. Si está torcido, recalienta ese único punto y endereza.
6. Suelda **el resto de pines**, uno a uno. Cada unión: calienta pata+anillo, añade un poco de estaño, retira.
7. Repite con los otros dos sensores.
8. Revisa que no haya dos uniones tocándose con un puente de estaño (eso haría cortocircuito). Si lo ves, recaliéntalo y retira el sobrante.

Si nunca has soldado: practica primero en un pin que no importe. Calienta SIEMPRE la pieza, no eches el estaño sobre la punta directamente.

---

## PARTE C — Preparar el software en el ordenador

Esto se hace una sola vez. Al terminar, podrás programar la placa.

### C.1. Instalar el programa Arduino IDE
1. Entra en la web oficial de Arduino y descarga **Arduino IDE** (la versión 2.x) para tu sistema (Windows, Mac o Linux).
2. Instálalo con las opciones por defecto. Si Windows te pregunta por instalar controladores/drivers durante la instalación, acepta.

### C.2. Añadir el soporte para placas ESP32
El Arduino IDE no conoce el ESP32 de fábrica. Hay que añadirlo:
1. Abre Arduino IDE.
2. Ve al menú **Archivo → Preferencias** (en Mac: **Arduino IDE → Preferences**).
3. Busca el campo **"Gestor de URLs de tarjetas adicionales"** (Additional boards manager URLs).
4. Pega esta dirección y dale a OK:
   ```
   https://espressif.github.io/arduino-esp32/package_esp32_index.json
   ```
5. Ve al menú **Herramientas → Placa → Gestor de tarjetas** (Tools → Board → Boards Manager).
6. En el buscador escribe **esp32**. Aparecerá **"esp32 by Espressif Systems"**. Pulsa **Instalar**. Tarda un rato (descarga bastantes megas). Espera a que termine.

### C.3. Instalar el driver USB (solo si hace falta)
La ESP32-PICO-KIT lleva un chip USB-serie de Silicon Labs (CP2102). En la mayoría de ordenadores actuales se reconoce solo. Si más adelante (paso D.4) **no aparece ningún puerto COM**, descarga e instala el **driver CP210x VCP** de Silicon Labs desde su web oficial y reinicia.

### C.4. Instalar las librerías de los sensores
Las librerías son "traductores" que permiten hablar con cada sensor.
1. Abre **Herramientas → Gestionar librerías** (o el icono de los libritos en la barra lateral).
2. Busca e instala, una por una:
   - **Adafruit MPU6050** — al instalarla te pedirá instalar también **Adafruit Unified Sensor** y **Adafruit BusIO**: acepta instalar todo.
   - **SparkFun MAX3010x Pulse and Proximity Sensor Library** — para el pulsómetro.
   - **TinyGPSPlus** (de Mikal Hart) — para el GPS.

Con esto el software ya está listo.

---

## PARTE D — Primera prueba: que la placa viva (Paso 1)

Aquí solo enchufamos la placa, sin sensores todavía.

### D.1. Colocar la ESP32 en la protoboard
1. Coge la **ESP32-PICO-KIT**.
2. Colócala **a caballo sobre la ranura central** de la protoboard, hacia el **extremo izquierdo** de la placa. Es decir: la fila de pines de un lado queda en la mitad de arriba y la del otro lado en la mitad de abajo, con la ranura justo por debajo del centro de la placa.
3. Empuja suave y de forma uniforme hasta que todos los pines entren. No fuerces de golpe en una esquina.
4. Deja libre el lado derecho de la protoboard para los sensores.

### D.2. Conectar la placa al ordenador
1. Coge el **cable USB**. Importante: tiene que ser un cable **de datos**, no solo de carga (algunos cables baratos solo cargan). Si dudas, usa el que venía con un móvil para sincronizar.
2. Conecta el cable al conector micro-USB de la ESP32 y el otro extremo al ordenador.
3. Debería encenderse un LED en la placa.

### D.3. Cargar el primer programa
1. Abre el archivo `paso1_prueba_placa.ino` en Arduino IDE (Archivo → Abrir, y busca el archivo que te pasé).
2. Ve a **Herramientas → Placa** y selecciona, dentro de ESP32, la opción **"ESP32 PICO-D4"**. Si no la encuentras, elige **"ESP32 Dev Module"** (funciona igual).
3. Ve a **Herramientas → Puerto** y selecciona el puerto que haya aparecido (en Windows será algo como **COM3, COM4…**; en Mac/Linux algo como **/dev/cu.SLAB...** o **/dev/ttyUSB0**). Si no aparece ningún puerto, repasa C.3 (driver) y prueba otro cable USB.
4. Pulsa el botón de **subir** (la flecha → en la esquina superior izquierda).
5. Espera. Abajo verás "Compilando" y luego "Subiendo". 

### D.4. Posible truco al subir (botón BOOT)
Algunas placas necesitan ayuda para entrar en modo programación. **Si al subir se queda parado** en "Connecting......" con puntos:
1. Mantén pulsado el botón **BOOT** (o **IO0**) de la placa.
2. Sin soltarlo, pulsa una vez **EN** (o **RST/reset**) y suéltalo.
3. Suelta **BOOT**.
4. Vuelve a darle a subir. (En muchas placas no hace falta; pruébalo solo si se atasca.)

### D.5. Ver el resultado
1. Abre el **Monitor Serie**: menú **Herramientas → Monitor Serie** (o el icono de lupa arriba a la derecha).
2. Abajo a la derecha del monitor, pon la velocidad en **115200 baudios**.
3. Debes ver aparecer cada segundo: `Hola desde la ESP32-PICO-KIT`.

Si lo ves: **enhorabuena, la placa programa y se comunica.** Ya tienes lo más difícil del entorno resuelto. Si no lo ves, no sigas: revisa puerto, velocidad 115200 y cable.

---

## PARTE E — Montar la alimentación común (raíles)

Antes de poner sensores, preparamos los dos raíles de la protoboard. Esto evita un lío de cables luego. **Trabaja siempre con el USB desconectado** mientras pinchas o quitas cables; lo vuelves a enchufar para probar.

Necesitas cables jumper macho-macho (los que tienen pin metálico en las dos puntas).

1. Desconecta el USB.
2. Localiza en tu ESP32 el pin etiquetado **3V3** (a veces "3.3V"). Coge un cable **rojo** (el color es solo para que te aclares). Pincha un extremo en un agujero **libre de la misma columna** donde está el pin 3V3, y el otro extremo en el **raíl + (rojo)** de arriba de la protoboard.
3. Localiza un pin etiquetado **GND**. Coge un cable **negro**. Un extremo a un agujero libre de la columna del GND, el otro al **raíl − (azul/negro)** de arriba.
4. Ahora "puentea" los raíles de arriba con los de abajo (porque los sensores de abajo necesitarán corriente también). Con un cable rojo, une el **raíl + de arriba** con el **raíl + de abajo** (en un extremo de la placa). Con un cable negro, une el **raíl − de arriba** con el **raíl − de abajo**.

A partir de ahora tienes 3,3 V disponible en cualquier agujero **+** y GND en cualquier agujero **−** de toda la protoboard. Eso simplifica todo lo demás.

> Regla de seguridad que no debes olvidar nunca: a estos raíles van **3,3 V**, no 5 V. Y los sensores se alimentan **desde estos raíles**, nunca directamente de la batería.

---

## PARTE F — Conectar el acelerómetro MPU6050

Es el sensor más importante del proyecto (de él saldrán los datos para la IA). Vamos a conectarlo y comprobarlo junto con el pulsómetro en el escáner.

### F.1. Colocar el MPU6050 en la protoboard
1. USB desconectado.
2. Pincha el MPU6050 en la **zona central derecha** de la protoboard, en la mitad de abajo por ejemplo, con sus pines entrando cada uno en una **columna distinta**. Que quede firme.
3. Localiza en el sensor las etiquetas: **VCC, GND, SDA, SCL** (y puede tener XDA, XCL, ADO, INT, que de momento no usamos, salvo INT que es opcional).

### F.2. Cablear el MPU6050 (4 cables)
Cada cable va de un agujero libre de la columna del pin del sensor, al destino:
1. **VCC** → un agujero del **raíl + (3,3 V)**. (cable rojo)
2. **GND** → un agujero del **raíl − (GND)**. (cable negro)
3. **SDA** → al pin **21** de la ESP32 (a un agujero libre de la columna del pin 21). (cable azul)
4. **SCL** → al pin **22** de la ESP32 (columna del pin 22). (cable verde)

Eso es todo para el MPU por ahora. El pin **INT** lo dejamos sin conectar (es opcional, para más adelante).

---

## PARTE G — Conectar el pulsómetro MAX30102

El MAX30102 comparte el bus I²C con el MPU: sus SDA y SCL van a los **mismos** pines 21 y 22.

### G.1. Colocar el MAX30102
1. USB desconectado.
2. Pincha el MAX30102 en otra zona libre de la protoboard, pines en columnas distintas.
3. Localiza sus etiquetas: **VIN (o VCC), GND, SDA, SCL** (puede tener también INT, que no usamos).

### G.2. Cablear el MAX30102 (4 cables)
1. **VIN** → **raíl + (3,3 V)**. (rojo)
2. **GND** → **raíl − (GND)**. (negro)
3. **SDA** → pin **21** de la ESP32 (el mismo que el MPU; pincha en otro agujero libre de la columna del 21). (azul)
4. **SCL** → pin **22** de la ESP32 (el mismo que el MPU). (verde)

Que dos sensores compartan SDA y SCL es lo normal en I²C: cada uno tiene una "dirección" distinta y no se pisan.

---

## PARTE H — Comprobar que el ordenador "ve" los dos sensores (Paso 2)

Este es el chequeo más útil de todos.

1. Vuelve a enchufar el USB.
2. Abre `paso2_escaner_i2c.ino` en Arduino IDE.
3. Comprueba que la placa y el puerto siguen seleccionados (Parte D.3).
4. Pulsa subir.
5. Abre el Monitor Serie a **115200**.
6. Debes ver algo como:
   ```
   Dispositivo encontrado en 0x57  <- MAX30102
   Dispositivo encontrado en 0x68  <- MPU6050
   Total encontrados: 2
   ```

Interpretación:
- **Salen los dos (0x57 y 0x68):** perfecto, el cableado de datos y alimentación de ambos sensores está bien. Puedes seguir.
- **Sale solo uno:** revisa el cableado del que falta (VCC, GND, SDA, SCL de ese sensor).
- **No sale ninguno:** casi siempre es alimentación (raíles) o que SDA/SCL están intercambiados. Revisa la Parte E y que SDA vaya al 21 y SCL al 22.

No sigas hasta que **aparezcan los dos**. Cuando lo consigas, anótalo: es tu primera gran victoria de hardware.

---

## PARTE I — Leer el acelerómetro de verdad (Paso 3)

1. USB conectado (los sensores ya están cableados).
2. Abre `paso3_mpu6050.ino`. Sube.
3. Monitor Serie a **115200**.
4. Verás filas con números: `t_ms,ax,ay,az,gx,gy,gz`.
5. Comprobaciones:
   - Con la placa quieta sobre la mesa, una de las columnas de aceleración (ax, ay o az) debe marcar cerca de **9.8** (es la gravedad). Las otras, cerca de 0.
   - **Mueve y gira** la placa con la mano: los números deben cambiar al instante.
6. Si los números cambian al moverla, el acelerómetro funciona. Esta es la señal que luego grabaremos para entrenar la IA.

---

## PARTE J — Leer el pulsómetro (Paso 4)

Recuerda la limitación: este sensor solo da lecturas creíbles con buen contacto y en reposo. Para probarlo, usa tu propio dedo.

1. Abre `paso4_max30102.ino`. Sube.
2. Monitor Serie a **115200**.
3. Al principio verás `Sin contacto`.
4. Apoya **suavemente la yema del dedo** sobre el sensor (sin aplastar), cubriendo los dos puntos del chip. Mantén la mano quieta.
5. El valor **IR** subirá mucho (decenas de miles). Tras unos segundos, el **BPM_prom** debería estabilizarse en un número plausible (en una persona en reposo, ~60–100).
6. Si ves eso, el sensor funciona. No te preocupes si tarda en estabilizar: es normal en sensores ópticos.

---

## PARTE K — Conectar y leer el GPS (Paso 5)

El GPS es aparte: no usa I²C, usa un puerto serie. Y necesita ver el cielo.

### K.1. Colocar el GPS
1. USB desconectado.
2. Pincha el módulo GPS en una zona libre de la protoboard (o conéctalo con cables macho-hembra si te resulta más cómodo por su forma).
3. **Conecta la antena cuadrada** al conectorcito del módulo (encaja a presión). Sin antena no engancha bien.
4. Localiza las etiquetas del GPS: **VCC, GND, TX, RX**.

### K.2. Cablear el GPS (4 cables) — ojo al cruce TX/RX
1. **VCC** → **raíl + (3,3 V)**. (rojo)
2. **GND** → **raíl − (GND)**. (negro)
3. **TX** del GPS → pin **26** de la ESP32. (naranja) *(el que envía el GPS lo recibe la placa)*
4. **RX** del GPS → pin **27** de la ESP32. (amarillo) *(lo que envía la placa lo recibe el GPS)*

El cruce (TX→26 que es RX, y RX→27 que es TX) es a propósito: en los puertos serie, el que habla de uno se conecta al que escucha del otro.

### K.3. Probar el GPS al aire libre
1. **Llévate el montaje cerca de una ventana o, mejor, sal a la calle.** Dentro de un edificio el GPS normalmente no engancha.
2. Enchufa el USB (necesitarás el portátil cerca, o una batería USB para el portátil).
3. Abre `paso5_gps_neo6m.ino`. Sube. Monitor Serie a **115200**.
4. Al principio verás `Satelites: 0  (aun sin posicion)`. **Es normal.** El primer enganche en frío puede tardar de 1 a varios minutos.
5. Cuando enganche, el LED del módulo empieza a parpadear y verás aparecer **latitud y longitud** reales, y la hora UTC.
6. Si tras un buen rato al aire libre sigue en 0 y aparece el aviso de "No llegan datos", revisa que TX vaya al 26 y RX al 27 (y prueba a intercambiarlos: es el error más común).

---

## PARTE L — Comprobación final y siguiente paso

Si has llegado hasta aquí con éxito, tienes:
- La placa programable.
- Los dos sensores I²C detectados (0x57 y 0x68).
- Aceleración que cambia al mover.
- Pulso al apoyar el dedo.
- Posición GPS al aire libre.

Eso es **toda la Fase 1 del TFG** funcionando. El siguiente paso (Fase 2) será unir los tres en un solo programa que lea todo a la vez con su marca de tiempo, y empezar a **grabar datos del acelerómetro** para construir el conjunto de entrenamiento de la IA.

---

## Apéndice 1 — La batería y el módulo de carga (NO ahora)

Esto se hace al final, en la fase de autonomía. Lo dejo escrito para que lo tengas, pero **mientras desarrollas, alimenta por USB**.

- El **módulo verde** (chip TP4056) solo **carga y protege** la batería. No es un regulador de 3,3 V.
- Conexiones del módulo: **VIN/GND** = entrada para cargar (ahí enchufas un cargador/USB de 5 V). **BAT/GND** = ahí va la **batería LiPo** (respeta polaridad: rojo +, negro −).
- Para alimentar la ESP32 con la batería: la salida **BAT** del módulo va al pin **5V/VIN** de la placa, **NUNCA al pin 3V3** (mandarías hasta 4,2 V a un raíl de 3,3 V y podrías dañar la placa). El regulador de la placa convierte esos voltios a 3,3 V de forma segura.
- Tu LiPo es de 2000 mAh: antes de la primera carga conviene ajustar la corriente del módulo (el potenciómetro azul) para no pasar de ~1 A. Eso lo veremos con calma cuando lleguemos.

## Apéndice 2 — Resumen rápido de conexiones (chuleta)

| Desde (sensor) | Pin del sensor | Hasta (ESP32 / raíl) |
|---|---|---|
| MPU6050 | VCC | raíl + (3,3 V) |
| MPU6050 | GND | raíl − (GND) |
| MPU6050 | SDA | pin 21 |
| MPU6050 | SCL | pin 22 |
| MAX30102 | VIN | raíl + (3,3 V) |
| MAX30102 | GND | raíl − (GND) |
| MAX30102 | SDA | pin 21 (compartido) |
| MAX30102 | SCL | pin 22 (compartido) |
| GPS NEO-6M | VCC | raíl + (3,3 V) |
| GPS NEO-6M | GND | raíl − (GND) |
| GPS NEO-6M | TX | pin 26 |
| GPS NEO-6M | RX | pin 27 |
| ESP32 | 3V3 | raíl + |
| ESP32 | GND | raíl − |

## Apéndice 3 — Si algo no va (problemas típicos)

- **No aparece el puerto COM:** cable USB que solo carga (cambia de cable), falta el driver CP210x, o el puerto no está seleccionado en Herramientas → Puerto.
- **Se queda en "Connecting….":** usa el truco del botón BOOT (D.4).
- **El escáner I²C no encuentra nada:** alimentación de los sensores (raíles), o SDA/SCL cambiados.
- **El escáner encuentra solo uno:** revisa los 4 cables del que falta.
- **El acelerómetro no cambia:** ¿salió 0x68 en el escáner? Si no, es cableado.
- **El pulso no sale:** dedo demasiado fuerte o demasiado flojo; mantén quieto y suave.
- **El GPS siempre en 0:** estás dentro de un edificio, o TX/RX están sin cruzar; pruébalos intercambiados.
- **Algo se calienta o huele raro:** desconecta el USB inmediatamente y revisa que no haya un cruce 3,3 V ↔ GND.
