-- Reddify: donor profiles and donation history (backend step 2)
--
-- Run once in the Supabase Dashboard: SQL Editor > New query > paste this
-- whole file > Run. Needs 20261130000000_profiles.sql to have run first.
--
-- What is private and how it stays private:
--   * donor_profiles and donations can be read only by their owner (RLS).
--   * Other users find donors only through search_donors(), which returns
--     name, blood group, district, area, gender and today's status. Never
--     the date of birth, extra location details, phone or donation dates.
--
-- Status: Red (Not available) is the donor's own choice, so it is stored
-- (is_available = false). Green and Yellow are never stored: they are
-- worked out from the last donation date and gender each time someone
-- reads them, so Yellow turns Green by itself with no scheduled job.
--
-- "Today" is always the date in Bangladesh (Asia/Dhaka), whatever time
-- zone the database server runs in.

-- 1. Settings ----------------------------------------------------------------
-- The age range and waiting periods (docs/requirements.md). Exactly one
-- row; change the numbers in the Table Editor. The app has the same
-- numbers in lib/utils/eligibility.dart: change both together.

create table public.app_settings (
  -- Always true, so the table can hold only one row.
  id boolean primary key default true check (id),
  min_donor_age integer not null check (min_donor_age > 0),
  max_donor_age integer not null check (max_donor_age >= min_donor_age),
  male_waiting_days integer not null check (male_waiting_days > 0),
  other_waiting_days integer not null check (other_waiting_days > 0)
);

comment on table public.app_settings is
  'One row of rule numbers: donor age range and days between donations.';

insert into public.app_settings
  (min_donor_age, max_donor_age, male_waiting_days, other_waiting_days)
values (18, 60, 84, 112);

alter table public.app_settings enable row level security;

create policy "Logged-in users can read the settings"
  on public.app_settings
  for select
  to authenticated
  using (true);

-- 2. Blood group compatibility ------------------------------------------------
-- Which donor groups can give to which patient group (the table in
-- docs/requirements.md). Search uses it now; requests and alerts later.

create table public.blood_compatibility (
  patient_group text not null,
  donor_group text not null,
  primary key (patient_group, donor_group)
);

comment on table public.blood_compatibility is
  'Red-cell compatibility: donor_group can give to patient_group.';

insert into public.blood_compatibility (patient_group, donor_group) values
  ('O-', 'O-'),
  ('O+', 'O+'), ('O+', 'O-'),
  ('A-', 'A-'), ('A-', 'O-'),
  ('A+', 'A+'), ('A+', 'A-'), ('A+', 'O+'), ('A+', 'O-'),
  ('B-', 'B-'), ('B-', 'O-'),
  ('B+', 'B+'), ('B+', 'B-'), ('B+', 'O+'), ('B+', 'O-'),
  ('AB-', 'AB-'), ('AB-', 'A-'), ('AB-', 'B-'), ('AB-', 'O-'),
  ('AB+', 'AB+'), ('AB+', 'AB-'), ('AB+', 'A+'), ('AB+', 'A-'),
  ('AB+', 'B+'), ('AB+', 'B-'), ('AB+', 'O+'), ('AB+', 'O-');

alter table public.blood_compatibility enable row level security;

create policy "Logged-in users can read blood compatibility"
  on public.blood_compatibility
  for select
  to authenticated
  using (true);

-- 3. Helper functions (pure rules, no access to private rows) -----------------

-- Today's date in Bangladesh.
create function public.today_in_dhaka()
returns date
language sql
stable
set search_path = ''
as $$
  select (now() at time zone 'Asia/Dhaka')::date;
$$;

-- Age in whole years on p_today. The same rule as ageOn() in
-- lib/utils/eligibility.dart: the age goes up on the birthday itself, and
-- someone born on 29 February has their birthday on 1 March in other years.
create function public.age_on(p_birth date, p_today date)
returns integer
language sql
immutable
set search_path = ''
as $$
  select extract(year from p_today)::integer
       - extract(year from p_birth)::integer
       -- Not had this year's birthday yet: one year younger.
       - case
           when (extract(month from p_today), extract(day from p_today))
             >= (extract(month from p_birth), extract(day from p_birth))
           then 0
           else 1
         end;
$$;

-- Days a donor of this gender waits between donations.
create function public.waiting_days(p_gender text)
returns integer
language sql
stable
set search_path = ''
as $$
  select case when p_gender = 'male' then s.male_waiting_days
              else s.other_waiting_days end
  from public.app_settings s;
$$;

-- Days left until the donor can give again; 0 if they already can or
-- never donated. Same as daysUntilEligible() in the app.
create function public.days_until_available(
  p_last_donation date,
  p_gender text
)
returns integer
language sql
stable
set search_path = ''
as $$
  select case
    when p_last_donation is null then 0
    -- date + integer is a date; date - date is a number of days.
    else greatest(
      0,
      (p_last_donation + public.waiting_days(p_gender))
        - public.today_in_dhaka()
    )
  end;
$$;

