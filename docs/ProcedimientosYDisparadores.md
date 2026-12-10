# Procedimientos, disparadores y transacciones

Este documento explica lo que agregan las migraciones
[010_reglas_de_integridad.sql](../migraciones/010_reglas_de_integridad.sql) y
[011_bitacora_y_procedimientos.sql](../migraciones/011_bitacora_y_procedimientos.sql), y el guion
[transacciones.sql](../consultas/transacciones.sql). La relación de cada regla con su prueba está en
[ReglasIntegridad.md](ReglasIntegridad.md).

## Procedimientos

Los tres procedimientos están en 011 y se llaman con `call`. Cumplen las mismas pautas:

- Primero comprueban con `select ... into` y `found` que exista lo que reciben.
- Si algo no se cumple, fallan con `raise exception` y un mensaje que dice qué falló.
- Sus parámetros empiezan con `p_`, para que ninguno se llame como una columna.

### asignar_domiciliario(p_id_pedido, p_id_domiciliario)

Asigna un domiciliario disponible a un pedido en preparación. El pedido pasa a `asignado` y el
domiciliario a `en entrega`.

```sql
call asignar_domiciliario(22, 13);
```

Falla si:

- el pedido o el domiciliario no existen;
- el pedido no está en preparación;
- el pedido ya tiene domiciliario;
- el domiciliario no está disponible.

```sql
call asignar_domiciliario(999, 13);
-- ERROR:  No existe el pedido 999
call asignar_domiciliario(21, 13);
-- ERROR:  El pedido 21 está en estado "aceptado" y solo se asigna uno en preparación
```

### cancelar_pedido(p_id_pedido)

Cancela un pedido que aún no ha salido del restaurante y, si tenía domiciliario, lo deja disponible.

```sql
call cancelar_pedido(22);
```

Falla si el pedido no existe o si ya está en camino, entregado o cancelado:

```sql
call cancelar_pedido(1);
-- ERROR:  El pedido 1 está en estado "entregado" y ya no se puede cancelar
```

### calificar_restaurante(p_id_calificacion, p_id_pedido, p_puntuacion, p_comentario)

Registra la calificación del cliente al restaurante de un pedido entregado. El cliente y el
restaurante salen del pedido, así que no pueden quedar distintos. El id de la calificación se
pasa explícito, como en el resto del esquema. El promedio lo recalcula el
disparador `calificacion_actualiza_promedio`.

```sql
call calificar_restaurante(110, 12, 5, 'Llegó rápido');
```

Falla si:

- el pedido no existe;
- no está entregado;
- su restaurante ya fue calificado;
- la puntuación no está entre 1 y 5.

```sql
call calificar_restaurante(111, 12, 4, null);
-- ERROR:  El restaurante del pedido 12 ya fue calificado
```

## Disparadores

Todos son por fila (`for each row`): cada regla mira los valores de la fila que cambia, en `new` y
`old`, y un disparador por sentencia no tiene esas variables.

| Disparador | Tabla y evento | Momento | Aplazado | Qué hace |
|---|---|---|---|---|
| `detalle_del_restaurante` | detalle_pedido: insert, update | before | No | Rechaza un producto de otro restaurante (RN09) |
| `producto_vendido_no_cambia_restaurante` | producto: update | before | No | Rechaza mover de restaurante un producto ya vendido (RN09) |
| `pedido_conserva_su_restaurante` | pedido: update | before | No | Rechaza cambiar el restaurante de un pedido con productos (RN09) |
| `direccion_conserva_su_cliente` | direccion: update | before | No | Rechaza pasar a otro cliente una dirección con pedidos (RN27) |
| `pedido_conserva_su_cliente` | pedido: update | before | No | Rechaza mover un pedido a la dirección de otro cliente (RN27) |
| `calificacion_de_pedido_entregado` | calificacion: insert, update | before | No | Rechaza calificar un pedido no entregado, o al domiciliario de un pedido que no tuvo (RN12) |
| `pedido_calificado_no_cambia` | pedido: update | before | No | Rechaza cambiar el estado, la dirección, el restaurante o el domiciliario de un pedido calificado (RN12) |
| `domiciliario_con_telefono` | domiciliario: insert, update | before | No | Rechaza un domiciliario sin teléfono (RN26) |
| `persona_domiciliario_con_telefono` | persona: update | before | No | Rechaza dejar sin teléfono a un domiciliario (RN26) |
| `persona_con_rol` | persona: insert, update | after | Sí | Rechaza al confirmar una persona sin rol (RN25) |
| `cliente_deja_persona_con_rol` | cliente: update, delete | after | Sí | Lo mismo, cuando se quita el rol de cliente |
| `domiciliario_deja_persona_con_rol` | domiciliario: update, delete | after | Sí | Lo mismo, cuando se quita el rol de domiciliario |
| `pedido_con_total_correcto` | pedido: insert, update | after | Sí | Rechaza al confirmar un pedido sin productos o con un total distinto de la suma del detalle |
| `detalle_cuadra_total` | detalle_pedido: insert, update, delete | after | Sí | Lo mismo, cuando cambia el detalle |
| `calificacion_actualiza_promedio` | calificacion: insert, update, delete | after | No | Recalcula `restaurante.calificacion_promedio` |
| `pedido_borrado_actualiza_promedio` | pedido: delete | after | No | Recalcula el promedio cuando un pedido se borra con sus calificaciones |
| `pedido_registra_estado` | pedido: insert, update | after | No | Escribe la bitácora `historial_estado_pedido` (011) |

