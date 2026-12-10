-- Se corre completo cuando A y B terminaron. La segunda prueba da error a propósito:
-- en pgAdmin, después de verlo, seleccione la tercera y presione F5.

-- C2 acepta el producto 6 sigue en el restaurante 1 y el pedido 300 es coherente
select comprobar(id_restaurante = 1, 'producto 6 en el restaurante 1')
  from producto where id_producto = 6;

-- C2 rechaza RN09 repetir la transacción de A ahora ve la venta y la regla la rechaza
update producto set id_restaurante = 2 where id_producto = 6;

-- C2 acepta limpiar el pedido 300
delete from pedido where id_pedido = 300;
