# Mapa de conexiones exacto — agujero por agujero

Este documento te dice **dónde va cada pieza** y **de qué agujero a qué agujero va cada cable**, usando columna (número) y fila (letra). Sigue el orden tal cual.

Léelo junto al dibujo `esquema_conexiones`: aquí está lo mismo, pero con coordenadas.

---

## 0. Cómo nombramos los agujeros

- Las **columnas** son los números: 1, 2, 3 … hasta 30 (de izquierda a derecha).
- Las **filas** son las letras: arriba **a, b, c, d, e**; luego la **ranura central**; debajo **f, g, h, i, j**.
- Un agujero se nombra **letra + número**: por ejemplo **B23** = fila b, columna 23.
- Recuerda la regla: en una columna, **a-b-c-d-e están unidos entre sí**, y **f-g-h-i-j están unidos entre sí**, pero los de arriba NO se unen con los de abajo (los separa la ranura).
- Los **raíles** son las dos líneas largas de arriba (una **+** y una **−**) y las dos de abajo. Los llamaré: **+ARRIBA, −ARRIBA, +ABAJO, −ABAJO**.

> Tu protoboard tiene unas 30 columnas y filas a–j. Si la tuya tuviera un número distinto de columnas, el esquema sigue valiendo: solo desplaza los números manteniendo las distancias.

---

## 1. Colocación de cada pieza (esto va primero, sin cables)

### 1.1. ESP32-PICO-KIT
- Colócala **a caballo sobre la ranura central**, pegada al **extremo izquierdo**: ocupando aproximadamente las **columnas 1 a 19**.
- Orienta la placa con el **conector USB hacia la izquierda** (apuntando hacia fuera de la protoboard).
- Al encajarla, una fila de sus pines queda en la **fila e** (columnas 1–19) y la otra fila de pines en la **fila f** (columnas 1–19).
- Esto deja **toda la zona de columnas 20–30 libre** para los sensores. Es ahí donde irá todo lo demás.

### 1.2. MPU6050 (acelerómetro) — va ARRIBA
- Pínchalo en la **fila a**, ocupando las **columnas 20 a 27** (tiene 8 pines).
- Según el orden serigrafiado típico del GY-521, los pines quedan así:

| Columna (fila a) | Pin del MPU6050 |
|---|---|
| 20 | VCC |
| 21 | GND |
| 22 | SCL |
| 23 | SDA |
| 24 | XDA (no se usa) |
| 25 | XCL (no se usa) |
| 26 | AD0 (no se usa) |
| 27 | INT (opcional) |

> Verifica en tu placa que el orden serigrafiado coincide (VCC, GND, SCL, SDA…). Si tu módulo tiene los pines en otro orden, ajusta las columnas manteniendo cada pin en su columna.

### 1.3. MAX30102 (pulsómetro) — va ABAJO
- Pínchalo en la **fila j**, ocupando las **columnas 20 a 24** (5 pines).

| Columna (fila j) | Pin del MAX30102 |
|---|---|
| 20 | VIN |
| 21 | GND |
| 22 | SCL |
| 23 | SDA |
| 24 | INT (no se usa) |

### 1.4. GPS NEO-6M — va ABAJO, a la derecha
- Pínchalo en la **fila j**, ocupando las **columnas 26 a 29** (4 pines). Deja la columna 25 como hueco de separación.

| Columna (fila j) | Pin del GPS |
|---|---|
| 26 | VCC |
| 27 | RX |
| 28 | TX |
| 29 | GND |

> ¡Importante! Comprueba el orden serigrafiado de TU GPS. Algunos vienen al revés (GND, TX, RX, VCC). Si el tuyo está al revés, invierte las columnas: lo que importa es conectar cada **nombre** a donde toca, no la columna.
- No olvides **enchufar la antena cuadrada** al conectorcito del módulo.

Con las cuatro piezas colocadas, pasamos a los cables. **Desconecta el USB mientras cableas.**

---

## 2. Tabla maestra de cables (de agujero a agujero)

Los colores son una sugerencia para que te aclares; lo que manda es el origen y el destino. "Columna del pin XX del ESP32" se explica en la sección 3 (es lo único que depende de tu placa).

### Cables de alimentación (raíles)

| # | Color | DESDE | HASTA | Para qué |
|---|---|---|---|---|
| C1 | rojo | columna del pin **3V3** del ESP32 (hueco libre, ver §3) | **+ARRIBA** (a la altura de la col. 5) | llevar 3,3 V al raíl |
| C2 | negro | columna de un pin **GND** del ESP32 (hueco libre, ver §3) | **−ARRIBA** (col. 6) | llevar GND al raíl |
| C3 | rojo | **+ARRIBA** (col. 30) | **+ABAJO** (col. 30) | puentear los dos raíles + |
| C4 | negro | **−ARRIBA** (col. 29) | **−ABAJO** (col. 29) | puentear los dos raíles − |

> Si tus raíles tienen una interrupción en la mitad (mira si la línea roja/azul se corta hacia la columna 15), añade un cablecito que una las dos mitades de cada raíl, o asegúrate de pinchar siempre en la mitad derecha (columnas 16–30).

### Cables del MPU6050 (arriba)

| # | Color | DESDE | HASTA | Para qué |
|---|---|---|---|---|
| C5 | rojo | **B20** (VCC del MPU) | **+ARRIBA** (col. 20) | alimentar MPU |
| C6 | negro | **B21** (GND del MPU) | **−ARRIBA** (col. 21) | tierra MPU |
| C7 | azul | **B23** (SDA del MPU) | columna del pin **21** del ESP32 (§3) | datos I²C |
| C8 | verde | **B22** (SCL del MPU) | columna del pin **22** del ESP32 (§3) | reloj I²C |
| C9 *(opcional)* | morado | **B27** (INT del MPU) | columna del pin **25** del ESP32 (§3) | despertar por movimiento |

