create table producto (
    id_producto integer
        constraint producto_pk primary key,
    id_restaurante integer not null
        constraint producto_de_un_restaurante
        references restaurante (id_restaurante) on delete cascade,
    nombre varchar(100) not null,
    descripcion varchar(200),
    precio numeric(10,2) not null
        constraint precio_positivo check (precio > 0),
    disponible boolean not null default true
);
