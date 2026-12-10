-- Diagnóstico de integridad: cada consulta devuelve los datos que incumplen una regla.
-- Se corre antes de aplicar 010 (los disparadores no revisan las filas que ya existen) y en
-- cualquier momento después. Si no devuelve filas, los datos están bien.
-- No corrige nada: cada fila dice qué regla incumple y con qué datos, para decidir a mano.
-- En pgAdmin: seleccione una consulta y presione F5 (con el archivo completo solo se ve el
-- resultado de la última).

-- RN27: pedidos entregados en una dirección de otro cliente.
select 'RN27' as regla, pe.id_pedido, pe.id_cliente, d.id_direccion, d.id_cliente as dueno_direccion
  from pedido pe
  join direccion d on d.id_direccion = pe.id_direccion
 where d.id_cliente <> pe.id_cliente;

-- RN09: líneas con un producto de otro restaurante.
select 'RN09' as regla, d.id_detalle_pedido, d.id_pedido, pe.id_restaurante as restaurante_pedido,
       d.id_producto, pr.id_restaurante as restaurante_producto
  from detalle_pedido d
  join pedido pe on pe.id_pedido = d.id_pedido
  join producto pr on pr.id_producto = d.id_producto
 where pr.id_restaurante <> pe.id_restaurante;

-- RN12: calificaciones de un pedido no entregado o que no coinciden con su pedido.
select 'RN12' as regla, c.id_calificacion, c.id_pedido, pe.estado,
       c.id_cliente, pe.id_cliente as cliente_pedido,
       c.id_restaurante, pe.id_restaurante as restaurante_pedido,
       c.id_domiciliario, pe.id_domiciliario as domiciliario_pedido
  from calificacion c
  join pedido pe on pe.id_pedido = c.id_pedido
 where pe.estado <> 'entregado'
    or c.id_cliente <> pe.id_cliente
    or c.id_restaurante <> pe.id_restaurante
    or (c.id_domiciliario is not null and c.id_domiciliario is distinct from pe.id_domiciliario);

-- RN25: personas que no son cliente ni domiciliario.
select 'RN25' as regla, p.id_persona, p.nombre, p.apellido
  from persona p
  left join cliente c on c.id_cliente = p.id_persona
  left join domiciliario d on d.id_domiciliario = p.id_persona
 where c.id_cliente is null and d.id_domiciliario is null;

-- RN26: domiciliarios sin teléfono.
select 'RN26' as regla, p.id_persona, p.nombre, p.apellido
  from domiciliario d
  join persona p on p.id_persona = d.id_domiciliario
 where p.telefono is null or btrim(p.telefono) = '';

-- Clientes con más de una dirección principal.
select 'PRINCIPAL' as regla, d1.id_cliente, d1.id_direccion, d2.id_direccion as otra_principal
  from direccion d1
  join direccion d2 on d2.id_cliente = d1.id_cliente and d2.id_direccion > d1.id_direccion
 where d1.es_principal = true and d2.es_principal = true;

-- Pedidos sin productos.
select 'SIN_PRODUCTOS' as regla, pe.id_pedido
  from pedido pe
  left join detalle_pedido d on d.id_pedido = pe.id_pedido
 where d.id_detalle_pedido is null;

-- Pedidos cuyo total no es la suma de su detalle.
select 'TOTAL' as regla, pe.id_pedido, pe.total
  from pedido pe
 where pe.total <> (select coalesce(sum(d.cantidad * d.precio_unitario), 0)
                      from detalle_pedido d
                     where d.id_pedido = pe.id_pedido);

-- Restaurantes cuyo promedio guardado no coincide con sus calificaciones al restaurante.
select 'PROMEDIO' as regla, r.id_restaurante, r.calificacion_promedio
  from restaurante r
 where r.calificacion_promedio is distinct from
       (select round(sum(c.puntuacion) * 1.0 / count(c.puntuacion), 2)
          from calificacion c
         where c.id_restaurante = r.id_restaurante and c.id_domiciliario is null);
