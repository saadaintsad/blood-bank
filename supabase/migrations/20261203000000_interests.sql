-- Reddify: "I'm Interested" and "Did you donate?" (backend step 4)
--
-- Run once in the Supabase Dashboard: SQL Editor > New query > paste this
-- whole file > Run. Needs the profiles, donors and requests migrations
-- to have run first.
--
-- What is private and how it stays private:
--   * donor_responses can be read only by the donor who responded (RLS).
--     Nobody writes it directly: express_interest(),
--     answer_donate_question() and the request-closing trigger do.
--   * The seeker who posted a request sees who responded (name, group,
--     area, phone, time) only through get_interested_donors(), and only
--     for their own requests.
--   * Donors in their 3-hour window, or with a "Did you donate?" question
--     less than 24 hours old, are left out of search_donors() and
--     get_donor_phone().
--   * 'interest' donations are written only by answer_donate_question().
--     The app may add 'manual' ones only.
--
-- Like expiry, the 3 hours and the 24 hours are worked out from the
-- stored times each time they are read, so no scheduled job is needed.

-- 1. More settings -----------------------------------------------------------
-- The app has the same numbers in lib/utils/interest_rules.dart and
-- lib/utils/donate_question_rules.dart: change both together.

alter table public.app_settings
  add column interest_hidden_hours integer not null default 3
    check (interest_hidden_hours > 0),
  add column donate_question_hour integer not null default 20
    check (donate_question_hour between 0 and 23),
  add column answer_wait_hours integer not null default 24
    check (answer_wait_hours > 0);

-- 2. Responses ---------------------------------------------------------------

create table public.donor_responses (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null
    references public.blood_requests (id) on delete cascade,
  -- The donor who tapped I'm Interested.
  donor_id uuid not null
    references public.donor_profiles (user_id) on delete cascade,
  -- Their 3 hours hidden from search start here.
  tapped_at timestamptz not null default now(),
  -- When "Did you successfully donate blood?" is asked. Moved to "now"
  -- when the seeker marks the request Fulfilled.
  ask_donated_at timestamptz not null,
  -- Set when the seeker cancels: the window ends then and nothing is
  -- asked.
  ended_early_at timestamptz,
  -- The answer. Both null until the donor answers, then both set.
  answered_at timestamptz,
  donated boolean,
  -- One response per donor per request.
  unique (request_id, donor_id),
  check ((answered_at is null) = (donated is null))
);

comment on table public.donor_responses is
  'I''m Interested responses. Donor reads own; written only by functions.';

create index donor_responses_donor_id_idx
  on public.donor_responses (donor_id);

alter table public.donor_responses enable row level security;

create policy "Donors can read their own responses"
  on public.donor_responses
  for select
  to authenticated
  using ((select auth.uid()) = donor_id);

-- No insert, update or delete for users, or they could skip the rules or
-- clear their own 3-hour window.
revoke all on public.donor_responses from anon, authenticated;
grant select on public.donor_responses to authenticated;

-- 3. Helper rules ------------------------------------------------------------
-- Plain functions (not security definer). Only the functions below call
-- them, so users can't run them.

-- When to ask "Did you donate?": 8 PM Dhaka time on the required date,
-- or 3 hours after the tap if that is later. Same as donateQuestionAt()
-- in lib/utils/interest_rules.dart.
create function public.donate_question_at(
  p_required_date date,
  p_tapped_at timestamptz
)
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select greatest(
    -- Midnight of the required date plus 20 hours, read as Dhaka time.
    (p_required_date::timestamp + make_interval(hours => s.donate_question_hour))
      at time zone 'Asia/Dhaka',
    p_tapped_at + make_interval(hours => s.interest_hidden_hours)
  )
  from public.app_settings s;
$$;

-- When the donor's hidden window ends: 3 hours after the tap, or earlier
-- if the seeker cancelled. Same as hiddenUntil() in the app.
-- (least() skips nulls, so no cancel means the normal end.)
create function public.response_hidden_until(
  p_tapped_at timestamptz,
  p_ended_early_at timestamptz
)
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select least(
    p_tapped_at + make_interval(hours => s.interest_hidden_hours),
    p_ended_early_at
  )
  from public.app_settings s;
