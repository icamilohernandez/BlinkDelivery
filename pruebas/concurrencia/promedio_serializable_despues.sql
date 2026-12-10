-- Se corre completo cuando A y B terminaron.

-- C4B acepta repetir la transacción que falló con 40001
begin isolation level serializable;
insert into calificacion (id_calificacion, id_pedido, id_cliente, id_restaurante, id_domiciliario,
puntuacion, comentario, fecha) values (311, 311, 3, 5, null, 5, null, now());
commit;

-- C4 acepta el promedio del restaurante 5 cuenta las dos calificaciones
select comprobar(calificacion_promedio = 3.75, 'promedio del restaurante 5')
  from restaurante where id_restaurante = 5;