### Por qué before para rechazar

El disparador `before` corre antes de escribir la fila. Si la regla no se cumple, `raise exception`
detiene la sentencia y la fila nunca se escribe. Se rechaza con `raise exception` y no con
`return null`, porque `return null` descarta la fila en silencio y quien la insertó no se entera.

### Por qué after para la bitácora y el promedio

- La bitácora debe registrar solo cambios que de verdad ocurrieron. Un `after` corre cuando la fila
  ya pasó las restricciones y los disparadores `before`. Si la transacción se deshace, la fila de la
  bitácora se deshace con ella.
- El promedio necesita que la calificación ya esté en la tabla para contarla en la suma.
- Los dos devuelven `null`, porque en un `after` el valor de retorno no se usa.

La bitácora solo escribe cuando cambia el estado. Como en clase no se vio `update of columnas` ni
`when (...)`, la función compara `new.estado <> old.estado`. `numero` cuenta los cambios de cada
pedido. Si dos sesiones cambian el mismo pedido a la vez, la segunda choca con la llave primaria
`(id_pedido, numero)` en lugar de duplicar el número.

Al crear la bitácora, 011 registra los pedidos que ya existen con su estado actual y su fecha
(`numero` 1, sin estado anterior). Así ningún pedido queda sin historia.

### Por qué algunos se aplazan hasta el commit

Hay reglas que se rompen por un momento dentro de una transacción correcta:

- RN25: la persona se inserta antes que su fila en `cliente` o `domiciliario`.
- Total y al menos un producto: el pedido se inserta antes que su detalle, y cambiar una cantidad
  obliga a cambiar el total en otra sentencia.

Si se revisaran de inmediato, rechazarían transacciones válidas. Por eso son disparadores de
restricción `deferrable initially deferred`: se revisan al hacer `commit`, cuando la transacción
está completa. Si la regla no se cumple, el `commit` falla y se deshace toda la transacción.

Las demás reglas se revisan de inmediato, porque ninguna transacción válida pasa por un estado que
las incumpla. RN26 también: la persona se registra con su teléfono antes que su rol de
domiciliario.

## Transacciones

[transacciones.sql](../consultas/transacciones.sql) tiene tres transacciones que se corren en orden:

1. **Confirma.** Registra a la clienta 940 con su persona, su rol y su dirección principal. RN25 se
   revisa al `commit` y se cumple. Queda todo.
2. **Rollback.** La clienta arma el pedido 400 y lo abandona. Después del `rollback` no queda nada: ni
   el pedido, ni su detalle, ni su fila en la bitácora.
3. **Rollback to savepoint.** El pedido 401 agrega una bebida después del
   `savepoint antes_de_la_bebida` y la clienta cambia de opinión. `rollback to savepoint` deshace
   solo ese paso. Luego se agrega otro producto y se confirma. El guion no tiene errores a
   propósito, así corre completo en pgAdmin, que deshace toda la transacción ante un error.
   Quedan el pedido 401 con las líneas 401 y 403, por 38 000, y su fila en la bitácora. La línea 402
   no existe.

**Si una sentencia falla.** PostgreSQL marca la transacción como abortada y rechaza toda sentencia
siguiente (`current transaction is aborted`) hasta que se haga:

- `rollback`: se deshace toda la transacción; no queda nada de ella.
- `rollback to savepoint`: se deshace solo lo posterior al savepoint y la transacción sigue viva.

