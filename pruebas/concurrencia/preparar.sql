-- Datos para las pruebas de dos sesiones:
-- un cliente sin direcciones y dos pedidos entregados del restaurante 5 sin calificar.

begin;
insert into persona (id_persona, nombre, apellido, telefono) values (910, 'Dos', 'Sesiones', null);
insert into cliente (id_cliente, correo, contrasena_hash, fecha_registro)
values (910, 'dos.sesiones@ejemplo.com', '', current_date);

insert into pedido (id_pedido, id_cliente, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas) values
(310, 3, 5, 18, 4, 'entregado', now(), 34000, null),
(311, 3, 5, 18, 4, 'entregado', now(), 34000, null);
insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (310, 310, 23, 1, 34000), (311, 311, 23, 1, 34000);
commit;
