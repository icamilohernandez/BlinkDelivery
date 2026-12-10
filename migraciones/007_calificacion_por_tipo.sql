-- 007: un pedido admite una calificación a su restaurante (id_domiciliario en null) y otra al
-- domiciliario que lo entregó.

alter table calificacion
    add column id_domiciliario integer
    constraint calificacion_a_un_domiciliario
    references domiciliario (id_domiciliario) on delete restrict;

alter table calificacion
    drop constraint calificacion_por_pedido_unica;

alter table calificacion
    add constraint calificacion_domiciliario_unica unique (id_pedido, id_domiciliario);

-- El unique no compara los null, así que la única calificación al restaurante la revisa un
-- disparador.
create function validar_calificacion_restaurante_unica() returns trigger as $$
begin
    if new.id_domiciliario is null and exists (
        select 1 from calificacion
         where id_pedido = new.id_pedido
           and id_domiciliario is null
           and id_calificacion <> new.id_calificacion
    ) then
        raise exception 'calificacion_restaurante_unica: el pedido % ya tiene calificación al restaurante',
            new.id_pedido;
    end if;
    return new;
end;
$$ language plpgsql;

create trigger calificacion_restaurante_unica
    before insert or update on calificacion
    for each row execute function validar_calificacion_restaurante_unica();
