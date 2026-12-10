-- Guion de transacciones: una que confirma, una que se deshace con rollback y una que deshace
-- solo una parte con rollback to savepoint. Requiere las migraciones 010 y 011.
-- Se corre completo (F5) en pgAdmin o con psql. pgAdmin muestra solo el resultado de la
-- última consulta: para ver otra, selecciónela y presione F5.


-- Transacción 1: registrar una clienta nueva con su dirección principal. Confirma.
-- La persona y su rol van juntos porque RN25 se revisa al hacer commit.
begin;

insert into persona (id_persona, nombre, apellido, telefono)
values (940, 'Lucía', 'Transacción', '3009400940');

insert into cliente (id_cliente, correo, contrasena_hash, fecha_registro)
values (940, 'lucia.transaccion@ejemplo.com', 'hash-de-prueba', current_date);

insert into direccion (id_direccion, id_cliente, alias, direccion_texto, ciudad, referencia,
es_principal)
values (940, 940, 'Casa', 'Calle 50 # 40-30', 'Barranquilla', null, true);

commit;

-- Queda: la persona 940, su rol de cliente y su dirección principal.
select p.id_persona, p.nombre, c.correo, d.direccion_texto
  from persona p
  join cliente c on c.id_cliente = p.id_persona
  join direccion d on d.id_cliente = c.id_cliente
 where p.id_persona = 940;


-- Transacción 2: la clienta arma un pedido y lo abandona antes de pagar. Se deshace.
begin;

insert into pedido (id_pedido, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas)
values (400, 1, null, 940, 'recibido', current_date, 64000, null);

insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (400, 400, 1, 2, 32000);

rollback;

-- Queda: nada. Ni el pedido 400, ni su detalle, ni su fila en la bitácora.
select count(id_pedido) as pedidos_400 from pedido where id_pedido = 400;
select count(id_pedido) as bitacora_400 from historial_estado_pedido where id_pedido = 400;


-- Transacción 3: la clienta agrega una bebida y luego cambia de opinión.
-- El savepoint permite deshacer solo ese paso y seguir con el resto del pedido.
--
-- Si una sentencia falla dentro de una transacción (por ejemplo, una línea con un producto de
-- otro restaurante, que rechaza RN09), PostgreSQL marca la transacción como abortada: rechaza
-- toda sentencia siguiente hasta que se haga rollback, que deshace todo, o rollback to savepoint,
-- que deshace solo lo hecho después del savepoint. Un commit sobre una transacción abortada
-- termina en rollback. pgAdmin, con "Auto rollback on error", hace el rollback completo él solo.
begin;

insert into pedido (id_pedido, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas)
values (401, 1, null, 940, 'recibido', current_date, 38000, 'Sin cebolla');

insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (401, 401, 1, 1, 32000);

savepoint antes_de_la_bebida;

insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (402, 401, 5, 1, 5000);

-- Deshace la línea 402 y conserva el pedido y la línea 401.
rollback to savepoint antes_de_la_bebida;

-- En su lugar pide una arepa de huevo.
insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (403, 401, 3, 1, 6000);

commit;

-- Queda: el pedido 401 con las líneas 401 y 403 (32000 + 6000 = 38000) y su fila en la bitácora.
-- La línea 402 no existe.
select pe.id_pedido, pe.total, d.id_detalle_pedido, d.id_producto, d.cantidad, d.precio_unitario
  from pedido pe
  join detalle_pedido d on d.id_pedido = pe.id_pedido
 where pe.id_pedido = 401
 order by d.id_detalle_pedido;

select id_pedido, numero, estado_anterior, estado_nuevo
  from historial_estado_pedido
 where id_pedido = 401;
