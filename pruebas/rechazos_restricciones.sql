-- El servidor rechazando datos: una prueba por tipo de restricción de las migraciones 001 a 009.
-- Se corre sobre una base con 001-011 y los seeds. Ninguna prueba deja cambios.
-- Cada prueba empieza con un comentario que dice lo esperado:
--   "rechaza <texto>"  debe dar error y el mensaje debe contener ese texto
--   "acepta"           ninguna sentencia de la prueba debe dar error
-- En pgAdmin se corre una prueba a la vez: seleccione desde su comentario hasta antes del
-- siguiente y presione F5. Requiere la función comprobar de pruebas/comprobar.sql.


-- check

-- R01 rechaza estado_pedido_valido un pedido con un estado que no existe
update pedido set estado = 'perdido' where id_pedido = 20;

-- R02 rechaza puntuacion_en_escala una calificación de 6 estrellas
update calificacion set puntuacion = 6 where id_calificacion = 1;

-- R03 rechaza precio_positivo un producto con precio cero
update producto set precio = 0 where id_producto = 1;

-- R04 rechaza vehiculo_valido un domiciliario en patineta
update domiciliario set vehiculo = 'patineta' where id_domiciliario = 13;


-- unique y primary key

-- R05 rechaza correo_cliente_unico dos clientes con el mismo correo
update cliente set correo = 'andres.pena@ejemplo.com' where id_cliente = 1;

-- R06 rechaza nombre_categoria_unico dos categorías con el mismo nombre
insert into categoria (id_categoria, nombre) values (99, 'Postres');

-- R07 rechaza categoria_pk dos categorías con el mismo id
insert into categoria (id_categoria, nombre) values (1, 'Mariscos');


-- not null

-- R08 rechaza not-null una categoría sin nombre
insert into categoria (id_categoria, nombre) values (98, null);


-- foreign key

-- R09 rechaza producto_de_un_restaurante un producto de un restaurante que no existe
insert into producto (id_producto, id_restaurante, nombre, descripcion, precio, disponible)
values (99, 999, 'Arepa', null, 5000, true);

-- R10 rechaza restaurante_de_una_categoria borrar una categoría que tiene restaurantes (restrict)
delete from categoria where id_categoria = 1;

-- R11 acepta borrar un cliente borra sus direcciones (cascade)
begin;
insert into persona (id_persona, nombre, apellido, telefono) values (960, 'Borra', 'Cascada', null);
insert into cliente (id_cliente, correo, contrasena_hash, fecha_registro)
values (960, 'borra.cascada@ejemplo.com', 'hash_demo_960', current_date);
insert into direccion (id_direccion, id_cliente, alias, direccion_texto, ciudad, referencia,
es_principal) values (960, 960, 'Casa', 'Calle 9 # 6-0', 'Barranquilla', null, true);
delete from cliente where id_cliente = 960;
select comprobar(count(id_direccion) = 0, 'la dirección 960 se borró con su cliente')
  from direccion where id_direccion = 960;
delete from persona where id_persona = 960;
commit;
