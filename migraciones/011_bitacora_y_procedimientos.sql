-- 011: bitácora de estados del pedido y procedimientos del negocio.
-- Requiere 010. Ver docs/ProcedimientosYDisparadores.md.

begin;

create table historial_estado_pedido (
    id_pedido integer not null
        constraint historial_de_un_pedido references pedido (id_pedido) on delete cascade,
    numero integer not null,
    estado_anterior varchar(30),
    estado_nuevo varchar(30) not null,
    fecha timestamptz not null default now(),
    constraint historial_estado_pedido_pk primary key (id_pedido, numero)
);

-- Los pedidos que ya existen entran a la bitácora con su estado actual y su fecha.
insert into historial_estado_pedido (id_pedido, numero, estado_anterior, estado_nuevo, fecha)
select id_pedido, 1, null, estado, fecha_pedido
  from pedido;

-- Cada pedido nuevo y cada cambio de estado deja una fila. numero cuenta los cambios del pedido;
-- si dos sesiones cambian el mismo pedido a la vez, la segunda choca con la llave primaria.
create function registrar_cambio_de_estado() returns trigger as $$
declare
    v_numero integer;
begin
    if tg_op = 'INSERT' or new.estado <> old.estado then
        select count(numero) + 1 into v_numero
          from historial_estado_pedido where id_pedido = new.id_pedido;

        if tg_op = 'INSERT' then
            insert into historial_estado_pedido (id_pedido, numero, estado_anterior, estado_nuevo)
            values (new.id_pedido, v_numero, null, new.estado);
        else
            insert into historial_estado_pedido (id_pedido, numero, estado_anterior, estado_nuevo)
            values (new.id_pedido, v_numero, old.estado, new.estado);
        end if;
    end if;
    return null;
end;
$$ language plpgsql;

create trigger pedido_registra_estado
    after insert or update on pedido
    for each row execute function registrar_cambio_de_estado();


-- Asigna un domiciliario disponible a un pedido en preparación.
create procedure asignar_domiciliario(p_id_pedido integer, p_id_domiciliario integer) as $$
declare
    v_estado_pedido varchar(30);
    v_asignado integer;
    v_estado_domiciliario varchar(20);
begin
    select estado, id_domiciliario into v_estado_pedido, v_asignado
      from pedido where id_pedido = p_id_pedido;
    if not found then
        raise exception 'No existe el pedido %', p_id_pedido;
    end if;

    select estado into v_estado_domiciliario
      from domiciliario where id_domiciliario = p_id_domiciliario;
    if not found then
        raise exception 'No existe el domiciliario %', p_id_domiciliario;
    end if;

    if v_estado_pedido <> 'en preparación' then
        raise exception 'El pedido % está en estado "%" y solo se asigna uno en preparación',
            p_id_pedido, v_estado_pedido;
    end if;
    if v_asignado is not null then
        raise exception 'El pedido % ya tiene al domiciliario %', p_id_pedido, v_asignado;
    end if;
    if v_estado_domiciliario <> 'disponible' then
        raise exception 'El domiciliario % no está disponible: está "%"',
            p_id_domiciliario, v_estado_domiciliario;
    end if;

    update pedido
       set id_domiciliario = p_id_domiciliario, estado = 'asignado'
     where id_pedido = p_id_pedido;
    update domiciliario
       set estado = 'en entrega'
     where id_domiciliario = p_id_domiciliario;
end;
$$ language plpgsql;


-- Cancela un pedido que aún no ha salido del restaurante y libera a su domiciliario.
create procedure cancelar_pedido(p_id_pedido integer) as $$
declare
    v_estado varchar(30);
    v_domiciliario integer;
begin
    select estado, id_domiciliario into v_estado, v_domiciliario
      from pedido where id_pedido = p_id_pedido;
    if not found then
        raise exception 'No existe el pedido %', p_id_pedido;
    end if;

    if v_estado not in ('recibido', 'aceptado', 'en preparación', 'asignado') then
        raise exception 'El pedido % está en estado "%" y ya no se puede cancelar',
            p_id_pedido, v_estado
            using hint = 'Solo se cancela un pedido que no ha salido del restaurante.';
    end if;

    update pedido set estado = 'cancelado' where id_pedido = p_id_pedido;
    if v_domiciliario is not null then
        update domiciliario set estado = 'disponible' where id_domiciliario = v_domiciliario;
    end if;
end;
$$ language plpgsql;


-- Registra la calificación del cliente al restaurante de un pedido entregado.
-- El cliente y el restaurante se toman del pedido; el promedio lo recalcula el disparador.
create procedure calificar_restaurante(p_id_calificacion integer, p_id_pedido integer,
                                       p_puntuacion integer, p_comentario varchar(200)) as $$
declare
    v_cliente integer;
    v_restaurante integer;
    v_estado varchar(30);
begin
    select id_cliente, id_restaurante, estado into v_cliente, v_restaurante, v_estado
      from pedido where id_pedido = p_id_pedido;
    if not found then
        raise exception 'No existe el pedido %', p_id_pedido;
    end if;

    if v_estado <> 'entregado' then
        raise exception 'El pedido % está en estado "%" y solo se califica uno entregado',
            p_id_pedido, v_estado;
    end if;
    if exists (select 1 from calificacion
                where id_pedido = p_id_pedido and id_domiciliario is null) then
        raise exception 'El restaurante del pedido % ya fue calificado', p_id_pedido;
    end if;
    if p_puntuacion < 1 or p_puntuacion > 5 then
        raise exception 'La puntuación % no está entre 1 y 5', p_puntuacion;
    end if;

    insert into calificacion (id_calificacion, id_pedido, id_cliente, id_restaurante, puntuacion,
                              comentario, fecha)
    values (p_id_calificacion, p_id_pedido, v_cliente, v_restaurante, p_puntuacion, p_comentario,
            current_date);
end;
$$ language plpgsql;

commit;
