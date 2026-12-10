-- 010: reglas de integridad entre tablas.
--
-- Lo que se puede decir con una llave foránea o un unique se declara; lo que depende de otras
-- filas se valida con disparadores que rechazan con raise exception. Las reglas que solo son
-- ciertas al terminar la transacción (persona con rol, total del pedido) usan disparadores de
-- restricción aplazados hasta el commit. Ver docs/ReglasIntegridad.md.
--
-- Va en una sola transacción: si una restricción encuentra filas que la incumplen, no se aplica
-- nada. Los disparadores no revisan las filas que ya existen; para eso está
-- consultas/diagnostico_integridad.sql.

begin;

-- RN27 y 3FN: el cliente del pedido es el dueño de su dirección, así que pedido.id_cliente
-- dependía de id_direccion y no de la clave. Primero se comprueba que todos los pedidos cumplan
-- RN27 con una llave foránea compuesta; si alguno no cumple, la migración se detiene. Luego se
-- quita la columna, y con ella esa llave: el cliente de un pedido se obtiene de su dirección.
alter table direccion
    add constraint direccion_con_su_cliente unique (id_direccion, id_cliente);

alter table pedido
    add constraint pedido_direccion_del_cliente
    foreign key (id_direccion, id_cliente)
    references direccion (id_direccion, id_cliente) on delete restrict;

alter table pedido
    drop column id_cliente;

alter table direccion
    drop constraint direccion_con_su_cliente;

-- Una dirección con pedidos no cambia de dueño: sus pedidos pasarían a otro cliente.
create function validar_dueno_de_direccion() returns trigger as $$
begin
    if new.id_cliente <> old.id_cliente
       and exists (select 1 from pedido where id_direccion = old.id_direccion) then
        raise exception 'RN27: la dirección % tiene pedidos del cliente % y no puede pasar a otro cliente',
            old.id_direccion, old.id_cliente
            using hint = 'Registre la dirección como una nueva del otro cliente.';
    end if;
    return new;
end;
$$ language plpgsql;

create trigger direccion_conserva_su_cliente
    before update on direccion
    for each row execute function validar_dueno_de_direccion();

-- Un pedido solo cambia a otra dirección del mismo cliente: si no, pasaría a otro cliente.
create function validar_cliente_del_pedido() returns trigger as $$
declare
    v_cliente_anterior integer;
    v_cliente_nuevo integer;
begin
    if new.id_direccion <> old.id_direccion then
        select id_cliente into v_cliente_anterior from direccion where id_direccion = old.id_direccion;
        select id_cliente into v_cliente_nuevo from direccion where id_direccion = new.id_direccion;
        if v_cliente_nuevo <> v_cliente_anterior then
            raise exception 'RN27: el pedido % es del cliente % y la dirección % es del cliente %',
                new.id_pedido, v_cliente_anterior, new.id_direccion, v_cliente_nuevo
                using hint = 'El pedido solo puede ir a una dirección de su mismo cliente.';
        end if;
    end if;
    return new;
end;
$$ language plpgsql;

create trigger pedido_conserva_su_cliente
    before update on pedido
    for each row execute function validar_cliente_del_pedido();


-- Una sola dirección principal por cliente.
-- es_principal pasa a valer true o null: el unique admite muchos null por cliente y un solo true.
alter table direccion
    add column principal boolean
    constraint principal_solo_verdadero check (principal = true);

update direccion set principal = true where es_principal = true;

alter table direccion
    drop column es_principal;

alter table direccion
    rename column principal to es_principal;

alter table direccion
    add constraint direccion_principal_unica unique (id_cliente, es_principal);


-- RN09: un pedido solo tiene productos de su mismo restaurante.
create function validar_detalle_del_restaurante() returns trigger as $$
declare
    v_restaurante_pedido integer;
    v_restaurante_producto integer;
begin
    select id_restaurante into v_restaurante_pedido
      from pedido where id_pedido = new.id_pedido;
    select id_restaurante into v_restaurante_producto
      from producto where id_producto = new.id_producto;

    if v_restaurante_pedido <> v_restaurante_producto then
        raise exception 'RN09: el producto % es del restaurante % y el pedido % es del restaurante %',
            new.id_producto, v_restaurante_producto, new.id_pedido, v_restaurante_pedido
            using hint = 'Un pedido solo puede tener productos de su mismo restaurante.';
    end if;
    return new;
end;
$$ language plpgsql;

create trigger detalle_del_restaurante
    before insert or update on detalle_pedido
    for each row execute function validar_detalle_del_restaurante();

create function validar_producto_vendido() returns trigger as $$
begin
    if new.id_restaurante <> old.id_restaurante
       and exists (select 1 from detalle_pedido where id_producto = old.id_producto) then
        raise exception 'RN09: el producto % ya está en pedidos del restaurante % y no puede pasar a otro',
            old.id_producto, old.id_restaurante
            using hint = 'Registre el producto como uno nuevo en el otro restaurante.';
    end if;
    return new;
