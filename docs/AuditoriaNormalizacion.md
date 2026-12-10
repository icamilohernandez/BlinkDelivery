# Auditoría de normalización

## Método

Para cada tabla de las migraciones se siguieron los mismos pasos:

1. Escribir sus columnas tal como quedaron implementadas.
2. Encontrar sus claves candidatas: la clave primaria y cada columna o grupo declarado `unique`.
3. Listar las dependencias funcionales (DF) que impone el negocio, y también las que parecen
   cumplirse pero no, con un contraejemplo.
4. Verificar 1FN, 2FN, 3FN y BCNF: una tabla está en BCNF si, para toda DF no trivial X → A,
   X es superclave.
5. Concluir la forma normal alcanzada.

BCNF implica 3FN: si en toda DF no trivial el determinante es superclave, ningún atributo no primo
depende de otro atributo no primo (no hay dependencias transitivas) ni de una parte de la clave (no
hay dependencias parciales). Por eso, en cada tabla, mostrar que todo determinante es superclave
explica a la vez por qué está en 3FN y por qué está en BCNF.

Las DF se obtienen de las reglas del negocio, no de los datos. Los datos semilla se usan para
lo contrario: un solo contraejemplo demuestra que una DF no existe.

Notación: `X → Y` significa que X determina a Y; `X ↛ Y`, que no lo determina.

## 1FN en todo el esquema

Todas las columnas son atómicas y no hay grupos repetidos: los productos de un pedido están en
`detalle_pedido` y las categorías de un restaurante en `restaurante_categoria`, no en columnas
`producto1`, `producto2`. El teléfono, que en el EER de la Entrega 1 era multivaluado, pasó a
ser un atributo simple en las correcciones.


## Análisis por tabla

### persona

- Claves candidatas: `id_persona`.
- DF: `id_persona → nombre, apellido, telefono`.
- DF que no se cumplen:
  - `nombre, apellido ↛ telefono`: puede haber homónimos.
  - `telefono ↛ id_persona`: el teléfono no es único; dos personas podrían compartirlo.
- Verificación: el único determinante es la clave. **BCNF.**
- Antecedente: esta tabla nació de la corrección de la Entrega 1. Antes, nombre, apellido y
  teléfono estaban repetidos en cliente y domiciliario; la generalización eliminó esa redundancia.

### cliente

- Claves candidatas: `id_cliente` y `correo` (`correo_cliente_unico`).
- DF: `id_cliente → correo, contrasena_hash, fecha_registro`;
  `correo → id_cliente, contrasena_hash, fecha_registro`.
- Verificación: los dos determinantes son claves candidatas. **BCNF.** Tener dos claves
  candidatas no rompe ninguna forma normal.

### domiciliario

- Claves candidatas: `id_domiciliario`.
- DF: `id_domiciliario → vehiculo, estado, fecha_registro`.
- DF que no se cumplen: `vehiculo ↛ estado`. En los datos, los dos domiciliarios en bicicleta
  tienen estados distintos (`en entrega` e `inactivo`).
- Verificación: **BCNF.**

### direccion

- Claves candidatas: `id_direccion`.
- DF: `id_direccion → id_cliente, alias, direccion_texto, ciudad, barrio, referencia, es_principal`.
- Desde 010, `es_principal` vale `true` o `null`, y `unique (id_cliente, es_principal)` deja un
  solo `true` por cliente. Ese unique no es clave candidata: admite muchos `null` por cliente.
- DF que no se cumplen:
  - `direccion_texto ↛ ciudad`: cada municipio tiene su propia nomenclatura; "Calle 30 # 19-40"
    puede existir en Barranquilla y en Soledad.
  - `direccion_texto, ciudad ↛ id_cliente`: dos clientes pueden vivir en la misma dirección.
  - `id_cliente, alias ↛ id_direccion`: el alias es opcional y no es único.
- 1FN: `direccion_texto` se trata como valor atómico, porque el sistema nunca consulta por calle
  o número por separado.
- Verificación: **BCNF.**


### restaurante

- Claves candidatas: `id_restaurante`.
- DF: `id_restaurante →` todas las demás columnas.
- DF que no se cumplen:
  - `nombre ↛ id_restaurante`: una cadena puede tener dos sedes con el mismo nombre.
  - `direccion_texto ↛ ciudad`: igual que en `direccion`.
- Verificación: dentro de la tabla, el único determinante es la clave. **BCNF.**
- Observación: `calificacion_promedio` es un dato derivado de `calificacion` (ver Datos derivados).

### categoria

