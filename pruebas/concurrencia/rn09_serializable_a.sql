-- Sesión A: mueve el producto 6 (nunca vendido) al restaurante 2 y espera 10 segundos.
-- En pgAdmin: corra este archivo y, antes de que termine, corra el _b en otra pestaña.
-- El commit falla con 40001: la aplicación debe repetir la transacción completa.

-- C2A rechaza 40001 mover el producto 6 al restaurante 2 mientras B lo vende
begin isolation level serializable;
update producto set id_restaurante = 2 where id_producto = 6;
select pg_sleep(10);
commit;