end;
$$ language plpgsql;

create trigger producto_vendido_no_cambia_restaurante
    before update on producto
    for each row execute function validar_producto_vendido();

create function validar_restaurante_del_pedido() returns trigger as $$
begin
    if new.id_restaurante <> old.id_restaurante
       and exists (select 1
                     from detalle_pedido d
                     join producto p on p.id_producto = d.id_producto
                    where d.id_pedido = new.id_pedido
                      and p.id_restaurante <> new.id_restaurante) then
        raise exception 'RN09: el pedido % tiene productos del restaurante % y no puede pasar al restaurante %',
            new.id_pedido, old.id_restaurante, new.id_restaurante
            using hint = 'Un pedido solo puede tener productos de su mismo restaurante.';
    end if;
    return new;
end;
$$ language plpgsql;

create trigger pedido_conserva_su_restaurante
    before update on pedido
    for each row execute function validar_restaurante_del_pedido();


-- RN12: solo se califica un pedido entregado, y al domiciliario solo si el pedido lo tuvo.
-- El cliente, el restaurante y el domiciliario calificados salen del pedido (007).
create function validar_calificacion() returns trigger as $$
declare
    v_domiciliario integer;
    v_estado varchar(30);
begin
    select id_domiciliario, estado into v_domiciliario, v_estado
      from pedido where id_pedido = new.id_pedido;

    if not found then
        return new;
    end if;
    if v_estado <> 'entregado' then
        raise exception 'RN12: el pedido % está en estado "%" y solo se califica un pedido entregado',
            new.id_pedido, v_estado;
    end if;
    if new.tipo = 'domiciliario' and v_domiciliario is null then
        raise exception 'RN12: el pedido % no tuvo domiciliario que calificar', new.id_pedido;
    end if;
    return new;
end;
$$ language plpgsql;

create trigger calificacion_de_pedido_entregado
    before insert or update on calificacion
    for each row execute function validar_calificacion();

-- Un pedido calificado no cambia lo que se calificó: su estado, su dirección (que dice quién es
-- el cliente), su restaurante ni su domiciliario.
create function validar_pedido_calificado() returns trigger as $$
begin
    if exists (select 1 from calificacion where id_pedido = old.id_pedido)
       and (new.estado <> old.estado
            or new.id_direccion <> old.id_direccion
            or new.id_restaurante <> old.id_restaurante
            or new.id_domiciliario is distinct from old.id_domiciliario) then
        raise exception 'RN12: el pedido % ya fue calificado; no cambian su estado, dirección, restaurante ni domiciliario',
            old.id_pedido;
    end if;
    return new;
end;
$$ language plpgsql;

create trigger pedido_calificado_no_cambia
    before update on pedido
    for each row execute function validar_pedido_calificado();


-- RN25: toda persona es cliente, domiciliario o ambos.
-- La persona se inserta antes que su rol, así que se revisa al hacer commit.
create function comprobar_persona_con_rol(p_id_persona integer) returns void as $$
begin
    if exists (select 1 from persona where id_persona = p_id_persona)
       and not exists (select 1 from cliente where id_cliente = p_id_persona)
       and not exists (select 1 from domiciliario where id_domiciliario = p_id_persona) then
        raise exception 'RN25: la persona % no es cliente ni domiciliario', p_id_persona
            using hint = 'Registre la persona con su rol en la misma transacción.';
    end if;
end;
$$ language plpgsql;

create function revisar_rol_de_persona() returns trigger as $$
begin
    perform comprobar_persona_con_rol(new.id_persona);
    return null;
end;
$$ language plpgsql;

create function revisar_rol_tras_cliente() returns trigger as $$
begin
    perform comprobar_persona_con_rol(old.id_cliente);
    return null;
end;
$$ language plpgsql;

create function revisar_rol_tras_domiciliario() returns trigger as $$
begin
    perform comprobar_persona_con_rol(old.id_domiciliario);
    return null;
end;
$$ language plpgsql;

create constraint trigger persona_con_rol
    after insert or update on persona
    deferrable initially deferred
    for each row execute function revisar_rol_de_persona();

create constraint trigger cliente_deja_persona_con_rol
    after update or delete on cliente
    deferrable initially deferred
    for each row execute function revisar_rol_tras_cliente();

create constraint trigger domiciliario_deja_persona_con_rol
    after update or delete on domiciliario
    deferrable initially deferred
    for each row execute function revisar_rol_tras_domiciliario();


-- RN26: el domiciliario tiene teléfono.
create function validar_telefono_del_domiciliario() returns trigger as $$
declare
    v_telefono varchar(20);
begin
    select telefono into v_telefono from persona where id_persona = new.id_domiciliario;
    if found and (v_telefono is null or btrim(v_telefono) = '') then
        raise exception 'RN26: la persona % no tiene teléfono y no puede ser domiciliario',
            new.id_domiciliario
            using hint = 'Registre primero el teléfono de la persona.';
    end if;
    return new;