### Cables del MAX30102 (abajo) — comparte I²C con el MPU

| # | Color | DESDE | HASTA | Para qué |
|---|---|---|---|---|
| C10 | rojo | **I20** (VIN del MAX) | **+ABAJO** (col. 20) | alimentar MAX |
| C11 | negro | **I21** (GND del MAX) | **−ABAJO** (col. 21) | tierra MAX |
| C12 | azul | **I23** (SDA del MAX) | **C23** (misma columna del SDA del MPU, arriba) | unir SDA de los dos sensores |
| C13 | verde | **I22** (SCL del MAX) | **C22** (misma columna del SCL del MPU, arriba) | unir SCL de los dos sensores |

> C12 y C13 son cables que **cruzan de abajo a arriba** (de la fila i a la fila c, misma columna). Así el SDA del MAX se une al SDA del MPU, que ya va al pin 21; y lo mismo con el SCL. Es la forma de tener los dos sensores en el mismo bus.

### Cables del GPS (abajo) — ojo al cruce TX/RX

| # | Color | DESDE | HASTA | Para qué |
|---|---|---|---|---|
| C14 | rojo | **I26** (VCC del GPS) | **+ABAJO** (col. 26) | alimentar GPS |
| C15 | negro | **I29** (GND del GPS) | **−ABAJO** (col. 29) | tierra GPS |
| C16 | naranja | **I28** (TX del GPS) | columna del pin **26** del ESP32 (§3) | el GPS habla, la placa escucha |
| C17 | amarillo | **I27** (RX del GPS) | columna del pin **27** del ESP32 (§3) | la placa habla, el GPS escucha |

Total: **16 cables** (17 si pones el opcional C9).

---

## 3. Lo único que depende de tu placa: encontrar la columna de cada pin del ESP32

No puedo decirte "el pin 21 está en la columna 8" porque eso depende de cómo hayas encajado la placa y de su distribución. Pero es muy fácil de resolver tú, porque **los nombres están impresos en la propia placa**. Hazlo así, una vez:

1. Mira la **fila de pines de arriba** del ESP32 (la que cayó en la **fila e** de la protoboard). Lee las etiquetas impresas (21, 22, 25, 3V3, GND, etc.).
2. Mira la **fila de pines de abajo** (la que cayó en la **fila f**).
3. Para cada pin que necesitas (3V3, GND, 21, 22, 25, 26, 27), localiza su etiqueta y **anota en qué columna está** (cuenta las columnas).
4. Para conectar un cable a ese pin, **pínchalo en un hueco libre de su misma columna**, siguiendo esta regla:
   - Si el pin está en la **fila de arriba** (fila e), usa un hueco **a, b, c o d** de esa columna (están unidos al pin).
   - Si el pin está en la **fila de abajo** (fila f), usa un hueco **g, h, i o j** de esa columna.

Ejemplo concreto (inventado, para que entiendas el método): si al mirar tu placa ves que el pin **21** está en la columna **8** y es de la fila de arriba, entonces el cable **C7** irá de **B23** (SDA del MPU) a **A8** (o B8, C8, D8: cualquier hueco libre de la columna 8). Si el pin **26** estuviera en la columna **15** y fuera de la fila de abajo, el cable **C16** iría de **I28** a **G15** (o H15, I15, J15).

Los pines del ESP32 que vas a usar y su cable:

| Pin del ESP32 (etiqueta) | Cable que llega ahí |
|---|---|
| 3V3 | C1 |
| GND (cualquiera) | C2 |
| 21 | C7 |
| 22 | C8 |
| 25 | C9 (opcional) |
| 26 | C16 |
| 27 | C17 |

> Si me mandas una foto nítida de la placa ya encajada en la protoboard, donde se lean las etiquetas y se vean las columnas, te devuelvo esta tabla con el número de columna exacto de cada pin y ya no tendrás que pensar nada.

---

## 4. Repaso visual rápido antes de enchufar

Comprueba mentalmente que:
- Arriba a la izquierda: ESP32 (cols 1–19, a caballo de la ranura).
- Arriba a la derecha: MPU6050 (fila a, cols 20–27).
- Abajo a la izquierda: MAX30102 (fila j, cols 20–24).
- Abajo a la derecha: GPS (fila j, cols 26–29).
- Todos los **VCC/VIN** acaban en un raíl **+**; todos los **GND** en un raíl **−**.
- Los dos raíles **+** están unidos entre sí (C3) y los dos **−** también (C4).
- SDA del MPU y del MAX acaban los dos en el pin **21**; SCL de ambos en el pin **22**.
- TX del GPS va al pin **26**; RX del GPS va al pin **27** (cruzados).

Si todo cuadra, conecta el USB y ve a la guía de montaje (Parte H): sube el **escáner I²C** y comprueba que salen **0x57** y **0x68**.

---

## 5. Errores fáciles de cometer con este mapa

- Confundir **fila a/b** (arriba) con **fila i/j** (abajo): el MPU va arriba, el MAX y el GPS abajo.
- Olvidar los **puentes de raíles** (C3 y C4): sin ellos, los sensores de abajo se quedan sin corriente.
- Pinchar SDA y SCL **intercambiados**: SDA al 21, SCL al 22, en los dos sensores.
- No **cruzar** el GPS: su TX al 26, su RX al 27. Si en frío no llegan datos, prueba a intercambiarlos.
- Conectar un VCC a un raíl **−** o un GND a un raíl **+** por descuido: revisa colores.
- Tener la batería conectada: **no**. Todo por USB hasta el final.
