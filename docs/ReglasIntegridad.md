# Reglas de integridad (migraciones 010 y 011)

La migración [010_reglas_de_integridad.sql](../migraciones/010_reglas_de_integridad.sql) hace que
PostgreSQL cumpla las reglas de negocio que dependen de otras filas o de otras tablas. Así se cumplen
tanto desde la aplicación como con SQL directo. La
[011_bitacora_y_procedimientos.sql](../migraciones/011_bitacora_y_procedimientos.sql) agrega la bitácora
de estados y los procedimientos del negocio; están explicados en
[ProcedimientosYDisparadores.md](ProcedimientosYDisparadores.md).

Para elegir el mecanismo se siguieron las recomendaciones de clase:

- Si la regla se puede declarar con una llave foránea, un `unique` o un `check`, se declara.
- Si depende de otras filas, se usa un disparador `before` que rechaza con `raise exception`.
- Si solo es cierta al terminar la transacción, se usa un disparador de restricción aplazado
  (`deferrable initially deferred`).
- Un dato derivado se recalcula con un disparador `after`.

No se agregaron columnas redundantes. Una versión anterior copiaba `id_restaurante` en
`detalle_pedido` para usar llaves foráneas, pero eso creaba una dependencia transitiva y sacaba la
tabla de 3FN. Ver [AuditoriaNormalizacion.md](AuditoriaNormalizacion.md).

## Regla, mecanismo y pruebas

| Regla | Mecanismo | Cuándo se revisa | Pruebas |
|---|---|---|---|
| RN27: el pedido va a una dirección de su mismo cliente | Llave foránea compuesta `pedido_direccion_del_cliente (id_direccion, id_cliente) → direccion`. Reemplaza a la llave simple. | Inmediata | T01-T06, J04 |
| Una sola dirección principal por cliente | `es_principal` vale `true` o `null` (`principal_solo_verdadero`), y `direccion_principal_unica (id_cliente, es_principal)` admite muchos `null` y un solo `true` | Inmediata | T43-T46, C5, J01, J08 |
| RN09: un pedido solo tiene productos de su restaurante | `detalle_del_restaurante` (antes de insertar o cambiar una línea). `producto_vendido_no_cambia_restaurante` y `pedido_conserva_su_restaurante` cubren el otro lado: mover un producto vendido o cambiar el restaurante de un pedido. | Inmediata | T07-T11, C1, C2, J05 |
| RN12: solo se califica un pedido entregado, por su cliente, a su restaurante y al domiciliario que entregó | `calificacion_de_pedido_entregado` (antes de insertar o cambiar). `pedido_calificado_no_cambia` impide cambiar el estado, el cliente, el restaurante o el domiciliario de un pedido ya calificado. Los duplicados por tipo los impiden los índices de 007. | Inmediata | T12-T23, J07 |
| RN25: toda persona es cliente, domiciliario o ambos | Disparadores de restricción `persona_con_rol`, `cliente_deja_persona_con_rol` y `domiciliario_deja_persona_con_rol`, que llaman a `comprobar_persona_con_rol` | Al hacer commit, porque la persona se inserta antes que su rol | T35-T39, J01, J02 |
| RN26: el domiciliario tiene teléfono | `domiciliario_con_telefono` y `persona_domiciliario_con_telefono`. Un teléfono en blanco cuenta como vacío (`btrim`). | Inmediata | T40-T42, J02 |
| Todo pedido tiene al menos un producto | Disparadores de restricción `pedido_con_total_correcto` y `detalle_cuadra_total`, que llaman a `comprobar_total_del_pedido` | Al hacer commit, porque el pedido se inserta antes que su detalle | T28, T33 |
| El total del pedido es la suma de cantidad por precio unitario | Los mismos disparadores. Rechazan el dato inconsistente; no lo corrigen. | Al hacer commit | T29-T32, J03 |
| El promedio del restaurante coincide con sus calificaciones | `calificacion_actualiza_promedio` (después de insertar, cambiar o borrar). Recalcula el promedio con las calificaciones al restaurante; sin calificaciones queda en `null`. | Inmediata | T24-T27, T55, C3, C4 |

