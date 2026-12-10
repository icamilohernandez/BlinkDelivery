-- 007: calificación por tipo. Un pedido admite una calificación a su restaurante y otra al
-- domiciliario que lo entregó. El cliente, el restaurante y el domiciliario calificados son los
-- del pedido, así que calificacion ya no los guarda: dependen solo de id_pedido, que es parte de
-- la clave (id_pedido, tipo), y la tabla no estaría en 2FN. Ver docs/AuditoriaNormalizacion.md.

alter table calificacion
    add column tipo varchar(15) not null default 'restaurante'
    constraint tipo_calificacion_valido check (tipo = 'restaurante' or tipo = 'domiciliario');

alter table calificacion
    drop constraint calificacion_por_pedido_unica;

alter table calificacion
    add constraint calificacion_por_tipo_unica unique (id_pedido, tipo);

alter table calificacion
    drop column id_cliente;

alter table calificacion
    drop column id_restaurante;