$$;

-- True while a response keeps its donor out of search and stops them
-- responding again: the 3-hour window is running, or "Did you donate?"
-- has been asked, isn't answered and is less than 24 hours old. Same as
-- blocksDonor() in lib/utils/donate_question_rules.dart.
create function public.response_blocks_donor(
  p_tapped_at timestamptz,
  p_ask_donated_at timestamptz,
  p_ended_early_at timestamptz,
  p_answered_at timestamptz
)
returns boolean
language sql
stable
set search_path = ''
as $$
  select
    (now() >= p_tapped_at
      and now() < public.response_hidden_until(p_tapped_at, p_ended_early_at))
    or (p_answered_at is null
      and p_ended_early_at is null
      and now() >= p_ask_donated_at
      and now() < p_ask_donated_at + make_interval(hours => s.answer_wait_hours))
  from public.app_settings s;
$$;

-- True when any response of this donor blocks them right now.
create function public.donor_is_blocked(p_donor_id uuid)
returns boolean
language sql
stable
set search_path = ''
as $$
  select exists (
    select 1
    from public.donor_responses r
    where r.donor_id = p_donor_id
      and public.response_blocks_donor(
        r.tapped_at, r.ask_donated_at, r.ended_early_at, r.answered_at
      )
  );
$$;

revoke execute on function public.donate_question_at(date, timestamptz)
  from public, anon, authenticated;
revoke execute on function
  public.response_hidden_until(timestamptz, timestamptz)
  from public, anon, authenticated;
revoke execute on function public.response_blocks_donor(
  timestamptz, timestamptz, timestamptz, timestamptz
) from public, anon, authenticated;
revoke execute on function public.donor_is_blocked(uuid)
  from public, anon, authenticated;

-- 4. I'm Interested ----------------------------------------------------------
-- Checks every rule, saves the response and returns it. The checks run in
-- the same order, with the same messages, as MockInterestRepository and
-- interestBlockReason() in lib/utils/interest_rules.dart.
create function public.express_interest(p_request_id uuid)
returns public.donor_responses
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  req public.blood_requests;
  donor_row public.donor_profiles;
  donor_state text;
  days_left integer;
  blocking public.donor_responses;
  saved public.donor_responses;
