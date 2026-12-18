-- T5: si el nombre de usuario ya está en uso, el registro falla y el juego avisa
-- («el nombre de usuario ya existe»), en lugar de asignar en silencio un nombre «jugador_…».
-- Es la misma función de la migración inicial sin el bloque «exception when unique_violation».
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  requested_username text;
  requested_birth_date date;
begin
  requested_username := nullif(trim(new.raw_user_meta_data ->> 'nombre_usuario'), '');
  if requested_username is null
     or char_length(requested_username) not between 3 and 24
     or requested_username !~ '^[A-Za-z0-9_]+$' then
    requested_username := 'jugador_' || substr(new.id::text, 1, 8);
  end if;

  begin
    requested_birth_date := (new.raw_user_meta_data ->> 'fecha_nacimiento')::date;
  exception when others then
    raise exception 'fecha_nacimiento is required in YYYY-MM-DD format';
  end;
  if requested_birth_date is null then
    raise exception 'fecha_nacimiento is required in YYYY-MM-DD format';
  end if;

  insert into public.players (user_id, username, date_of_birth)
  values (new.id, requested_username, requested_birth_date);
  insert into public.player_settings (user_id) values (new.id);
  return new;
end;
$$;
