create table direccion (
    id_direccion integer
        constraint direccion_pk primary key,
    id_cliente integer not null
        constraint direccion_de_un_cliente references cliente (id_cliente) on delete cascade,
    alias varchar(40),
    direccion_texto varchar(200) not null,
    ciudad varchar(60) not null,
    referencia varchar(150),
    es_principal boolean not null default false
);