begin
  if me is null then
    raise exception 'Only donors can respond to requests.'
      using errcode = 'P0001';
  end if;

  -- Two taps at the same moment (even on two requests): the second waits
  -- for the first, then sees its response and is blocked.
  perform pg_advisory_xact_lock(hashtextextended('interest:' || me::text, 0));

  select * into req from public.blood_requests where id = p_request_id;
  if req.id is null or not public.request_is_live(req.status, req.required_date)
  then
    raise exception 'This request is no longer open.'
      using errcode = 'P0001';
  end if;
  if req.owner_id = me then
    raise exception 'You can''t respond to your own request.'
      using errcode = 'P0001';
  end if;

  select * into donor_row from public.donor_profiles where user_id = me;
  if donor_row.user_id is null then
    raise exception 'Only donors can respond to requests.'
      using errcode = 'P0001';
  end if;

  if exists (
    select 1 from public.donor_responses r
    where r.request_id = p_request_id and r.donor_id = me
  ) then
    raise exception 'You have already responded to this request.'
      using errcode = 'P0001';
  end if;

  -- Only Green donors may respond (agreed 28 Nov 2026).
  donor_state := public.donor_status(
    donor_row.is_available, donor_row.last_donation_date, donor_row.gender
  );
  if donor_state = 'not_available' then
    raise exception
      'You''re set to Not available. Change your status to respond.'
      using errcode = 'P0001';
  end if;
  if donor_state = 'recently_donated' then
    days_left := public.days_until_available(
      donor_row.last_donation_date, donor_row.gender
    );
    raise exception 'You can donate again in %.',
      case when days_left = 1 then '1 day' else days_left || ' days' end
      using errcode = 'P0001';
  end if;

  if not exists (
    select 1 from public.blood_compatibility c
    where c.patient_group = req.blood_group
      and c.donor_group = donor_row.blood_group
  ) then
    -- A real minus sign (−), like the blood group stamps in the app.
    raise exception
      'Your blood group (%) can''t be given to this patient (%).',
      replace(donor_row.blood_group, '-', '−'),
      replace(req.blood_group, '-', '−')
      using errcode = 'P0001';
  end if;

  select * into blocking
  from public.donor_responses r
  where r.donor_id = me
    and public.response_blocks_donor(
      r.tapped_at, r.ask_donated_at, r.ended_early_at, r.answered_at
    )
  order by r.tapped_at desc
  limit 1;
  if blocking.id is not null then
    if now() < public.response_hidden_until(
      blocking.tapped_at, blocking.ended_early_at
    ) then
      -- "4:10 PM" in Dhaka time, like formatTime() in the app.
      raise exception
        'You responded to another request. You can respond again at %.',
        to_char(
          public.response_hidden_until(
            blocking.tapped_at, blocking.ended_early_at
          ) at time zone 'Asia/Dhaka',
          'FMHH12:MI AM'
        )
        using errcode = 'P0001';
    end if;
    raise exception 'Answer "Did you donate?" on your Dashboard first.'
      using errcode = 'P0001';
  end if;

  insert into public.donor_responses (request_id, donor_id, ask_donated_at)
  values (p_request_id, me, public.donate_question_at(req.required_date, now()))
  returning * into saved;

  return saved;
end;
$$;

revoke execute on function public.express_interest(uuid) from public, anon;
grant execute on function public.express_interest(uuid) to authenticated;

