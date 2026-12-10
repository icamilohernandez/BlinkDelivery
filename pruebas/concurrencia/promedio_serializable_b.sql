-- Sesión B: igual que con read committed, pero en serializable el update del promedio
-- falla con 40001 cuando A confirma. La transacción se repite en promedio_serializable_despues.

-- C4B rechaza 40001 calificar el pedido 311 mientras A no confirma
begin isolation level serializable;
select pg_sleep(1);
insert into calificacion (id_calificacion, id_pedido, id_cliente, id_restaurante, id_domiciliario,
puntuacion, comentario, fecha) values (311, 311, 3, 5, null, 5, null, now());
commit;
