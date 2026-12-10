-- Filas incoherentes cargadas antes de 010, una por regla. El diagnóstico debe encontrar cada
-- una y, al aplicar 010, la llave foránea de RN27 debe detener la migración sin aplicar nada.

update pedido set id_direccion = 3 where id_pedido = 5;
update detalle_pedido set id_producto = 7 where id_detalle_pedido = 1;
update calificacion set id_cliente = 2 where id_calificacion = 6;
insert into persona (id_persona, nombre, apellido, telefono) values (930, 'Sin', 'Rol', null);
update persona set telefono = null where id_persona = 13;
update direccion set es_principal = true where id_direccion = 2;
update pedido set total = 1000 where id_pedido = 9;
update restaurante set calificacion_promedio = 1 where id_restaurante = 3;
