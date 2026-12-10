create table persona (
    id_persona integer
        constraint persona_pk primary key,
    nombre varchar(60) not null,
    apellido varchar(60) not null,
    telefono varchar(20)
);

create table cliente (
    id_cliente integer
        constraint cliente_pk primary key
        constraint cliente_es_persona references persona (id_persona) on delete restrict,
    correo varchar(120) not null
        constraint correo_cliente_unico unique,
    contrasena_hash varchar(255) not null,
    fecha_registro date not null
);

create table domiciliario (
    id_domiciliario integer
        constraint domiciliario_pk primary key
        constraint domiciliario_es_persona references persona (id_persona) on delete restrict,
    vehiculo varchar(20) not null
        constraint vehiculo_valido
        check (vehiculo = 'moto' or vehiculo = 'bicicleta' or vehiculo = 'carro'),
    estado varchar(20) not null default 'disponible'
        constraint estado_domiciliario_valido
        check (estado = 'disponible' or estado = 'en entrega' or estado = 'inactivo'),
    fecha_registro date not null
);
