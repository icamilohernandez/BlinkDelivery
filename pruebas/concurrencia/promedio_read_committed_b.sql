-- Sesión B: mientras A espera, califica el pedido 311 del mismo restaurante.
-- Su update del promedio espera a A, pero la suma la hizo sin ver la calificación de A.

-- C3B acepta calificar el pedido 311 con 5 mientras A no confirma
begin isolation level read committed;
select pg_sleep(1);
insert into calificacion (id_calificacion, id_pedido, id_cliente, id_restaurante, id_domiciliario,
puntuacion, comentario, fecha) values (311, 311, 3, 5, null, 5, null, now());
commit;
