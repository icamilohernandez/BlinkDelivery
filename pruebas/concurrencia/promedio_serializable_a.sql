-- Sesión A: califica el pedido 310 (restaurante 5) y espera 10 segundos antes del commit.
-- En pgAdmin: corra este archivo y, antes de que termine, corra el _b en otra pestaña.

-- C4A acepta calificar el pedido 310 con 5
begin isolation level serializable;
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (310, 310, 'restaurante', 5, null, current_date);
select pg_sleep(10);
commit;