- Claves candidatas: `id_categoria` y `nombre` (`nombre_categoria_unico`).
- DF: `id_categoria → nombre`; `nombre → id_categoria`.
- Verificación: **BCNF.**

### restaurante_categoria

- Claves candidatas: `(id_restaurante, id_categoria)`.
- DF: solo triviales.
- DF que no se cumplen:
  - `id_restaurante ↛ id_categoria`: La Brasa del Prado está en Asados y en Comida típica.
  - `id_categoria ↛ id_restaurante`: Comida rápida tiene a Burger Norte y a Pizzería Bella Napoli.
- 2FN: tiene clave compuesta, pero no tiene atributos no primos.
- Verificación: **BCNF.** Además existe por la 1FN: guardar las categorías como lista dentro de
  `restaurante` violaría la atomicidad.

### producto

- Claves candidatas: `id_producto`.
- DF: `id_producto → id_restaurante, nombre, descripcion, precio, disponible, id_categoria`.
- DF que no se cumplen: `nombre ↛ precio`: una "Gaseosa" puede costar distinto en cada restaurante.
- Observación: si se declarara que un restaurante no repite nombres de producto,
  `(id_restaurante, nombre)` sería otra clave candidata, y la tabla seguiría en BCNF.
- Verificación: **BCNF.**


### detalle_pedido

- Claves candidatas: `id_detalle_pedido`.
- DF: `id_detalle_pedido → id_pedido, id_producto, cantidad, precio_unitario`.
- DF que no se cumplen: `id_producto ↛ precio_unitario`.
  Si `precio_unitario` fuera el precio actual del producto, se cumpliría
  `id_producto → precio_unitario` y habría una dependencia transitiva
  (`id_detalle_pedido → id_producto → precio_unitario`): la tabla no estaría en 3FN.
  Pero es el precio en el momento de la compra, un **hecho histórico**: depende de la línea del
  pedido, no del producto. En los datos, el producto 12 aparece a 20 000 en el pedido 2 y a
  22 000 en los pedidos 11 y 18.
- Verificación: **BCNF.** No es una excepción: es un hecho histórico deliberado.

### pedido

- Claves candidatas: `id_pedido`.
- Columnas: `id_pedido, id_restaurante, id_domiciliario, id_direccion, estado, fecha_pedido,
  total, notas`.
- DF: `id_pedido →` todas las demás columnas.
- DF que no se cumplen:
  - `id_direccion ↛ id_restaurante`: desde una misma dirección se pide a varios restaurantes.
  - `id_domiciliario ↛ id_direccion`: un domiciliario entrega en muchas direcciones.
- Verificación: el único determinante es la clave. **3FN y BCNF.**
- Observación: `total` es un dato derivado del detalle (ver Datos derivados).

### calificacion

- Claves candidatas: `id_calificacion` y `(id_pedido, tipo)` (`calificacion_por_tipo_unica`): un
  pedido tiene como máximo una calificación al restaurante y una al domiciliario.
- Columnas: `id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha`.
- DF: `id_calificacion →` todas las demás; `id_pedido, tipo → id_calificacion, puntuacion,
  comentario, fecha`.
- DF que no se cumplen: `id_pedido ↛ puntuacion`. Las dos calificaciones de un pedido pueden tener
  puntuaciones distintas.
- Verificación: los dos determinantes son claves candidatas. **3FN y BCNF.**


### historial_estado_pedido (011)

- Claves candidatas: `(id_pedido, numero)`.
- DF: `id_pedido, numero → estado_anterior, estado_nuevo, fecha`.
- DF que no se cumplen: `id_pedido ↛ estado_nuevo`, porque un pedido pasa por varios estados.
- Verificación: **BCNF.**
- Observación: `estado_anterior` repite el `estado_nuevo` de la fila anterior del mismo pedido.
  No es una DF dentro de la fila, sino una copia entre filas. Se guarda para leer cada cambio sin
  buscar la fila anterior. Solo la escribe el disparador `pedido_registra_estado`.

## Cómo pedido y calificacion llegaron a BCNF

Hasta la Entrega 2 ninguna de las dos estaba en 3FN:

- `pedido` guardaba `id_cliente`. Como el pedido se entrega en una dirección del mismo cliente que
  lo hace (RN27) y cada dirección es de un solo cliente (RN02), se cumplía `id_direccion →
  id_cliente`: una dependencia transitiva `id_pedido → id_direccion → id_cliente`. La tabla
  estaba en 2FN, pero no en 3FN.
