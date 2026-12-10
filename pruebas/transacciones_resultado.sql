-- Comprueba lo que dejó consultas/transacciones.sql. Se corre completo; si algo no quedó
-- como se esperaba, comprobar da un error que lo dice.

-- T60 acepta la transacción 1 confirmó la clienta 940 con su dirección
select comprobar(count(d.id_direccion) = 1, 'clienta 940 con dirección')
  from cliente c
  join direccion d on d.id_cliente = c.id_cliente
 where c.id_cliente = 940;

-- T61 acepta la transacción 2 no dejó el pedido 400
select comprobar(count(id_pedido) = 0, 'pedido 400 deshecho')
  from pedido where id_pedido = 400;

-- T62 acepta la transacción 3 dejó el pedido 401 con dos líneas y sin la línea 402
select comprobar(count(id_detalle_pedido) = 2 and sum(cantidad * precio_unitario) = 38000,
                 'pedido 401 con las líneas 401 y 403')
  from detalle_pedido where id_pedido = 401;
select comprobar(count(id_detalle_pedido) = 0, 'línea 402 deshecha')
  from detalle_pedido where id_detalle_pedido = 402;
