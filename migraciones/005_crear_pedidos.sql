create table pedido (
    id_pedido integer
        constraint pedido_pk primary key,
    id_cliente integer not null
        constraint pedido_de_un_cliente references cliente (id_cliente) on delete restrict,
    id_restaurante integer not null
        constraint pedido_a_un_restaurante
        references restaurante (id_restaurante) on delete restrict,
    id_domiciliario integer
        constraint pedido_con_un_domiciliario
        references domiciliario (id_domiciliario) on delete restrict,
    id_direccion integer not null
        constraint pedido_con_direccion references direccion (id_direccion) on delete restrict,
    estado varchar(30) not null default 'recibido'
        constraint estado_pedido_valido
        check (
            estado = 'recibido'
            or estado = 'aceptado'
            or estado = 'en preparación'
            or estado = 'asignado'
            or estado = 'en camino'
            or estado = 'entregado'
            or estado = 'cancelado'
        ),
    fecha_pedido date not null,
    total numeric(10,2) not null
        constraint total_no_negativo check (total >= 0),
    notas varchar(200)
);

create table detalle_pedido (
    id_detalle_pedido integer
        constraint detalle_pedido_pk primary key,
    id_pedido integer not null
        constraint detalle_de_un_pedido references pedido (id_pedido) on delete cascade,
    id_producto integer not null
        constraint detalle_con_producto references producto (id_producto) on delete restrict,
    cantidad integer not null
        constraint cantidad_positiva check (cantidad > 0),
    precio_unitario numeric(10,2) not null
        constraint precio_unitario_positivo check (precio_unitario > 0)
);
