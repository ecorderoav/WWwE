-- Unifica las reglas del nombre de usuario con las pantallas de registro y perfil.
-- Los nombres no válidos o repetidos deben cancelar el registro en vez de crear
-- silenciosamente un alias diferente al que ha elegido el jugador.

alter table public.players
  drop constraint if exists players_username_length;

alter table public.players
  add constraint players_username_length
  check (char_length(username) between 3 and 16);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  requested_username text;
  requested_birth_date date;
begin
  requested_username := nullif(trim(new.raw_user_meta_data ->> 'nombre_usuario'), '');
  if requested_username is null
     or char_length(requested_username) not between 3 and 16
     or requested_username !~ '^[A-Za-z0-9_]+$' then
    raise exception 'invalid username';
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
exception when unique_violation then
  raise exception 'username already exists';
end;
$$;
