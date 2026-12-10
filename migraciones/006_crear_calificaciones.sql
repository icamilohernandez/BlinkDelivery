create table calificacion (
    id_calificacion integer
        constraint calificacion_pk primary key,
    id_pedido integer not null
        constraint calificacion_por_pedido_unica unique
        constraint calificacion_de_un_pedido references pedido (id_pedido) on delete cascade,
    id_cliente integer not null
        constraint calificacion_de_un_cliente references cliente (id_cliente) on delete restrict,
    id_restaurante integer not null
        constraint calificacion_a_un_restaurante
        references restaurante (id_restaurante) on delete restrict,
    puntuacion integer not null
        constraint puntuacion_en_escala check (puntuacion >= 1 and puntuacion <= 5),
    comentario varchar(200),
    fecha date not null
);
