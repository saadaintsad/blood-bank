-- Reddify: the hospital list and a hospital on each blood request
--
-- Run once in the Supabase Dashboard: SQL Editor > New query > paste this
-- whole file > Run. Needs the earlier migrations to have run first. Then
-- run 20261208000001_hospitals_seed.sql, which fills the list.
--
-- What this adds:
--   * hospitals: our own list (no Google Places), seeded from OpenStreetMap
--     by tool/fetch_hospitals.py. Anyone can read it, even before logging
--     in. Nobody can change it from the app: there are no write rights
--     or policies, so only the Dashboard (postgres / service_role) can.
--   * blood_requests.hospital_id (optional): set when the seeker picked a
--     hospital from the list, null for "Other (type the name)". The
--     hospital text column stays as it is and is always filled in.
--
-- Hospital data (c) OpenStreetMap contributors, ODbL
-- (https://www.openstreetmap.org/copyright). The app shows this under
-- the hospital picker on Post Request.

-- 1. Hospitals ---------------------------------------------------------------

create table public.hospitals (
  id uuid primary key default gen_random_uuid(),
  -- Where the row came from, e.g. 'way/123456'. Lets the seed run again
  -- without making duplicates.
  osm_id text unique check (osm_id ~ '^(node|way|relation)/[0-9]+$'),
  -- Same limit as blood_requests.hospital, so a picked name always fits.
  name text not null check (char_length(trim(name)) between 1 and 200),
  -- A neighbourhood such as 'Dhanmondi', when OSM has one.
  area text check (area is null or char_length(trim(area)) between 1 and 100),
  district text not null check (char_length(trim(district)) between 1 and 50),
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null
    check (longitude between -180 and 180),
  created_at timestamptz not null default now()
);

comment on table public.hospitals is
  'Hospital list (OpenStreetMap). Readable by everyone; changed only from '
  'the Dashboard.';

-- Post Request asks for one district's hospitals, sorted by name.
create index hospitals_district_name_idx
  on public.hospitals (district, name);

alter table public.hospitals enable row level security;

create policy "Everyone can read hospitals"
  on public.hospitals
  for select
  to anon, authenticated
  using (true);

-- No insert, update or delete policy, and no rights to do them either.
revoke all on public.hospitals from anon, authenticated;
grant select on public.hospitals to anon, authenticated;

-- 2. A hospital on each request ----------------------------------------------

alter table public.blood_requests
  add column hospital_id uuid
    references public.hospitals (id) on delete set null;

create index blood_requests_hospital_id_idx
  on public.blood_requests (hospital_id);

-- Column rights (see 20261202000000_requests.sql): users can read the id
-- and send it when posting. It can't be changed afterwards.
grant select (hospital_id) on public.blood_requests to authenticated;
grant insert (hospital_id) on public.blood_requests to authenticated;

-- A picked hospital must be in the request's district, and the stored
-- name always comes from the list, so the text and the id never disagree.
-- P0001 errors carry a message the app shows as it is.
create function public.check_request_hospital()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  picked public.hospitals;
begin
  if new.hospital_id is null then
    return new; -- "Other": the typed name, checked as before.
  end if;

  select * into picked from public.hospitals h where h.id = new.hospital_id;
  if not found then
    raise exception 'That hospital is no longer on the list. Choose it again.'
      using errcode = 'P0001';
  end if;
  if picked.district <> new.district then
    raise exception 'That hospital is not in the chosen district.'
      using errcode = 'P0001';
  end if;

  new.hospital := picked.name;
  return new;
end;
$$;

revoke execute on function public.check_request_hospital()
  from public, anon, authenticated;

create trigger blood_requests_check_hospital
  before insert on public.blood_requests
  for each row execute function public.check_request_hospital();

-- 3. Check it worked (optional; run separately) ------------------------------
--
-- After the seed:
-- select district, count(*) from public.hospitals group by district;
--
-- Anyone can read, nobody can write (the insert should fail: permission
-- denied):
-- begin;
--   set local role anon;
--   select name, area from public.hospitals order by name limit 5;
--   insert into public.hospitals (name, district, latitude, longitude)
--   values ('Test', 'Dhaka', 23.7, 90.4);
-- rollback;
--
-- A hospital from another district is refused, and a picked hospital's
-- name replaces the typed one. Replace <seeker-id> with an id from:
-- select id, name, phone from public.profiles;
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<seeker-id>","role":"authenticated"}', true);
--   insert into public.blood_requests (owner_id, patient_name, blood_group,
--     units_needed, hospital, hospital_id, district, required_date,
--     contact_phone)
--   values ('<seeker-id>', 'Test', 'B+', 1, 'typed name',
--     (select id from public.hospitals limit 1), 'Khulna',
--     public.today_in_dhaka(), '01700000003');
--   -- "That hospital is not in the chosen district."
--   -- With district 'Dhaka' it works, and hospital is the list's name:
--   -- select hospital, hospital_id from public.blood_requests
--   --   order by created_at desc limit 1;
-- rollback;
