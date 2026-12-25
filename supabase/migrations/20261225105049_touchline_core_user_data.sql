create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.favorite_competitions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  competition_code text not null,
  created_at timestamptz not null default now(),
  constraint favorite_competitions_user_code_key unique (user_id, competition_code),
  constraint favorite_competitions_code_not_blank check (length(trim(competition_code)) > 0)
);

create table if not exists public.favorite_teams (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  team_id bigint not null,
  team_name text not null,
  short_name text,
  crest_url text,
  country text,
  created_at timestamptz not null default now(),
  constraint favorite_teams_user_team_key unique (user_id, team_id),
  constraint favorite_teams_name_not_blank check (length(trim(team_name)) > 0)
);

create index if not exists favorite_competitions_user_id_idx
  on public.favorite_competitions(user_id);
create index if not exists favorite_teams_user_id_idx
  on public.favorite_teams(user_id);

alter table public.profiles enable row level security;
alter table public.favorite_competitions enable row level security;
alter table public.favorite_teams enable row level security;

drop policy if exists "Users can view own profile" on public.profiles;
create policy "Users can view own profile"
  on public.profiles for select to authenticated
  using ((select auth.uid()) = id);

drop policy if exists "Users can insert own profile" on public.profiles;
create policy "Users can insert own profile"
  on public.profiles for insert to authenticated
  with check ((select auth.uid()) = id);

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

drop policy if exists "Users can view own favorite competitions" on public.favorite_competitions;
create policy "Users can view own favorite competitions"
  on public.favorite_competitions for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can add own favorite competitions" on public.favorite_competitions;
create policy "Users can add own favorite competitions"
  on public.favorite_competitions for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can remove own favorite competitions" on public.favorite_competitions;
create policy "Users can remove own favorite competitions"
  on public.favorite_competitions for delete to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can view own favorite teams" on public.favorite_teams;
create policy "Users can view own favorite teams"
  on public.favorite_teams for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can add own favorite teams" on public.favorite_teams;
create policy "Users can add own favorite teams"
  on public.favorite_teams for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own favorite teams" on public.favorite_teams;
create policy "Users can update own favorite teams"
  on public.favorite_teams for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can remove own favorite teams" on public.favorite_teams;
create policy "Users can remove own favorite teams"
  on public.favorite_teams for delete to authenticated
  using ((select auth.uid()) = user_id);

grant select, insert, update on public.profiles to authenticated;
grant select, insert, delete on public.favorite_competitions to authenticated;
grant select, insert, update, delete on public.favorite_teams to authenticated;
