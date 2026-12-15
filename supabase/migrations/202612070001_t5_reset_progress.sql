-- T5 - Reinicio seguro del progreso del jugador autenticado.
-- No elimina el perfil, la configuración ni los mejores tiempos.

begin;

create or replace function public.reset_own_progress()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
begin
  if caller_id is null then
    raise exception 'authentication required';
  end if;

  delete from public.player_progress
  where user_id = caller_id;
end;
$$;

revoke all on function public.reset_own_progress() from public;
grant execute on function public.reset_own_progress() to authenticated;

comment on function public.reset_own_progress() is
  'Elimina el progreso del usuario autenticado sin afectar a su perfil ni a sus mejores tiempos.';

commit;
