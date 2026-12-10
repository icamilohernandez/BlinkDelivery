-- Se corre completo cuando A y B terminaron.

-- C1 acepta anomalía: el pedido 300 quedó con un producto de otro restaurante
select comprobar(count(d.id_detalle_pedido) = 1, 'línea incoherente del pedido 300')
  from detalle_pedido d
  join pedido pe on pe.id_pedido = d.id_pedido
  join producto pr on pr.id_producto = d.id_producto
 where d.id_pedido = 300 and pr.id_restaurante <> pe.id_restaurante;

-- C1 acepta deshacer la anomalía
begin;
delete from pedido where id_pedido = 300;
update producto set id_restaurante = 1 where id_producto = 6;
commit;