- `calificacion` guardaba `id_cliente`, `id_restaurante` e `id_domiciliario`. Para admitir una
  calificación al restaurante y otra al domiciliario del mismo pedido, `id_pedido` dejó de ser
  único y pasó a ser solo parte de la clave. Pero el cliente, el restaurante y el domiciliario son
  los del pedido: `id_pedido → id_cliente, id_restaurante, id_domiciliario` dependía de una parte
  de la clave. Era una dependencia parcial, así que la tabla no estaba ni en 2FN.

Se descompusieron quitando las columnas que dependían de otra que no es clave o de una parte de
ella. La descomposición es
sin pérdida: lo quitado se recupera reuniendo con la tabla de la que depende.

| Tabla | Se quitó | Migración | Se obtiene con |
|---|---|---|---|
| calificacion | `id_cliente`, `id_restaurante`; `id_domiciliario` pasó a `tipo` | 007 | `calificacion join pedido` (y `direccion` para el cliente) |
| pedido | `id_cliente` | 010 | `pedido join direccion on direccion.id_direccion = pedido.id_direccion` |

Antes de quitar `pedido.id_cliente`, 010 comprueba con una llave foránea compuesta que todos los
pedidos cumplen RN27; si alguno no cumple, la migración se detiene sin cambiar nada. Además:

- RN27 queda garantizada por la estructura: el cliente del pedido es, por definición, el dueño de
  su dirección. Dos disparadores impiden que ese cliente cambie sin querer: una dirección con
  pedidos no pasa a otro cliente (`direccion_conserva_su_cliente`) y un pedido solo cambia a otra
  dirección del mismo cliente (`pedido_conserva_su_cliente`).
- En `calificacion` ya no puede quedar un cliente o un restaurante distinto al del pedido, así que
  RN12 solo revisa que el pedido esté entregado y que tenga domiciliario si se califica al
  domiciliario.
- El costo es una reunión más en las consultas por cliente: los pedidos de un cliente se buscan
  por sus direcciones.


## Datos derivados

### pedido.total

- Se deriva de: la suma de `cantidad × precio_unitario` del detalle.
  Pedido 1: 2 × 32 000 + 2 × 5 000 = 74 000.
- Por qué se guarda: es el valor cobrado al cliente; aparece en casi todas las consultas de
  ventas, y tenerlo guardado evita reunir con el detalle y el riesgo de totales inflados.
- Riesgo: que no coincida con la suma del detalle.
- Control: desde 010, los disparadores aplazados `pedido_con_total_correcto` y
  `detalle_cuadra_total` rechazan al hacer commit un pedido cuyo total no sea la suma de su detalle
  o que no tenga productos.

### restaurante.calificacion_promedio

- Se deriva de: el promedio de `puntuacion` de las calificaciones al restaurante de sus pedidos.
  Sazón Costeño: (5 + 4 + 5 + 5) / 4 = 4.75.
- Por qué se guarda: se muestra en cada búsqueda de restaurantes y se usa para ordenarlos.
- Riesgo: que no coincida con las calificaciones.
- Control: desde 010, el disparador `calificacion_actualiza_promedio` lo recalcula con cada
  calificación al restaurante que se inserta, cambia o borra.

## Resumen

Todas las tablas están en 3FN y en BCNF.

| Tabla | Claves candidatas | DF no triviales | 3FN | BCNF | Observación |
|---|---|---|---|---|---|
| persona | id_persona | id_persona → resto | Sí | Sí | Resultado de la corrección de la Entrega 1 |
| cliente | id_cliente, correo | id_cliente → resto; correo → resto | Sí | Sí | Dos claves candidatas |
| domiciliario | id_domiciliario | id_domiciliario → resto | Sí | Sí | |
| direccion | id_direccion | id_direccion → resto | Sí | Sí | direccion_texto atómico |
| restaurante | id_restaurante | id_restaurante → resto | Sí | Sí | calificacion_promedio derivado |
| categoria | id_categoria, nombre | id_categoria ↔ nombre | Sí | Sí | |
| restaurante_categoria | (id_restaurante, id_categoria) | solo triviales | Sí | Sí | Existe por la 1FN |
| producto | id_producto | id_producto → resto | Sí | Sí | |
| detalle_pedido | id_detalle_pedido | id_detalle_pedido → resto | Sí | Sí | precio_unitario es hecho histórico |
| pedido | id_pedido | id_pedido → resto | Sí | Sí | Sin id_cliente desde 010; total derivado |
| calificacion | id_calificacion, (id_pedido, tipo) | cada clave → resto | Sí | Sí | Sin cliente ni restaurante desde 007 |
| historial_estado_pedido | (id_pedido, numero) | (id_pedido, numero) → resto | Sí | Sí | Bitácora de 011 |
