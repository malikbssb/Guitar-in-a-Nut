-- The shared database behind Guitar in a Nut: who exists, who is admin, and
-- what every player answered.
--
-- Run this whole file in the Supabase dashboard (SQL editor > New query > Run),
-- once, on a fresh project. Before running it, two project settings have to be
-- changed, or nobody can sign in:
--
--   Authentication > Providers > Email  -> "Confirm email" OFF
--   Authentication > Sign In / Up       -> minimum password length 6
--
-- There is no email in this app, so accounts are a username and a password
-- only. Supabase insists on an email, so the app dresses every username in a
-- private, unreachable one: "Ana" becomes "ana@accounts.guitarinanut.app".
-- Nothing is ever sent there; it is only the key Supabase files the password
-- under.
--
-- Once your own account exists, make it the admin:
--
--   update public.profiles set role = 'admin' where username = 'Ana';
--
-- That statement goes through because the dashboard is not an API request.
-- From inside the app, a role can only be changed by someone who already holds
-- it, so the position cannot be taken or given away.

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text not null,
  role text not null default 'player' check (role in ('player', 'admin')),
  created_at timestamptz not null default now()
);

-- Supabase folds emails to lower case, so the case a player typed cannot ride
-- in on the email. It travels as signup metadata instead, and two players may
-- not claim the same name whatever the case they wrote it in.
create unique index if not exists profiles_username_lower
  on public.profiles (lower(username));

-- One line per finished quiz round. `missed` keeps the prompts answered wrong,
-- so the same trap asked twice reads as one question counted twice.
create table if not exists public.rounds (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  quiz text not null,
  level int not null,
  score int not null check (score >= 0),
  total int not null check (total > 0 and score <= total),
  missed text[] not null default '{}',
  played_at timestamptz not null default now()
);

create index if not exists rounds_user_time
  on public.rounds (user_id, played_at desc);

-- Saved drum machine sets. Deliberately invisible to the admin: the brief is
-- that a teacher sees scores, not other people's beats.
create table if not exists public.drum_slots (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  bars jsonb not null,
  updated_at timestamptz not null default now(),
  unique (user_id, name)
);

-- Nothing in a Supabase table is readable until a policy says otherwise.
alter table public.profiles enable row level security;
alter table public.rounds enable row level security;
alter table public.drum_slots enable row level security;

-- Reads the role table on its own terms. Security definer, because a helper
-- that asked through the very policy it is being used inside would recurse.
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.profiles where id = auth.uid() and role = 'admin'
  );
$$;

-- Supabase writes auth.users when an account is made; this writes the matching
-- public row, taking the username back out of the email it was dressed in.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, username)
  values (new.id, split_part(new.email, '@', 1));
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- An account may fix its own row and nothing else: neither the role, which
-- only an admin moves, nor the name, which is taken for good.
create or replace function public.guard_profile() returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is null then return new; end if;
  if new.role is distinct from old.role and not public.is_admin() then
    raise 'only an admin moves accounts in and out of the admin role';
  end if;
  if new.username is distinct from old.username then
    raise 'a username stays once taken';
  end if;
  return new;
end;
$$;

drop trigger if exists guard_profile on public.profiles;
create trigger guard_profile
  before update on public.profiles
  for each row execute function public.guard_profile();

-- Your own row, and every row for an admin, which is how the class list is
-- built. Nobody reads a password, because none is kept here.
drop policy if exists profile_read on public.profiles;
create policy profile_read on public.profiles for select
  using (id = auth.uid() or public.is_admin());

drop policy if exists profile_write on public.profiles;
create policy profile_write on public.profiles for update
  using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists rounds_read on public.rounds;
create policy rounds_read on public.rounds for select
  using (user_id = auth.uid() or public.is_admin());

drop policy if exists rounds_add on public.rounds;
create policy rounds_add on public.rounds for insert
  with check (user_id = auth.uid());

drop policy if exists rounds_erase on public.rounds;
create policy rounds_erase on public.rounds for delete
  using (user_id = auth.uid());

-- Own rows only, and the admin is not an exception to that rule.
drop policy if exists slots_own on public.drum_slots;
create policy slots_own on public.drum_slots for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Row policies decide which lines a caller sees; table rights decide whether
-- the caller may knock at all. A project created in the dashboard grants
-- neither to the API roles on its own, so without this section a signed-in
-- player gets "permission denied" rather than their own rows.
--
-- The anon role gets nothing on purpose: a visitor who has not made an account
-- has no business reading any table, and the site works fine without it.
grant usage on schema public to anon, authenticated;

grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, delete on public.rounds to authenticated;
grant select, insert, update, delete on public.drum_slots to authenticated;

revoke all on public.profiles from anon;
revoke all on public.rounds from anon;
revoke all on public.drum_slots from anon;
