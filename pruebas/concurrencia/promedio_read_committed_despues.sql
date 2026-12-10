-- Se corre completo cuando A y B terminaron.

-- C3 acepta anomalía: el promedio quedó en 3.33 y debía ser 3.75
select comprobar(calificacion_promedio = 3.33, 'promedio perdido del restaurante 5')
  from restaurante where id_restaurante = 5;

-- C3 acepta borrar las dos calificaciones recalcula el promedio correcto
delete from calificacion where id_pedido = 310 or id_pedido = 311;
select comprobar(calificacion_promedio = 2.50, 'promedio del restaurante 5 restaurado')
  from restaurante where id_restaurante = 5;
