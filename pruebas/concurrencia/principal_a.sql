-- Sesión A: registra la dirección principal del cliente 910 y espera 10 segundos.
-- En pgAdmin: corra este archivo y, antes de que termine, corra el _b en otra pestaña.

-- C5A acepta primera dirección principal del cliente 910
begin;
insert into direccion (id_direccion, id_cliente, alias, direccion_texto, ciudad, referencia,
es_principal) values (71, 910, 'Casa', 'Calle 7 # 7-1', 'Barranquilla', null, true);
select pg_sleep(10);
commit;
