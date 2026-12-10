-- Pruebas de las migraciones 010 y 011 sobre una base recién cargada con 001-011, los seeds
-- y pruebas/comprobar.sql. Van en orden: unas usan los datos que dejan las anteriores.
-- Cada prueba empieza con un comentario que dice lo esperado:
--   "acepta"           ninguna sentencia de la prueba debe dar error
--   "rechaza <texto>"  debe dar error y el mensaje debe contener ese texto
-- En pgAdmin se corre una prueba a la vez: seleccione desde su comentario hasta antes del
-- siguiente y presione F5. Correr el archivo completo se detiene en la primera que rechaza.
-- pruebas/ejecutar_pruebas.sh las corre todas con psql y compara lo esperado con lo obtenido.


-- RN27: el pedido va a una dirección de su mismo cliente

-- T01 acepta pedido en una dirección del cliente 1
begin;
insert into pedido (id_pedido, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas) values (100, 1, null, 2, 'recibido', current_date, 6000, null);
insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (100, 100, 3, 1, 6000);
commit;

-- T02 acepta el cliente del pedido sale de su dirección
select comprobar(d.id_cliente = 1, 'el pedido 100 es del cliente 1')
  from pedido pe
  join direccion d on d.id_direccion = pe.id_direccion
 where pe.id_pedido = 100;

-- T03 rechaza RN27 pasar a otro cliente una dirección con pedidos
update direccion set id_cliente = 2 where id_direccion = 2;

-- T04 rechaza RN27 cambiar el pedido a una dirección de otro cliente
update pedido set id_direccion = 3 where id_pedido = 100;

-- T05 rechaza pedido_con_direccion borrar una dirección usada por pedidos
delete from direccion where id_direccion = 1;

-- T06 acepta registrar y borrar una dirección sin pedidos
insert into direccion (id_direccion, id_cliente, alias, direccion_texto, ciudad, referencia,
es_principal) values (60, 3, 'Prueba', 'Calle 1 # 1-1', 'Barranquilla', null, null);
delete from direccion where id_direccion = 60;


-- RN09: productos del restaurante del pedido

-- T07 rechaza RN09 línea con un producto de otro restaurante
insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (101, 20, 1, 1, 32000);

-- T08 rechaza RN09 mover a otro restaurante un producto vendido
update producto set id_restaurante = 2 where id_producto = 1;

-- T09 acepta mover un producto que nunca se vendió
begin;
update producto set id_restaurante = 2 where id_producto = 6;
update producto set id_restaurante = 1 where id_producto = 6;
commit;

-- T10 rechaza RN09 cambiar el restaurante de un pedido con productos
update pedido set id_restaurante = 1 where id_pedido = 20;

-- T11 rechaza RN09 cambiar el producto de una línea por uno de otro restaurante
update detalle_pedido set id_producto = 1 where id_detalle_pedido = 42;


-- RN12: calificaciones

-- T12 acepta calificar al restaurante de un pedido entregado
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (100, 15, 'restaurante', 3, null, current_date);

-- T13 acepta calificar al domiciliario que entregó el mismo pedido
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (101, 15, 'domiciliario', 5, null, current_date);

-- T14 rechaza calificacion_por_tipo_unica segunda calificación al restaurante del pedido
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (102, 15, 'restaurante', 4, null, current_date);

-- T15 rechaza calificacion_por_tipo_unica segunda calificación al domiciliario del pedido
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (103, 15, 'domiciliario', 4, null, current_date);

-- T16 rechaza RN12 calificar al domiciliario de un pedido que no tuvo domiciliario
begin;
insert into pedido (id_pedido, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas) values (105, 1, null, 2, 'entregado', current_date, 6000, 'Recogido en el local');
insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (105, 105, 3, 1, 6000);
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (104, 105, 'domiciliario', 4, null, current_date);
rollback;

-- T17 rechaza RN12 calificar un pedido no entregado
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (105, 20, 'restaurante', 4, null, current_date);

-- T18 rechaza tipo_calificacion_valido calificación de un tipo que no existe
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (106, 16, 'producto', 4, null, current_date);

-- T19 acepta la calificación es del cliente y del restaurante de su pedido
select comprobar(d.id_cliente = 1 and pe.id_restaurante = 2, 'calificación 100 del cliente 1 al restaurante 2')
  from calificacion c
  join pedido pe on pe.id_pedido = c.id_pedido
  join direccion d on d.id_direccion = pe.id_direccion
 where c.id_calificacion = 100;

