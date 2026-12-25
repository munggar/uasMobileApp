create schema if not exists private;

create or replace function private.handle_new_touchline_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, display_name)
  values (
    new.id,
    new.email,
    nullif(trim(new.raw_user_meta_data ->> 'display_name'), '')
  )
  on conflict (id) do update
    set email = excluded.email,
        display_name = coalesce(
          excluded.display_name,
          public.profiles.display_name
        ),
        updated_at = now();

  return new;
end;
$$;

revoke all on function private.handle_new_touchline_user() from public;

drop trigger if exists on_auth_user_created_touchline on auth.users;
create trigger on_auth_user_created_touchline
after insert or update of email, raw_user_meta_data on auth.users
for each row execute function private.handle_new_touchline_user();