Un `commit` sobre una transacción abortada termina en `rollback`. Por ejemplo, si en la
transacción 3 la línea 402 fuera el producto 7, que es de otro restaurante, el disparador de RN09
la rechazaría: con `rollback to savepoint antes_de_la_bebida` el pedido 401 y su línea 401 siguen,
y con `rollback` no quedaría nada. Si una regla aplazada (RN25, total) falla al hacer `commit`, se
deshace toda la transacción.

## Anomalías con dos usuarios

Un disparador consulta otras tablas con los datos confirmados en ese momento. Con `read committed`,
el nivel por defecto, no ve lo que otra sesión cambió y aún no confirma. Las pruebas de
[concurrencia/](../pruebas/concurrencia) lo muestran con dos sesiones reales:

- **Regla saltada (C1).** A mueve el producto 6 al restaurante 2 y tarda en confirmar. B vende el
  producto 6 en un pedido del restaurante 1; su disparador todavía ve el producto en el restaurante 1
  y lo deja pasar. Las dos confirman y queda un pedido con un producto de otro restaurante.
- **Actualización perdida (C3).** A y B califican a la vez dos pedidos del restaurante 5. Cada
  disparador suma las calificaciones que ve. B no ve la de A y escribe su promedio después. El
  promedio queda en 3.33 cuando debía ser 3.75.

El nivel que las evita es `serializable`:

```sql
begin isolation level serializable;
-- ...
commit;
```

PostgreSQL detecta que las dos transacciones leyeron lo que la otra escribía y aborta una con el
error 40001 (C2 y C4). La aplicación debe repetir completa la transacción abortada. Al repetirla:

- En C2, el disparador ya ve la venta de B y rechaza mover el producto por RN09.
- En C4, la suma ya incluye la calificación de A y el promedio queda en 3.75.

`repeatable read` no basta para C1: cada sesión escribe en una tabla distinta y ninguna ve la otra.
Las restricciones declarativas, como el `unique` de la dirección principal (C5), no tienen este
problema: PostgreSQL hace esperar a la segunda sesión y luego la rechaza.

## Guion de la sustentación

Sobre una base con 001 a 011 y los seeds:

0. **Restricciones rechazando datos** (de [rechazos_restricciones.sql](../pruebas/rechazos_restricciones.sql)):
   - `update calificacion set puntuacion = 6 where id_calificacion = 1;` falla por el check
     `puntuacion_en_escala`.
   - `delete from categoria where id_categoria = 1;` falla por la llave foránea
     `restaurante_de_una_categoria`, que es `on delete restrict`: no se borra una categoría en uso.
1. **Procedimiento que falla:** `call asignar_domiciliario(21, 13);`. El pedido 21 está aceptado.
2. **Procedimiento que funciona:** `call asignar_domiciliario(22, 13);`. Luego se consulta la
   bitácora:
   `select * from historial_estado_pedido where id_pedido = 22;`
3. **Disparador que rechaza:**
   `insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario) values (500, 20, 1, 1, 32000);`
   El producto 1 es del restaurante 1 y el pedido 20 del 4.
4. **Disparador aplazado:**
   `insert into persona (id_persona, nombre, apellido) values (950, 'Sin', 'Rol');`
   Falla al confirmarse, por RN25.
5. **Transacción deshecha:** correr `transacciones.sql` completo (la transacción 1 crea la clienta
   940 que usan las otras dos) y mostrar que no quedó el pedido 400 ni su fila en la bitácora, y
   que del pedido 401 no quedó la línea 402, pero sí el resto.
6. **Anomalía con dos usuarios:** correr antes `pruebas/comprobar.sql`. Abrir dos ventanas de
   consulta en pgAdmin, correr `pruebas/concurrencia/rn09_read_committed_a.sql` en una y, antes de
   10 segundos, `_b.sql` en la otra. `rn09_read_committed_despues.sql` muestra la línea incoherente
   y la deshace. Luego repetir con `rn09_serializable_a.sql` y `_b.sql` y mostrar el 40001: en un
   servidor en español, A recibe "no se pudo serializar el acceso debido a dependencias read/write
   entre transacciones". Correr `rn09_serializable_despues.sql`: su segunda consulta falla a
   propósito por RN09 (la repetición de A); después, seleccionar la última (`delete` del pedido 300)
   y presionar F5 para limpiar.
   - Anomalía: con `read committed`, el disparador de una sesión no ve lo que la otra aún no
     confirma, y las dos confirman un pedido con un producto de otro restaurante (regla saltada).
     Con el promedio pasa lo mismo: se pierde una calificación (actualización perdida).
   - Nivel que la evita: `serializable`. PostgreSQL aborta una de las dos con 40001 y la
     transacción se repite completa.
