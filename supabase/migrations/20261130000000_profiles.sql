-- Reddify: profiles table (backend step 1, Supabase Auth)
--
-- Run once in the Supabase Dashboard: SQL Editor > New query > paste this
-- whole file > Run. Safe to run once on an empty project.
--
-- Every account in auth.users gets one row here with its name and phone.
-- The app logs in with <01XXXXXXXXX>@reddify.app (see
-- lib/data/supabase/auth_email.dart), so the phone is read back from the
-- email and always matches the login.

-- 1. The table -------------------------------------------------------------

create table public.profiles (
  -- Same id as the Supabase Auth user. Deleting the user deletes the row.
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null
    check (char_length(trim(name)) between 1 and 100),
  -- Stored as 01XXXXXXXXX, the same rule as normalizeBangladeshiPhone().
  phone text not null unique
    check (phone ~ '^01[3-9][0-9]{8}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.profiles is
  'One row per Reddify account: display name and mobile number.';

-- 2. Row Level Security ----------------------------------------------------
-- With RLS on, nobody can read or change a row unless a policy allows it.

alter table public.profiles enable row level security;

-- A logged-in user can read only their own row.
create policy "Users can read their own profile"
  on public.profiles
  for select
  to authenticated
  using ((select auth.uid()) = id);

-- A logged-in user can update only their own row.
create policy "Users can update their own profile"
  on public.profiles
  for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- No insert or delete policies: rows are created only by the trigger
-- below and removed only by the cascade from auth.users.

-- Of the columns, users may change only their name. The phone is their
-- login, so it is locked (the Profile screen locks it too).
revoke update on public.profiles from authenticated, anon;
grant update (name) on public.profiles to authenticated;

-- 3. Create the profile on sign-up ----------------------------------------

-- security definer: runs with the owner's rights, so it can insert even
-- though users have no insert policy. The empty search_path makes every
-- name fully qualified, which stops search_path tricks.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Only logins made by the app (<01XXXXXXXXX>@reddify.app) may create a
  -- profile. Raising an exception cancels the whole sign-up.
  if split_part(new.email, '@', 2) is distinct from 'reddify.app' then
    raise exception 'Sign-up must use an @reddify.app login email';
  end if;

  insert into public.profiles (id, name, phone)
  values (
    new.id,
    -- The app sends the name as user metadata on sign-up.
    trim(new.raw_user_meta_data ->> 'name'),
    -- "01712345678@reddify.app" -> "01712345678". If this is not a valid
    -- number, the check on phone fails and so does the sign-up.
    split_part(new.email, '@', 1)
  );
  return new;
end;
$$;

-- Only the trigger should run this function, never a user through the API.
revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 4. Keep updated_at current ----------------------------------------------

create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- 5. Check it worked (optional; run separately after signing up in the app)
--
-- select p.id, p.name, p.phone, u.email
-- from public.profiles p join auth.users u on u.id = p.id;
