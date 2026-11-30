-- Reddify: blood requests, phone numbers and emergency alerts
-- (backend step 3)
--
-- Run once in the Supabase Dashboard: SQL Editor > New query > paste this
-- whole file > Run. Needs 20261130000000_profiles.sql and
-- 20261201000000_donors.sql to have run first.
--
-- What is private and how it stays private:
--   * Any logged-in user can read requests, but not their contact_phone
--     column (column rights, section 3). Donors get it from
--     get_seeker_phone(), and only while the request is live.
--   * Donor phone numbers stay in profiles (owner-only). A user gets one
--     from get_donor_phone(), and only while they have a live request
--     the donor's blood group can give to, and the donor is Green or
--     Yellow.
--   * Only the owner can close a request, and only as Fulfilled or
--     Cancelled.
--
-- Expiry: a request closes by itself 48 hours after the end of its
-- required day (Dhaka time). Nothing is stored for that: "live" is
-- worked out each time it is read (request_is_live), so no scheduled
-- job is needed.

-- 1. More settings -----------------------------------------------------------
-- The app has the same numbers in lib/utils/request_rules.dart and
-- lib/utils/emergency_rules.dart: change both together.

alter table public.app_settings
  add column max_live_requests integer not null default 3
    check (max_live_requests > 0),
  add column max_request_days_ahead integer not null default 30
    check (max_request_days_ahead >= 0),
  add column emergency_cooldown_days integer not null default 15
    check (emergency_cooldown_days > 0);

-- 2. Expiry helpers ----------------------------------------------------------

-- The moment a request with this required date closes by itself: 00:00
-- Dhaka time three days after the required date, i.e. 48 hours after the
-- end of that day. Same as expiresAt() in lib/utils/request_rules.dart.
create function public.request_expires_at(p_required_date date)
returns timestamptz
language sql
stable
set search_path = ''
as $$
  -- date + 3 is a date; ::timestamp makes it midnight; "at time zone"
  -- reads that midnight as Dhaka time.
  select (p_required_date + 3)::timestamp at time zone 'Asia/Dhaka';
$$;

-- True while a request is Open: not closed by its owner, not expired.
-- Same as isLive() in the app.
create function public.request_is_live(p_status text, p_required_date date)
returns boolean
language sql
stable
set search_path = ''
as $$
  select p_status = 'open'
     and now() < public.request_expires_at(p_required_date);
$$;

revoke execute on function public.request_expires_at(date) from public, anon;
revoke execute on function public.request_is_live(text, date)
  from public, anon;
grant execute on function public.request_expires_at(date) to authenticated;
grant execute on function public.request_is_live(text, date)
  to authenticated;

-- 3. Blood requests ----------------------------------------------------------