Todas las pruebas pasan: ver [Pruebas](#pruebas).

Los mensajes empiezan con el número de la regla, dicen qué fila falló y, cuando ayuda, traen un
`hint` con qué hacer. Por ejemplo:

```
ERROR:  RN09: el producto 12 es del restaurante 3 y el pedido 702 es del restaurante 1
HINT:  Un pedido solo puede tener productos de su mismo restaurante.
```

## Dos sesiones a la vez

Un disparador lee los datos confirmados en el momento en que corre. Si otra sesión está cambiando esos
mismos datos y aún no confirma, el disparador no ve el cambio. Con `read committed`, el nivel por
defecto, las dos sesiones confirman y la regla queda rota. Las pruebas C1 a C4 lo muestran:

| Prueba | Nivel | Qué pasa |
|---|---|---|
| C1 | read committed | A mueve el producto 6 al restaurante 2 sin confirmar. B lo vende en un pedido del restaurante 1; su disparador ve el producto todavía en el restaurante 1. Los dos confirman y queda una línea que incumple RN09. |
| C2 | serializable | El mismo caso. B confirma y A recibe el error 40001 al confirmar. Al repetir la transacción de A, el disparador ya ve la venta y la rechaza por RN09. |
| C3 | read committed | A y B califican a la vez dos pedidos del restaurante 5. El cálculo de B no ve la calificación de A, y B escribe su promedio después: queda 3.33 en lugar de 3.75 (actualización perdida). |
| C4 | serializable | El mismo caso. El `update` del promedio de B falla con 40001; al repetirla, el promedio queda en 3.75. |
| C5 | read committed | Dos direcciones principales simultáneas del mismo cliente. El `unique` hace esperar a B hasta que A confirma y luego la rechaza. Las restricciones declarativas no tienen este problema. |

Conclusión: las transacciones que tocan reglas con disparador deben correr en `serializable` y, si
reciben 40001, repetirse completas. Hoy los DAO usan el nivel por defecto y no repiten: queda
pendiente (ver [Pendientes](#pendientes)). Mientras tanto, el
[diagnóstico](../consultas/diagnostico_integridad.sql) encuentra las filas que hayan quedado mal.

## Datos que ya existen

Los disparadores solo revisan las filas que se insertan o cambian después de crearlos.
[diagnostico_integridad.sql](../consultas/diagnostico_integridad.sql) revisa los datos que ya existen:
cada consulta devuelve las filas que incumplen una regla. No corrige nada.

Con los seeds no devuelve filas. Con [datos_incoherentes.sql](../pruebas/datos_incoherentes.sql) devuelve
una fila por regla:

```
RN27|5|1|3|2
RN09|1|1|1|7|2
RN12|6|6|entregado|2|5|1|1||16
RN25|930|Sin|Rol
RN26|13|Carlos|Pacheco
PRINCIPAL|1|1|2
TOTAL|9|1000.00
PROMEDIO|3|1.00
```

Las restricciones declarativas de 010 sí revisan las filas existentes. 010 va en una sola transacción:
si una restricción falla, la migración se detiene y no aplica nada.

| Si el diagnóstico devuelve | Cómo corregir a mano |
|---|---|
| RN27 | Apuntar el pedido a una dirección de su cliente, o corregir el dueño de la dirección. |
| RN09 | Cambiar la línea a un producto del restaurante del pedido, o borrarla y ajustar el total. |
| RN12 | Corregir el cliente, el restaurante o el domiciliario de la calificación, o borrarla si el pedido no se entregó. |
| RN25 | Darle un rol a la persona o borrarla. |
| RN26 | Registrar el teléfono del domiciliario. |
| PRINCIPAL | Dejar una sola dirección principal por cliente. |
| SIN_PRODUCTOS / TOTAL | Revisar el pedido contra lo cobrado y corregir el detalle o el total. |
| PROMEDIO | `update restaurante set calificacion_promedio = ...` con el valor real. Desde 010 el disparador lo mantiene. |

## Cambios en Java

- [Db.java](../src/main/java/com/blinkdelivery/dao/Db.java): un rechazo de la base se convierte en
  [ReglaIncumplidaException](../src/main/java/com/blinkdelivery/dao/ReglaIncumplidaException.java) con
  el mensaje de la regla. Cuenta como rechazo una restricción (SQLSTATE 23xxx) o un `raise exception`
  de un disparador (P0001).
- [ApiServer.java](../src/main/java/com/blinkdelivery/api/ApiServer.java): esa excepción responde 409
  con el mensaje, en lugar de un 500 genérico.
- [AddresFileDao.java](../src/main/java/com/blinkdelivery/dao/AddresFileDao.java) y
  [OrderFileDao.java](../src/main/java/com/blinkdelivery/dao/OrderFileDao.java): una dirección no
  principal se guarda con `null`, y las consultas ordenan con `nulls last` para que la principal siga
  primero.
- [OrderStatusHistoryFileDao.java](../src/main/java/com/blinkdelivery/dao/OrderStatusHistoryFileDao.java):
  lee la bitácora de 011. Para los pedidos anteriores a la bitácora devuelve el estado actual, como antes.

Los demás DAO ya cumplían las reglas: crean la persona con su rol, y el pedido con su detalle, en una
sola transacción.

## Orden de aplicación

Sobre una base vacía, en este orden (es el que usa `pruebas/ejecutar_pruebas.sh`):

1. Migraciones 001 a 006.
2. Seeds: `Datos_Personas_Roles`, `Datos_restaurantes_y_categorias`, `Datos_direcciones`,
   `Datos_productos`, `Datos_pedidos`, `Datos_calificaciones`.
3. Migraciones 007, 008 y 009.
4. [diagnostico_integridad.sql](../consultas/diagnostico_integridad.sql): no debe devolver filas.
5. Migraciones 010 y 011.

Los seeds van antes de 010 porque no cumplen lo que exige 010. `Datos_direcciones.sql` escribe `false`
en `es_principal`. `Datos_pedidos.sql` inserta todos los pedidos en una sentencia y el detalle en
otra, así que el disparador aplazado encontraría pedidos sin productos.

En Supabase (PostgreSQL 17) no hubo acceso al esquema desplegado. Antes de aplicar hay que comprobar:

1. Que 007, 008 y 009 estén aplicadas.
2. Que la llave de pedido a dirección se llame `pedido_id_direccion_fkey`; si no, ajustar el
   `drop constraint` de 010.
3. Si `direccion.id_direccion` y `detalle_pedido.id_detalle_pedido` generan su id, porque Java
   inserta sin id. Ninguna migración lo define; en local lo agrega
   [entorno_local.sql](../pruebas/entorno_local.sql).
4. Qué pasa con el check `vehiculo_valido`: rechaza el `"moto - placa"` que guarda `DriverFileDao`.
   En local se quitó en `entorno_local.sql`.
5. Correr el diagnóstico y corregir lo que devuelva.

Después de aplicar 010 y 011 se despliega el backend con los cambios de Java. El código anterior
escribe `false` en `es_principal`, que 010 rechaza.

## Pruebas

Ejecutadas en PostgreSQL 18 local con `bash pruebas/ejecutar_pruebas.sh`, que reconstruye la base desde
cero. Resultado: 92 OK y 0 FALLO.

| Grupo | Archivo | Resultado |
|---|---|---|
| SQL directo, aceptados y rechazados | [pruebas_reglas.sql](../pruebas/pruebas_reglas.sql), T01-T59 | 59 OK |
| Dos sesiones en paralelo | [concurrencia/](../pruebas/concurrencia), C1-C5 | 19 OK |
| Guion de transacciones | [transacciones.sql](../consultas/transacciones.sql) y [transacciones_resultado.sql](../pruebas/transacciones_resultado.sql), T60-T62 | 4 OK |
| DAO de Java contra la base | [PruebaDaoReglas.java](../pruebas/java/PruebaDaoReglas.java), J01-J09 | 9 OK |
| Datos incoherentes | [datos_incoherentes.sql](../pruebas/datos_incoherentes.sql) | 1 OK: el diagnóstico encuentra las 8 filas y 010 se detiene sin aplicar nada |

Las reglas que se revisan al hacer commit se prueban con transacciones completas:

- T29 y T32 confirman con `commit`.
- T28, T31, T33, T35 y T37 son sentencias sueltas, que se confirman solas.

Las pruebas de dos sesiones usan `pg_sleep`. En pgAdmin se corre el archivo `_a` en una pestaña y,
antes de que termine (espera 10 segundos), el `_b` en otra; luego el `_despues`. Cada prueba se
marca con un comentario `-- Tnn acepta|rechaza ...`, sin comandos de psql, así todo corre en
pgAdmin.

## Pendientes

- Aplicar en Supabase después de las comprobaciones de arriba.
- Que los DAO que escriben en varias tablas usen `serializable` y repitan la transacción cuando reciben
  40001.
- Probar de punta a punta la respuesta 409 de la API y las ventanas Swing. El código solo se compiló
  con `javac`; no se ejecutó `mvn package`.