end;
$$ language plpgsql;

create trigger domiciliario_con_telefono
    before insert or update on domiciliario
    for each row execute function validar_telefono_del_domiciliario();

create function validar_telefono_de_persona() returns trigger as $$
begin
    if (new.telefono is null or btrim(new.telefono) = '')
       and exists (select 1 from domiciliario where id_domiciliario = new.id_persona) then
        raise exception 'RN26: la persona % es domiciliario y no puede quedar sin teléfono',
            new.id_persona;
    end if;
    return new;
end;
$$ language plpgsql;

create trigger persona_domiciliario_con_telefono
    before update on persona
    for each row execute function validar_telefono_de_persona();


-- Todo pedido tiene al menos un producto y su total es la suma de cantidad por precio unitario.
-- El pedido se inserta antes que su detalle, así que se revisa al hacer commit.
create function comprobar_total_del_pedido(p_id_pedido integer) returns void as $$
declare
    v_total numeric(10,2);
    v_lineas integer;
    v_suma numeric(12,2);
begin
    select total into v_total from pedido where id_pedido = p_id_pedido;
    if not found then
        return;
    end if;

    select count(id_detalle_pedido), coalesce(sum(cantidad * precio_unitario), 0)
      into v_lineas, v_suma
      from detalle_pedido where id_pedido = p_id_pedido;

    if v_lineas = 0 then
        raise exception 'El pedido % no tiene productos', p_id_pedido
            using hint = 'Inserte el pedido y su detalle en la misma transacción.';
    end if;
    if v_total <> v_suma then
        raise exception 'El total del pedido % es % y la suma de su detalle es %',
            p_id_pedido, v_total, v_suma
            using hint = 'El total es la suma de cantidad por precio unitario.';
    end if;
end;
$$ language plpgsql;

create function revisar_total_por_pedido() returns trigger as $$
begin
    perform comprobar_total_del_pedido(new.id_pedido);
    return null;
end;
$$ language plpgsql;

create function revisar_total_por_detalle() returns trigger as $$
begin
    if tg_op = 'DELETE' then
        perform comprobar_total_del_pedido(old.id_pedido);
    else
        perform comprobar_total_del_pedido(new.id_pedido);
        if tg_op = 'UPDATE' and new.id_pedido <> old.id_pedido then
            perform comprobar_total_del_pedido(old.id_pedido);
        end if;
    end if;
    return null;
end;
$$ language plpgsql;

create constraint trigger pedido_con_total_correcto
    after insert or update on pedido
    deferrable initially deferred
    for each row execute function revisar_total_por_pedido();

create constraint trigger detalle_cuadra_total
    after insert or update or delete on detalle_pedido
    deferrable initially deferred
    for each row execute function revisar_total_por_detalle();


-- El promedio del restaurante se recalcula con cada calificación al restaurante de sus pedidos.
-- Sin calificaciones queda en null.
create function recalcular_promedio(p_id_restaurante integer) returns void as $$
declare
    v_cantidad integer;
    v_suma integer;
begin
    select count(c.puntuacion), sum(c.puntuacion) into v_cantidad, v_suma
      from calificacion c
      join pedido pe on pe.id_pedido = c.id_pedido
     where pe.id_restaurante = p_id_restaurante and c.tipo = 'restaurante';

    if v_cantidad = 0 then
        update restaurante set calificacion_promedio = null
         where id_restaurante = p_id_restaurante;
    else
        update restaurante set calificacion_promedio = v_suma * 1.0 / v_cantidad
         where id_restaurante = p_id_restaurante;
    end if;
end;
$$ language plpgsql;

create function actualizar_promedio() returns trigger as $$
declare
    v_restaurante integer;
begin
    if tg_op = 'DELETE' or tg_op = 'UPDATE' then
        select id_restaurante into v_restaurante from pedido where id_pedido = old.id_pedido;
        if found then
            perform recalcular_promedio(v_restaurante);
        end if;
    end if;
    if tg_op = 'INSERT' or tg_op = 'UPDATE' then
        select id_restaurante into v_restaurante from pedido where id_pedido = new.id_pedido;
        perform recalcular_promedio(v_restaurante);
    end if;
    return null;
end;
$$ language plpgsql;

create trigger calificacion_actualiza_promedio
    after insert or update or delete on calificacion
    for each row execute function actualizar_promedio();

-- Al borrar un pedido se borran en cascada sus calificaciones; el promedio de su restaurante se
-- recalcula aquí, porque el disparador de calificacion ya no encuentra el pedido.
create function actualizar_promedio_sin_pedido() returns trigger as $$
begin
    perform recalcular_promedio(old.id_restaurante);
    return null;
end;
$$ language plpgsql;

create trigger pedido_borrado_actualiza_promedio
    after delete on pedido
    for each row execute function actualizar_promedio_sin_pedido();

commit;