-- Today's status: 'not_available' (Red, the donor's choice),
-- 'recently_donated' (Yellow, waiting period running) or 'available'
-- (Green). Same as currentStatus() in the app.
create function public.donor_status(
  p_is_available boolean,
  p_last_donation date,
  p_gender text
)
returns text
language sql
stable
set search_path = ''
as $$
  select case
    when not p_is_available then 'not_available'
    when public.days_until_available(p_last_donation, p_gender) > 0
      then 'recently_donated'
    else 'available'
  end;
$$;

-- Nobody needs these through the API without logging in.
revoke execute on function public.today_in_dhaka() from public, anon;
revoke execute on function public.age_on(date, date) from public, anon;
revoke execute on function public.waiting_days(text) from public, anon;
revoke execute on function public.days_until_available(date, text)
  from public, anon;
revoke execute on function public.donor_status(boolean, date, text)
  from public, anon;
grant execute on function public.today_in_dhaka() to authenticated;
grant execute on function public.age_on(date, date) to authenticated;
grant execute on function public.waiting_days(text) to authenticated;
grant execute on function public.days_until_available(date, text)
  to authenticated;
grant execute on function public.donor_status(boolean, date, text)
  to authenticated;

-- 4. Donor profiles -------------------------------------------------------

create table public.donor_profiles (
  -- The account this donor profile belongs to (one per account).
  user_id uuid primary key references public.profiles (id) on delete cascade,
  blood_group text not null
    check (blood_group in ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')),
  -- Sets the waiting period between donations.
  gender text not null check (gender in ('male', 'female', 'other')),
  -- Private. Checked against the age range when the donor registers.
  date_of_birth date not null,
  district text not null check (char_length(trim(district)) between 1 and 50),
  area text not null check (char_length(trim(area)) between 1 and 100),
  -- Private and optional.
  extra_location_details text
    check (extra_location_details is null
           or char_length(extra_location_details) <= 300),
  receive_alerts boolean not null default true,
  -- false = Red (Not available), set by the donor.
  is_available boolean not null default true,
  -- Private. Null = never donated. Set by the donor only at registration;
  -- after that only the donations trigger (section 6) moves it forward.
  last_donation_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.donor_profiles is
  'Donor details of an account. Owner-only; others use search_donors().';

alter table public.donor_profiles enable row level security;

create policy "Donors can read their own donor profile"
  on public.donor_profiles
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can create their own donor profile"
  on public.donor_profiles
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Donors can update their own donor profile"
  on public.donor_profiles
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- No delete policy: the row goes only when the account is deleted.

-- Column rights. On sign-up the donor fills in the registration fields;
-- is_available always starts true. Afterwards they may change only their
-- location, alerts and availability. Blood group, gender and date of birth
-- are locked (the Profile screen locks them too), and last_donation_date
-- moves only by adding donations.
revoke insert, update on public.donor_profiles from anon, authenticated;
grant insert (
  user_id, blood_group, gender, date_of_birth, district, area,
  extra_location_details, receive_alerts, last_donation_date
) on public.donor_profiles to authenticated;
grant update (
  district, area, extra_location_details, receive_alerts, is_available
) on public.donor_profiles to authenticated;

-- Registration rules, checked by the database so they hold even if the
-- app is changed. P0001 errors carry a message the app shows as it is.
create function public.check_new_donor_profile()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  today date := public.today_in_dhaka();
  settings public.app_settings;
  age integer;
begin
  select * into settings from public.app_settings;

  if new.date_of_birth > today then
    raise exception 'Your date of birth can''t be in the future.'
      using errcode = 'P0001';
  end if;

  age := public.age_on(new.date_of_birth, today);
  if age < settings.min_donor_age or age > settings.max_donor_age then
    raise exception 'Donors must be % to % years old.',
      settings.min_donor_age, settings.max_donor_age
      using errcode = 'P0001';
  end if;

  if new.last_donation_date > today then
    raise exception 'Your last donation date can''t be in the future.'
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

revoke execute on function public.check_new_donor_profile()
  from public, anon, authenticated;

create trigger donor_profiles_check_new
  before insert on public.donor_profiles
  for each row execute function public.check_new_donor_profile();

-- Keep updated_at current (function from the profiles migration).
create trigger donor_profiles_set_updated_at
  before update on public.donor_profiles
  for each row execute function public.set_updated_at();

-- 5. Donations ------------------------------------------------------------

create table public.donations (
  id uuid primary key default gen_random_uuid(),
  donor_id uuid not null
    references public.donor_profiles (user_id) on delete cascade,
  -- The day of the donation (no time). Never in the future.
  donated_on date not null,
  -- registration: the last donation date given at registration.
  -- interest: a "Yes" to "Did you donate?" after I'm Interested.
  -- manual: added with Add donation.
  source text not null check (source in ('registration', 'interest', 'manual')),
  place text check (place is null or char_length(place) <= 200),
  note text check (note is null or char_length(note) <= 200),
  created_at timestamptz not null default now()
  -- request_id (the blood request a donation was for) comes with the
  -- requests step, as a real link to the requests table.
);

comment on table public.donations is
  'Each donor''s donation history. Owner-only.';

create index donations_donor_id_idx on public.donations (donor_id);

alter table public.donations enable row level security;

create policy "Donors can read their own donations"
  on public.donations
  for select
  to authenticated
  using ((select auth.uid()) = donor_id);

-- Donors add their own donations. 'registration' entries come only from
-- the trigger in section 6. ('interest' is allowed from the app until the
-- requests step moves the "Did you donate?" answer to the server.)
create policy "Donors can add their own donations"
  on public.donations
  for insert
  to authenticated
  with check (
    (select auth.uid()) = donor_id
    and source in ('manual', 'interest')
  );

-- No update or delete policies: history entries are permanent.
revoke insert, update, delete on public.donations from anon, authenticated;
grant insert (donor_id, donated_on, source, place, note)
  on public.donations to authenticated;

create function public.check_new_donation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.donated_on > public.today_in_dhaka() then
    raise exception 'The date can''t be in the future.'
      using errcode = 'P0001';
  end if;
  return new;
end;
$$;

revoke execute on function public.check_new_donation()
  from public, anon, authenticated;

create trigger donations_check_new
  before insert on public.donations
  for each row execute function public.check_new_donation();

-- 6. Keep profile and history in step -------------------------------------

-- A last donation date given at registration becomes the first entry in
-- the history. security definer: users may not insert 'registration'
-- rows themselves, so this runs with the owner's rights.
create function public.add_registration_donation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.last_donation_date is not null then
    insert into public.donations (donor_id, donated_on, source)
    values (new.user_id, new.last_donation_date, 'registration');
  end if;
  return new;
end;
$$;

revoke execute on function public.add_registration_donation()
  from public, anon, authenticated;

create trigger donor_profiles_add_registration_donation
  after insert on public.donor_profiles
  for each row execute function public.add_registration_donation();

-- Every new donation moves last_donation_date forward (never back: an
-- older entry added later changes nothing). is_available is untouched,
-- so a donor who chose Red stays Red. security definer: users may not
-- update last_donation_date themselves.
create function public.apply_donation_to_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.donor_profiles
  set last_donation_date = new.donated_on
  where user_id = new.donor_id
    and (last_donation_date is null or last_donation_date < new.donated_on);
  return new;
end;
$$;

revoke execute on function public.apply_donation_to_profile()
  from public, anon, authenticated;

create trigger donations_apply_to_profile
  after insert on public.donations
  for each row execute function public.apply_donation_to_profile();

-- 7. Donor search (Find Blood) --------------------------------------------
-- Other users can't read donor_profiles or profiles. This function reads
-- them with the owner's rights (security definer) and returns only the
-- fields every logged-in user may see. Donors whose group can give to
-- p_blood_group are included; Red donors and the viewer are left out.
-- The app sorts the results (lib/utils/donor_search.dart).
--
-- Note: "Available in X days" is public by design (docs/requirements.md),
-- so a Yellow donor's most recent donation date can be worked out from
-- it. The rest of their history stays private.
create function public.search_donors(
  p_blood_group text,
  p_district text default null,
  p_name text default null,
  p_only_available boolean default false
)
returns table (
  donor_id uuid,
  name text,
  blood_group text,
  district text,
  area text,
  gender text,
  status text,
  days_until_available integer,
  is_exact_match boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    d.user_id,
    p.name,
    d.blood_group,
    d.district,
    d.area,
    d.gender,
    s.status,
    public.days_until_available(d.last_donation_date, d.gender),
    d.blood_group = p_blood_group
  from public.donor_profiles d
  join public.profiles p on p.id = d.user_id
  join public.blood_compatibility c
    on c.donor_group = d.blood_group and c.patient_group = p_blood_group
  cross join lateral (
    select public.donor_status(d.is_available, d.last_donation_date, d.gender)
      as status
  ) s
  -- Logged-in users only (anon can't call it anyway, see below).
  where (select auth.uid()) is not null
    and d.user_id <> (select auth.uid())
    and s.status <> 'not_available'
    and (not p_only_available or s.status = 'available')
    and (p_district is null or d.district = p_district)
    -- Plain text match: % and _ typed by users are not wildcards here.
    and (coalesce(trim(p_name), '') = ''
         or position(lower(trim(p_name)) in lower(p.name)) > 0);
$$;

revoke execute on function public.search_donors(text, text, text, boolean)
  from public, anon;
grant execute on function public.search_donors(text, text, text, boolean)
  to authenticated;

-- 8. Check it worked (optional; run separately) ---------------------------
--
-- select * from public.app_settings;
-- select count(*) from public.blood_compatibility;   -- 27
-- select public.age_on('2008-12-01', '2026-11-30');   -- 17
--
-- After registering donors in the app:
-- select d.*, public.donor_status(d.is_available, d.last_donation_date, d.gender)
-- from public.donor_profiles d;
-- select * from public.donations order by created_at;
