-- Sesión B: mientras A espera, registra otra dirección principal del mismo cliente.
-- Espera a que A confirme y luego es rechazada.

-- C5B rechaza direccion_principal_unica segunda principal mientras A registra la suya
begin;
select pg_sleep(1);
insert into direccion (id_direccion, id_cliente, alias, direccion_texto, ciudad, referencia,
es_principal) values (72, 910, 'Trabajo', 'Calle 7 # 7-2', 'Barranquilla', null, true);
commit;