-- T20 rechaza RN12 sacar de entregado un pedido calificado
update pedido set estado = 'cancelado' where id_pedido = 15;

-- T21 rechaza RN12 cambiar el domiciliario de un pedido calificado
update pedido set id_domiciliario = 14 where id_pedido = 15;

-- T22 rechaza RN12 cambiar la dirección de un pedido calificado
update pedido set id_direccion = 2 where id_pedido = 15;

-- T23 acepta cambiar el estado de un pedido sin calificar
begin;
update pedido set estado = 'cancelado' where id_pedido = 12;
rollback;


-- Promedio del restaurante

-- T24 acepta el promedio del restaurante 2 incluye la calificación nueva
select comprobar(calificacion_promedio = 4.00, 'promedio del restaurante 2 tras calificar')
  from restaurante where id_restaurante = 2;

-- T25 acepta la calificación al domiciliario no cuenta en el promedio
begin;
delete from calificacion where id_calificacion = 101;
select comprobar(calificacion_promedio = 4.00, 'promedio sin la calificación del domiciliario')
  from restaurante where id_restaurante = 2;
rollback;

-- T26 acepta borrar la calificación devuelve el promedio anterior
begin;
delete from calificacion where id_calificacion = 100;
select comprobar(calificacion_promedio = 4.33, 'promedio del restaurante 2 tras borrar')
  from restaurante where id_restaurante = 2;
rollback;

-- T27 acepta un restaurante sin calificaciones queda sin promedio
begin;
delete from calificacion where id_calificacion = 3 or id_calificacion = 7;
select comprobar(calificacion_promedio is null, 'promedio del restaurante 5 sin calificaciones')
  from restaurante where id_restaurante = 5;
rollback;


-- Total del pedido y al menos un producto (se revisan al hacer commit)

-- T28 rechaza productos pedido sin productos
insert into pedido (id_pedido, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas) values (102, 1, null, 2, 'recibido', current_date, 0, null);

-- T29 rechaza total pedido cuyo total no es la suma del detalle
begin;
insert into pedido (id_pedido, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas) values (103, 1, null, 2, 'recibido', current_date, 9999, null);
insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (103, 103, 3, 1, 6000);
commit;

-- T30 rechaza total cambiar el total de un pedido
update pedido set total = 1 where id_pedido = 1;

-- T31 rechaza total cambiar la cantidad de una línea sin ajustar el total
update detalle_pedido set cantidad = 5 where id_detalle_pedido = 1;

-- T32 acepta cambiar la cantidad y el total en la misma transacción
begin;
update detalle_pedido set cantidad = 3 where id_detalle_pedido = 1;
update pedido set total = 106000 where id_pedido = 1;
commit;

-- T33 rechaza productos borrar todas las líneas de un pedido
delete from detalle_pedido where id_pedido = 20;

-- T34 acepta borrar un pedido con su detalle
delete from pedido where id_pedido = 100;


-- RN25: toda persona tiene rol (se revisa al hacer commit)

-- T35 rechaza RN25 persona sin rol
insert into persona (id_persona, nombre, apellido, telefono) values (920, 'Sin', 'Rol', null);

-- T36 acepta persona con su rol en la misma transacción
begin;
insert into persona (id_persona, nombre, apellido, telefono) values (921, 'Con', 'Rol', null);
insert into cliente (id_cliente, correo, contrasena_hash, fecha_registro)
values (921, 'con.rol@ejemplo.com', '', current_date);
commit;

-- T37 rechaza RN25 quitar el único rol de una persona
delete from cliente where id_cliente = 921;

-- T38 acepta quitar un rol a quien tiene los dos
begin;
insert into persona (id_persona, nombre, apellido, telefono) values (922, 'Dos', 'Roles', '3000000922');
insert into cliente (id_cliente, correo, contrasena_hash, fecha_registro)
values (922, 'dos.roles@ejemplo.com', '', current_date);
insert into domiciliario (id_domiciliario, vehiculo, estado, fecha_registro)
values (922, 'moto', 'disponible', current_date);
commit;
delete from domiciliario where id_domiciliario = 922;

-- T39 acepta borrar la persona junto con su rol
begin;
delete from cliente where id_cliente = 921;
delete from persona where id_persona = 921;
commit;


-- RN26: el domiciliario tiene teléfono

