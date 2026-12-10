-- Sesión B: mientras A espera, vende el producto 6 en un pedido del restaurante 1.
-- Su disparador lee el producto antes del commit de A y lo ve todavía en el restaurante 1.

-- C1B acepta vender el producto 6 en el restaurante 1 sin ver el cambio de A
begin isolation level read committed;
select pg_sleep(1);
insert into pedido (id_pedido, id_cliente, id_restaurante, id_domiciliario, id_direccion, estado,
fecha_pedido, total, notas) values (300, 1, 1, null, 2, 'recibido', now(), 9000, null);
insert into detalle_pedido (id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario)
values (300, 300, 6, 1, 9000);
commit;
