-- Función de apoyo de las pruebas: falla con el mensaje dado si la condición no se cumple.
create function comprobar(p_condicion boolean, p_mensaje varchar) returns void as $$
begin
    if p_condicion is distinct from true then
        raise exception 'COMPROBACION: %', p_mensaje;
    end if;
end;
$$ language plpgsql;
