-- Se corre completo cuando A y B terminaron.

-- C4B acepta repetir la transacción que falló con 40001
begin isolation level serializable;
insert into calificacion (id_calificacion, id_pedido, tipo, puntuacion, comentario, fecha)
values (311, 311, 'restaurante', 5, null, current_date);
commit;

-- C4 acepta el promedio del restaurante 5 cuenta las dos calificaciones
select comprobar(calificacion_promedio = 3.75, 'promedio del restaurante 5')
  from restaurante where id_restaurante = 5;