create table public.blood_requests (
  id uuid primary key default gen_random_uuid(),
  -- Who posted it. Only they can close it.
  owner_id uuid not null references public.profiles (id) on delete cascade,
  patient_name text not null
    check (char_length(trim(patient_name)) between 1 and 100),
  -- The patient's group.
  blood_group text not null
    check (blood_group in ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')),
  units_needed integer not null check (units_needed between 1 and 10),
  hospital text not null check (char_length(trim(hospital)) between 1 and 200),
  district text not null check (char_length(trim(district)) between 1 and 50),
  -- The day the blood is needed. Checked against today by the trigger.
  required_date date not null,
  -- Private: never readable directly (see the column rights below).
  contact_phone text not null check (contact_phone ~ '^01[3-9][0-9]{8}$'),
  notes text check (notes is null or char_length(notes) <= 200),
  -- 'expired' is never stored; see request_is_live().
  status text not null default 'open'
    check (status in ('open', 'fulfilled', 'cancelled')),
  -- When the owner marked it Fulfilled or Cancelled.
  closed_at timestamptz,
  created_at timestamptz not null default now()
);

comment on table public.blood_requests is
  'Blood requests. Readable by logged-in users except contact_phone.';

create index blood_requests_owner_id_idx on public.blood_requests (owner_id);
create index blood_requests_district_status_idx
  on public.blood_requests (district, status);

alter table public.blood_requests enable row level security;

create policy "Logged-in users can read requests"
  on public.blood_requests
  for select
  to authenticated
  using (true);

create policy "Users can post their own requests"
  on public.blood_requests
  for insert
  to authenticated
  with check ((select auth.uid()) = owner_id);

create policy "Owners can close their own requests"
  on public.blood_requests
  for update
  to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

-- No delete policy: requests stay for the owner's history.

-- Column rights. RLS chooses rows; these choose columns. Every column
-- except contact_phone can be read. On posting, the user sends the form
-- fields (status starts as 'open'); afterwards only status can change,
-- and the trigger below allows only open -> fulfilled / cancelled.
revoke all on public.blood_requests from anon, authenticated;
grant select (
  id, owner_id, patient_name, blood_group, units_needed, hospital,
  district, required_date, notes, status, closed_at, created_at
) on public.blood_requests to authenticated;
grant insert (
  owner_id, patient_name, blood_group, units_needed, hospital, district,
  required_date, contact_phone, notes
) on public.blood_requests to authenticated;
grant update (status) on public.blood_requests to authenticated;

-- Posting rules (docs/requirements.md, "Blood requests"). P0001 errors
-- carry a message the app shows as it is.
create function public.check_new_request()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  today date := public.today_in_dhaka();
  settings public.app_settings;
  live_count integer;
begin
  select * into settings from public.app_settings;

  if new.required_date < today then
    raise exception 'The required date can''t be in the past'
      using errcode = 'P0001';
  end if;
  if new.required_date > today + settings.max_request_days_ahead then
    raise exception 'The required date can be at most % days ahead',
      settings.max_request_days_ahead
      using errcode = 'P0001';
  end if;

  -- Two posts sent at the same moment could both count 2 and both pass.
  -- This lock makes the second one wait until the first has finished,
  -- so it counts 3. It is released when the transaction ends.
  perform pg_advisory_xact_lock(hashtextextended(new.owner_id::text, 0));

  select count(*) into live_count
  from public.blood_requests r
  where r.owner_id = new.owner_id
    and public.request_is_live(r.status, r.required_date);

  if live_count >= settings.max_live_requests then
    -- Word for word openRequestLimitMessage in request_rules.dart: the
    -- Post Request screen compares the text.
    -- (One long line: RAISE needs its message as a single text.)
    raise exception 'You already have % open requests. Mark one Fulfilled or Cancel it before posting another.',
      settings.max_live_requests
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

revoke execute on function public.check_new_request()
  from public, anon, authenticated;

create trigger blood_requests_check_new
  before insert on public.blood_requests
  for each row execute function public.check_new_request();

-- Closing rules: only a live request, and only to Fulfilled or Cancelled.
create function public.check_request_close()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not public.request_is_live(old.status, old.required_date) then
    raise exception 'This request is already closed.'
      using errcode = 'P0001';
  end if;
  if new.status not in ('fulfilled', 'cancelled') then
    raise exception 'A request can only be closed as Fulfilled or Cancelled.'
      using errcode = 'P0001';
  end if;
  new.closed_at := now();
  return new;
end;
$$;

revoke execute on function public.check_request_close()
  from public, anon, authenticated;

create trigger blood_requests_check_close
  before update on public.blood_requests
  for each row execute function public.check_request_close();

-- 4. Phone numbers -----------------------------------------------------------
-- Both run with the owner's rights (security definer) because users can't
-- read contact_phone or other people's profiles. Each returns null when
-- the caller may not see the number, so the app just shows nothing.

-- The seeker's contact number, for donors only, while the request is live.
create function public.get_seeker_phone(p_request_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select r.contact_phone
  from public.blood_requests r
  where r.id = p_request_id
    and public.request_is_live(r.status, r.required_date)
    and exists (
      select 1 from public.donor_profiles d
      where d.user_id = (select auth.uid())
    );
$$;

-- A donor's number, for users with a live request this donor can give
-- to, while the donor is Green or Yellow (not Red).
create function public.get_donor_phone(p_donor_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select p.phone
  from public.donor_profiles d
  join public.profiles p on p.id = d.user_id
  where d.user_id = p_donor_id
    and public.donor_status(d.is_available, d.last_donation_date, d.gender)
        <> 'not_available'
    and exists (
      select 1
      from public.blood_requests r
      join public.blood_compatibility c
        on c.patient_group = r.blood_group and c.donor_group = d.blood_group
      where r.owner_id = (select auth.uid())
        and public.request_is_live(r.status, r.required_date)
    );
$$;

revoke execute on function public.get_seeker_phone(uuid) from public, anon;
revoke execute on function public.get_donor_phone(uuid) from public, anon;
grant execute on function public.get_seeker_phone(uuid) to authenticated;
grant execute on function public.get_donor_phone(uuid) to authenticated;

-- 5. Emergency alerts --------------------------------------------------------
-- One row per user: when they last sent an alert. The alert itself (a
-- push to every donor in the district) comes with the notifications step.

create table public.emergency_alerts (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  last_sent_at timestamptz not null,
  -- The request the last alert was for.
  request_id uuid references public.blood_requests (id) on delete set null
);

comment on table public.emergency_alerts is
  'When each user last sent an Emergency Alert. Written only by '
  'send_emergency_alert().';

alter table public.emergency_alerts enable row level security;

create policy "Users can read their own last alert"
  on public.emergency_alerts
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

-- Nobody writes here directly, or they could reset their own limit.
revoke insert, update, delete on public.emergency_alerts
  from anon, authenticated;

-- Checks the rules, records the alert and returns the time it was sent.
-- The 15 days count on Dhaka dates, like nextEmergencyAllowed() in
-- lib/utils/emergency_rules.dart: an alert on 1 Dec allows the next on
-- 16 Dec.
create function public.send_emergency_alert(p_request_id uuid)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  req public.blood_requests;
  cooldown integer;
  last_sent timestamptz;
  days_left integer;
begin
  select * into req from public.blood_requests where id = p_request_id;
  if me is null or req.id is null or req.owner_id <> me then
    raise exception
      'Only the person who posted a request can send an Emergency Alert.'
      using errcode = 'P0001';
  end if;
  if not public.request_is_live(req.status, req.required_date) then
    raise exception 'This request is already closed.'
      using errcode = 'P0001';
  end if;

  -- Two taps at the same moment: the second waits, then sees the first.
  perform pg_advisory_xact_lock(
    hashtextextended('emergency:' || me::text, 0)
  );

  select s.emergency_cooldown_days into cooldown from public.app_settings s;
  select a.last_sent_at into last_sent
  from public.emergency_alerts a
  where a.user_id = me;

  if last_sent is not null then
    days_left := ((last_sent at time zone 'Asia/Dhaka')::date + cooldown)
                 - public.today_in_dhaka();
    if days_left > 0 then
      raise exception 'You can send another Emergency Alert in %.',
        case when days_left = 1 then '1 day' else days_left || ' days' end
        using errcode = 'P0001';
    end if;
  end if;

  insert into public.emergency_alerts (user_id, last_sent_at, request_id)
  values (me, now(), p_request_id)
  on conflict (user_id) do update
    set last_sent_at = excluded.last_sent_at,
        request_id = excluded.request_id;

  return now();
end;
$$;

revoke execute on function public.send_emergency_alert(uuid)
  from public, anon;
grant execute on function public.send_emergency_alert(uuid)
  to authenticated;

-- 6. Donations: link to the request ------------------------------------------
-- Planned in the donors migration. A "Yes" to "Did you donate?" saves the
-- request it was for. Only 'interest' donations have one.

alter table public.donations
  add column request_id uuid
    references public.blood_requests (id) on delete set null,
  add constraint donations_request_only_for_interest
    check (request_id is null or source = 'interest');

grant insert (request_id) on public.donations to authenticated;

-- 7. Check it worked (optional; run separately) ------------------------------
--
-- select max_live_requests, max_request_days_ahead, emergency_cooldown_days
-- from public.app_settings;                          -- 3, 30, 15
-- select public.request_expires_at('2026-11-28');    -- 2026-12-01 00:00+06
--
-- To act as a user in the SQL Editor, run each block below as one query
-- (it ends with rollback, so nothing is kept). Replace <seeker-id> with
-- an id from: select id, name, phone from public.profiles;
--
-- Posting rules (each insert should fail with the message shown):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<seeker-id>","role":"authenticated"}', true);
--   insert into public.blood_requests (owner_id, patient_name, blood_group,
--     units_needed, hospital, district, required_date, contact_phone)
--   values ('<seeker-id>', 'Test', 'B+', 1, 'Test Hospital', 'Dhaka',
--     public.today_in_dhaka() - 1, '01700000003');
--   -- "The required date can't be in the past"
--   -- Try today + 31 ("at most 30 days ahead"), units_needed 11 (check
--   -- fails), and a 4th live request ("You already have 3 open ...").
-- rollback;
--
-- The phone column is hidden (should fail: permission denied):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<seeker-id>","role":"authenticated"}', true);
--   select contact_phone from public.blood_requests;
-- rollback;
--
-- Donor phones (as a seeker with a live B+ request):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<seeker-id>","role":"authenticated"}', true);
--   select public.get_donor_phone('<o-plus-donor-id>');  -- the number
--   select public.get_donor_phone('<a-plus-donor-id>');  -- null: A+ can't
--                                                        -- give to B+
--   select public.get_donor_phone('<red-donor-id>');     -- null: Red
--   -- With no live request, every call returns null.
-- rollback;
--
-- Emergency alert: the second call should fail with "You can send
-- another Emergency Alert in 15 days." (rollback undoes both):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<seeker-id>","role":"authenticated"}', true);
--   select public.send_emergency_alert('<their-live-request-id>');
--   select public.send_emergency_alert('<their-live-request-id>');
-- rollback;
