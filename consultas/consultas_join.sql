-- Consultas con JOIN sobre los datos semilla (seeds) con las migraciones 001 a 011.
-- Cada consulta empieza con la pregunta del negocio que responde y las filas que se esperan.
-- En pgAdmin: seleccione una consulta y presione F5 (con el archivo completo solo se ve el
-- resultado de la última).


-- 1. ¿Qué pedidos entregados tiene cada cliente, en qué restaurante y por cuánto?
--    Tres tablas: pedido, persona (el cliente) y restaurante.
--    Se esperan 17 filas: de los 24 pedidos, 17 están entregados; los otros 7 son
--    2 cancelados y 5 que siguen en curso.
select p.nombre, p.apellido, r.nombre as restaurante, pe.id_pedido, pe.total
  from pedido pe
  join persona p on p.id_persona = pe.id_cliente
  join restaurante r on r.id_restaurante = pe.id_restaurante
 where pe.estado = 'entregado'
 order by p.apellido, pe.id_pedido;


-- 2. ¿Cuántas calificaciones al restaurante tiene cada uno, incluidos los que no tienen ninguna?
--    Reunión externa: el left join conserva a Wok Express (restaurante 6), que no tiene
--    calificaciones; count(c.id_calificacion) no cuenta los null y le da 0.
--    Se esperan 6 filas, una por restaurante.
select r.id_restaurante, r.nombre, count(c.id_calificacion) as calificaciones
  from restaurante r
  left join calificacion c on c.id_restaurante = r.id_restaurante and c.id_domiciliario is null
 group by r.id_restaurante, r.nombre
 order by calificaciones desc, r.id_restaurante;


-- 3. ¿Cuántos pedidos ha entregado cada domiciliario, incluidos los que no han entregado ninguno?
--    La condición sobre la tabla de la derecha (estado = 'entregado') va en el on: así el left
--    join solo une los pedidos entregados y conserva a los domiciliarios sin ninguno, con 0.
--    Se esperan 6 filas; Ricardo Molina (17) aparece con 0.
--    Si la condición se pasa al where, Ricardo desaparece: su fila tiene pe.estado en null y
--    el where la descarta, y quedan 5 filas (consulta 3b).
select p.id_persona, p.nombre, p.apellido, count(pe.id_pedido) as entregados
  from domiciliario d
  join persona p on p.id_persona = d.id_domiciliario
  left join pedido pe on pe.id_domiciliario = d.id_domiciliario and pe.estado = 'entregado'
 group by p.id_persona, p.nombre, p.apellido
 order by entregados desc, p.id_persona;

-- 3b. La misma consulta con la condición en el where, para comparar: 5 filas.
select p.id_persona, p.nombre, p.apellido, count(pe.id_pedido) as entregados
  from domiciliario d
  join persona p on p.id_persona = d.id_domiciliario
  left join pedido pe on pe.id_domiciliario = d.id_domiciliario
 where pe.estado = 'entregado'
 group by p.id_persona, p.nombre, p.apellido
 order by entregados desc, p.id_persona;


-- 4. ¿Qué clientes registrados nunca han hecho un pedido?
--    Reunión externa y filtro is null: quedan los clientes sin ninguna fila en pedido.
--    Se esperan 2 filas: Felipe Guerrero (10) e Isabella Navarro (11).
select c.id_cliente, p.nombre, p.apellido, c.correo
  from cliente c
  join persona p on p.id_persona = c.id_cliente
  left join pedido pe on pe.id_cliente = c.id_cliente
 where pe.id_pedido is null
 order by c.id_cliente;


-- 5. ¿Cuánto ha vendido cada restaurante en pedidos entregados y cuántas unidades?
--    Tres tablas con agrupación: restaurante, pedido y detalle_pedido.
--    Se esperan 5 filas: Wok Express no tiene pedidos y el join interno lo deja fuera.
select r.nombre, count(distinct pe.id_pedido) as pedidos, sum(d.cantidad) as unidades,
       sum(d.cantidad * d.precio_unitario) as ventas
  from restaurante r
  join pedido pe on pe.id_restaurante = r.id_restaurante
  join detalle_pedido d on d.id_pedido = pe.id_pedido
 where pe.estado = 'entregado'
 group by r.nombre
 order by ventas desc;


-- 6. ¿Qué personas son a la vez clientes y domiciliarios?
--    Reunión de los dos roles por la misma persona (RN25, generalización solapada).
--    Se esperan 2 filas: Luis Barrios (15) y Paola Jiménez (16).
select p.id_persona, p.nombre, p.apellido, c.correo, d.vehiculo
  from persona p
  join cliente c on c.id_cliente = p.id_persona
  join domiciliario d on d.id_domiciliario = p.id_persona
 order by p.id_persona;