-- 5. Interested donors, for the seeker ---------------------------------------
-- Everyone who responded to the request, first to tap first. Returns
-- nothing unless the caller posted the request.
create function public.get_interested_donors(p_request_id uuid)
returns table (
  donor_id uuid,
  name text,
  blood_group text,
  area text,
  phone text,
  tapped_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select r.donor_id, p.name, d.blood_group, d.area, p.phone, r.tapped_at
  from public.donor_responses r
  join public.blood_requests q on q.id = r.request_id
  join public.donor_profiles d on d.user_id = r.donor_id
  join public.profiles p on p.id = r.donor_id
  where r.request_id = p_request_id
    and q.owner_id = (select auth.uid())
  order by r.tapped_at;
$$;

revoke execute on function public.get_interested_donors(uuid)
  from public, anon;
grant execute on function public.get_interested_donors(uuid)
  to authenticated;

-- 6. Hide blocked donors from search and phone numbers -----------------------
-- The same two functions as before, each with one more line:
-- "and not public.donor_is_blocked(d.user_id)". Grants are kept.

create or replace function public.search_donors(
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
  where (select auth.uid()) is not null
    and d.user_id <> (select auth.uid())
    and s.status <> 'not_available'
    and (not p_only_available or s.status = 'available')
    and (p_district is null or d.district = p_district)
    and (coalesce(trim(p_name), '') = ''
         or position(lower(trim(p_name)) in lower(p.name)) > 0)
    -- New: in a 3-hour window or an unanswered question under 24 h.
    and not public.donor_is_blocked(d.user_id);
$$;

create or replace function public.get_donor_phone(p_donor_id uuid)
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
    -- New: hidden donors are hidden here too.
    and not public.donor_is_blocked(d.user_id)
    and exists (
      select 1
      from public.blood_requests r
      join public.blood_compatibility c
        on c.patient_group = r.blood_group and c.donor_group = d.blood_group
      where r.owner_id = (select auth.uid())
        and public.request_is_live(r.status, r.required_date)
    );
$$;

-- 7. Closing a request updates its responses ---------------------------------
-- "Request closes early" in docs/requirements.md, the same rule as
-- MockStore.applyRequestClosed:
--   Cancelled: the window ends now and no question is asked.
--   Fulfilled: "Did you donate?" is asked now (if not already due).
-- security definer: users can't update responses themselves.
create function public.apply_request_close_to_responses()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'cancelled' then
    update public.donor_responses
    set ended_early_at = now()
    where request_id = new.id
      and answered_at is null
      and ended_early_at is null;
  elsif new.status = 'fulfilled' then
    update public.donor_responses
    set ask_donated_at = least(ask_donated_at, now())
    where request_id = new.id
      and answered_at is null
      and ended_early_at is null;
  end if;
  return new;
end;
$$;

revoke execute on function public.apply_request_close_to_responses()
  from public, anon, authenticated;

create trigger blood_requests_apply_close_to_responses
  after update of status on public.blood_requests
  for each row
  when (old.status is distinct from new.status)
  execute function public.apply_request_close_to_responses();

-- 8. "Did you donate?" -------------------------------------------------------
-- Saves the donor's answer. Yes also records the donation (source
-- 'interest', linked to the request); the donations trigger then moves
-- last_donation_date forward and leaves is_available alone, so a donor
-- who chose Red stays Red. No only saves the answer.
create function public.answer_donate_question(
  p_response_id uuid,
  p_donated boolean,
  p_donation_date date default null
)
returns public.donor_responses
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  resp public.donor_responses;
  req public.blood_requests;
  saved public.donor_responses;
begin
  -- "for update" locks the row: a double tap waits, then sees the answer.
  select * into resp
  from public.donor_responses
  where id = p_response_id
  for update;

  if me is null or resp.id is null or resp.donor_id <> me then
    raise exception 'This question was not found.'
      using errcode = 'P0001';
  end if;
  if resp.answered_at is not null then
    raise exception 'You have already answered this.'
      using errcode = 'P0001';
  end if;
  if resp.ended_early_at is not null or now() < resp.ask_donated_at then
    raise exception 'This question isn''t open yet.'
      using errcode = 'P0001';
  end if;
  if p_donated is null then
    raise exception 'Choose Yes or No.'
      using errcode = 'P0001';
  end if;

  if p_donated then
    -- Same messages as donationDateError() and
    -- interestDonationDateError() in the app.
    if p_donation_date is null then
      raise exception 'Choose the date you donated'
        using errcode = 'P0001';
    end if;
    if p_donation_date > public.today_in_dhaka() then
      raise exception 'The date can''t be in the future'
        using errcode = 'P0001';
    end if;
    if p_donation_date < (resp.tapped_at at time zone 'Asia/Dhaka')::date then
      raise exception
        'The date can''t be before the day you tapped I''m Interested.'
        using errcode = 'P0001';
    end if;

    select * into req from public.blood_requests where id = resp.request_id;
    insert into public.donations
      (donor_id, donated_on, source, place, request_id)
    values
      -- The request's hospital, so the history shows where.
      (me, p_donation_date, 'interest', req.hospital, resp.request_id);
  end if;

  update public.donor_responses
  set answered_at = now(), donated = p_donated
  where id = p_response_id
  returning * into saved;

  return saved;
end;
$$;

revoke execute on function public.answer_donate_question(uuid, boolean, date)
  from public, anon;
grant execute on function public.answer_donate_question(uuid, boolean, date)
  to authenticated;

-- 9. Donations: the app may add only manual ones -----------------------------
-- 'interest' donations now come only from answer_donate_question().

drop policy "Donors can add their own donations" on public.donations;

create policy "Donors can add their own manual donations"
  on public.donations
  for insert
  to authenticated
  with check (
    (select auth.uid()) = donor_id
    and source = 'manual'
  );

revoke insert (request_id) on public.donations from authenticated;

-- 10. Check it worked (optional; run separately) -----------------------------
--
-- select interest_hidden_hours, donate_question_hour, answer_wait_hours
-- from public.app_settings;                                   -- 3, 20, 24
--
-- To act as a user, run each block below as one query (it ends with
-- rollback, so nothing is kept). Ids come from:
--   select id, name, phone from public.profiles;
--   select id, owner_id, blood_group from public.blood_requests;
-- <seeker-id> owns <b-plus-request-id> (live, B+). <donor-id> is a Green
-- O+ donor; <other-id> is anyone else.
--
-- I'm Interested, then the rules (each later call should fail with the
-- message shown):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<donor-id>","role":"authenticated"}', true);
--   select * from public.express_interest('<b-plus-request-id>');
--     -- a row; ask_donated_at is 8 PM Dhaka on the required date (or
--     -- 3 h from now if later)
--   select * from public.express_interest('<b-plus-request-id>');
--     -- "You have already responded to this request."
--   select * from public.express_interest('<another-live-request-id>');
--     -- "You responded to another request. You can respond again at ..."
--   insert into public.donor_responses (request_id, donor_id, ask_donated_at)
--   values ('<another-live-request-id>', '<donor-id>', now());
--     -- permission denied
-- rollback;
-- Also try: the seeker on their own request ("You can't respond to your
-- own request."), an A+ donor on the B+ request ("Your blood group (A+)
-- can't be given ..."), a Red donor ("You're set to Not available ..."),
-- a Yellow donor ("You can donate again in N days."), a seeker without a
-- donor profile ("Only donors can respond to requests.") and a cancelled
-- request ("This request is no longer open.").
--
-- Who sees the interested donors, and hiding from search:
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<donor-id>","role":"authenticated"}', true);
--   select * from public.express_interest('<b-plus-request-id>');
--   select set_config('request.jwt.claims',
--     '{"sub":"<seeker-id>","role":"authenticated"}', true);
--   select * from public.get_interested_donors('<b-plus-request-id>');
--     -- the donor, with phone
--   select * from public.search_donors('B+');      -- the donor is missing
--   select public.get_donor_phone('<donor-id>');   -- null
--   select set_config('request.jwt.claims',
--     '{"sub":"<other-id>","role":"authenticated"}', true);
--   select * from public.get_interested_donors('<b-plus-request-id>');
--     -- no rows: not their request
-- rollback;
--
-- Fulfilled, then Yes (a date before the tap day fails first):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<donor-id>","role":"authenticated"}', true);
--   select id from public.express_interest('<b-plus-request-id>');
--     -- note this <response-id>
--   select set_config('request.jwt.claims',
--     '{"sub":"<seeker-id>","role":"authenticated"}', true);
--   update public.blood_requests set status = 'fulfilled'
--   where id = '<b-plus-request-id>';
--   select set_config('request.jwt.claims',
--     '{"sub":"<donor-id>","role":"authenticated"}', true);
--   select ask_donated_at <= now() from public.donor_responses;  -- true
--   select public.answer_donate_question('<response-id>', true,
--     public.today_in_dhaka() - 1);
--     -- "The date can't be before the day you tapped I'm Interested."
-- rollback;
-- Run it again ending with
--   select public.answer_donate_question('<response-id>', true,
--     public.today_in_dhaka());
--   select source, place, request_id from public.donations
--   order by created_at desc limit 1;   -- interest, the hospital, the id
--   select public.answer_donate_question('<response-id>', false);
--     -- "You have already answered this."
-- and once with false instead of true: no donation is added.
--
-- Cancelled: the donor is visible again at once and nothing is asked.
-- begin;
--   ... express_interest as the donor, then as the seeker:
--   update public.blood_requests set status = 'cancelled'
--   where id = '<b-plus-request-id>';
--   select * from public.search_donors('B+');      -- the donor is back
--   ... as the donor:
--   select public.answer_donate_question('<response-id>', false);
--     -- "This question isn't open yet."
-- rollback;
--
-- The app can't add 'interest' donations any more (should fail with a
-- row-level security error):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<donor-id>","role":"authenticated"}', true);
--   insert into public.donations (donor_id, donated_on, source)
--   values ('<donor-id>', public.today_in_dhaka(), 'interest');
-- rollback;
