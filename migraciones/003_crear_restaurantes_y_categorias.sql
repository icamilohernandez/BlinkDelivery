create table restaurante (
    id_restaurante integer
        constraint restaurante_pk primary key,
    nombre varchar(100) not null,
    descripcion varchar(200),
    telefono varchar(20),
    direccion_texto varchar(200) not null,
    ciudad varchar(60) not null,
    estado varchar(20) not null default 'cerrado'
        constraint estado_restaurante_valido
        check (estado = 'abierto' or estado = 'cerrado'),
    calificacion_promedio numeric(3,2)
        constraint promedio_en_escala
        check (calificacion_promedio >= 1 and calificacion_promedio <= 5),
    fecha_registro date not null
);

create table categoria (
    id_categoria integer
        constraint categoria_pk primary key,
    nombre varchar(50) not null
        constraint nombre_categoria_unico unique
);

create table restaurante_categoria (
    id_restaurante integer not null
        constraint categoria_de_un_restaurante
        references restaurante (id_restaurante) on delete cascade,
    id_categoria integer not null
        constraint restaurante_de_una_categoria
        references categoria (id_categoria) on delete restrict,
    constraint restaurante_categoria_pk primary key (id_restaurante, id_categoria)
);