-- T40 rechaza RN26 domiciliario sin teléfono
begin;
insert into persona (id_persona, nombre, apellido, telefono) values (923, 'Sin', 'Telefono', null);
insert into domiciliario (id_domiciliario, vehiculo, estado, fecha_registro)
values (923, 'moto', 'disponible', current_date);
rollback;

-- T41 rechaza RN26 dejar en blanco el teléfono de un domiciliario
update persona set telefono = '   ' where id_persona = 13;

-- T42 acepta quitar el teléfono a quien solo es cliente
update persona set telefono = null where id_persona = 1;


-- Una sola dirección principal por cliente

-- T43 rechaza direccion_principal_unica segunda dirección principal del mismo cliente
insert into direccion (id_direccion, id_cliente, alias, direccion_texto, ciudad, referencia,
es_principal) values (61, 1, 'Otra', 'Calle 2 # 2-2', 'Barranquilla', null, true);

-- T44 rechaza direccion_principal_unica marcar como principal una segunda dirección
update direccion set es_principal = true where id_direccion = 2;

-- T45 rechaza principal_solo_verdadero guardar false en es_principal
update direccion set es_principal = false where id_direccion = 2;

-- T46 acepta cambiar de dirección principal
begin;
update direccion set es_principal = null where id_direccion = 1;
update direccion set es_principal = true where id_direccion = 2;
commit;


-- 011: procedimientos y bitácora

-- T47 acepta asignar_domiciliario a un pedido en preparación
call asignar_domiciliario(22, 13);
select comprobar(estado = 'asignado' and id_domiciliario = 13, 'pedido 22 asignado')
  from pedido where id_pedido = 22;
select comprobar(estado = 'en entrega', 'domiciliario 13 en entrega')
  from domiciliario where id_domiciliario = 13;

-- T48 acepta la bitácora guarda el cambio de estado hecho por el procedimiento
select comprobar(count(numero) = 1, 'una fila en la bitácora del pedido 22')
  from historial_estado_pedido
 where id_pedido = 22 and estado_anterior = 'en preparación' and estado_nuevo = 'asignado';

-- T49 rechaza existe asignar_domiciliario con un pedido que no existe
call asignar_domiciliario(999, 15);

-- T50 rechaza existe asignar_domiciliario con un domiciliario que no existe
call asignar_domiciliario(21, 999);

-- T51 rechaza asigna asignar_domiciliario a un pedido que no está en preparación
call asignar_domiciliario(21, 15);

-- T52 rechaza disponible asignar_domiciliario con un domiciliario ocupado
begin;
update pedido set estado = 'en preparación' where id_pedido = 21;
call asignar_domiciliario(21, 14);
rollback;

-- T53 acepta cancelar_pedido libera al domiciliario
call cancelar_pedido(22);
select comprobar(estado = 'cancelado', 'pedido 22 cancelado')
  from pedido where id_pedido = 22;
select comprobar(estado = 'disponible', 'domiciliario 13 disponible')
  from domiciliario where id_domiciliario = 13;

-- T54 rechaza cancelar cancelar_pedido sobre un pedido entregado
call cancelar_pedido(1);

-- T55 acepta calificar_restaurante toma cliente y restaurante del pedido
call calificar_restaurante(110, 12, 5, 'Llegó rápido');
select comprobar(count(id_calificacion) = 1, 'calificación 110 al restaurante del pedido 12')
  from calificacion where id_calificacion = 110 and id_pedido = 12 and tipo = 'restaurante';
select comprobar(calificacion_promedio = 4.67, 'promedio del restaurante 4')
  from restaurante where id_restaurante = 4;

-- T56 rechaza calificado calificar_restaurante dos veces el mismo pedido
call calificar_restaurante(111, 12, 4, null);

-- T57 rechaza califica calificar_restaurante un pedido no entregado
call calificar_restaurante(112, 20, 4, null);

-- T58 rechaza puntuación calificar_restaurante con una puntuación fuera de escala
call calificar_restaurante(113, 16, 7, null);

-- T59 acepta la bitácora registra los pedidos nuevos
begin;
insert into pedido (id_pedido, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas) values (104, 1, null, 2, 'recibido', current_date, 6000, null);
insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (104, 104, 3, 1, 6000);
select comprobar(count(numero) = 1, 'bitácora del pedido 104')
  from historial_estado_pedido
 where id_pedido = 104 and estado_anterior is null and estado_nuevo = 'recibido';
rollback;
