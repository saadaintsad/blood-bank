-- Reddify: push notifications with Firebase Cloud Messaging (backend step 5)
--
-- Run once in the Supabase Dashboard: SQL Editor > New query > paste this
-- whole file > Run. Needs the profiles, donors, requests and interests
-- migrations to have run first. Then add the two Vault secrets (section 10).
--
-- How a push gets sent:
--   1. Something happens (a request is posted, an Emergency Alert is sent,
--      a request is closed, a "Did you donate?" question falls due) and a
--      trigger or the scheduled job adds a row to push_events: only WHAT
--      happened (a kind and an id), never who gets it or the text.
--   2. Adding rows wakes the send-push Edge Function through pg_net. The
--      call carries a shared secret from Vault and no other data.
--   3. The function claims the waiting events (claim_push_events), which
--      also works out the recipients and their device tokens here in SQL,
--      sends them through FCM, deletes tokens FCM says are dead, and marks
--      the events sent (finish_push_events).
--
-- Why nobody can use this to spam pushes:
--   * Users can't read or write push_events, and the claim/finish
--     functions are for the service_role only (the Edge Function).
--   * The Edge Function takes no input. Even a call with the right secret
--     can only deliver events that are really queued, each one once.
--   * The secret lives in Vault and in the function's secrets, never in
--     this file or the app.
--
-- Device tokens: each phone's FCM token is saved after login
-- (register_device_token) and removed on logout (remove_device_token).
-- Users can see and delete only their own.

-- 1. Extensions --------------------------------------------------------------
-- pg_net makes HTTP calls from SQL (sent after the transaction commits, so
-- a rolled-back request never sends a push). pg_cron runs SQL on a timer.

create extension if not exists pg_net with schema extensions;
create extension if not exists pg_cron with schema pg_catalog;

-- 2. Settings ----------------------------------------------------------------
-- Hours after the first "Did you donate?" before the one reminder (agreed
-- 1 Dec 2026). Only the server uses it, so it has no copy in the app.

alter table public.app_settings
  add column donate_reminder_hours integer not null default 12
    check (donate_reminder_hours > 0);

-- 3. Device tokens -----------------------------------------------------------

create table public.device_tokens (
  -- The FCM registration token: one per app install. A phone used by two
  -- accounts has one token, so it belongs to whoever logged in last.
  token text primary key check (char_length(token) between 1 and 4096),
  user_id uuid not null references public.profiles (id) on delete cascade,
  updated_at timestamptz not null default now()
);

comment on table public.device_tokens is
  'FCM tokens for push notifications. Owner reads/deletes own; saved only '
  'through register_device_token().';

create index device_tokens_user_id_idx on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;

create policy "Users can read their own device tokens"
  on public.device_tokens
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can delete their own device tokens"
  on public.device_tokens
  for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- No insert or update for users: register_device_token() does that, because
-- it may need to move a token from another account (see below).
revoke all on public.device_tokens from anon, authenticated;
grant select, delete on public.device_tokens to authenticated;

-- Saves this phone's token for the logged-in user. If the token was saved
-- for another account (someone else logged in on this phone before and
-- didn't log out), it moves to the caller, so pushes for the old account
-- stop going to this phone. RLS alone can't do that: the old row isn't
-- the caller's. Keeps each user's 5 most recent phones.
create function public.register_device_token(p_token text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'Log in first.' using errcode = 'P0001';
  end if;
  if p_token is null or char_length(p_token) not between 1 and 4096 then
    raise exception 'Invalid device token.' using errcode = 'P0001';
  end if;

  insert into public.device_tokens (token, user_id, updated_at)
  values (p_token, me, now())
  on conflict (token) do update
    set user_id = excluded.user_id,
        updated_at = excluded.updated_at;

  -- Old phones the user never logged out of.
  delete from public.device_tokens t
  where t.user_id = me
    and t.token not in (
      select k.token from public.device_tokens k
      where k.user_id = me
      order by k.updated_at desc
      limit 5
    );
end;
$$;

-- Removes this phone's token from the logged-in user (on logout).
create function public.remove_device_token(p_token text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.device_tokens
  where token = p_token and user_id = (select auth.uid());
$$;

revoke execute on function public.register_device_token(text)
  from public, anon;
revoke execute on function public.remove_device_token(text)
  from public, anon;
grant execute on function public.register_device_token(text)
  to authenticated;
grant execute on function public.remove_device_token(text)
  to authenticated;

-- 4. What was already asked --------------------------------------------------
-- Set when the "Did you donate?" push and its reminder are queued, so each
-- goes out once.

alter table public.donor_responses
  add column question_sent_at timestamptz,
  add column reminder_sent_at timestamptz;

-- 5. The outbox --------------------------------------------------------------

create table public.push_events (
  id bigint generated always as identity primary key,
  kind text not null check (kind in (
    'new_request',     -- a request was posted
    'emergency',       -- its owner sent an Emergency Alert
    'request_closed',  -- closed: "This request was closed by the seeker."
    'closed_ask',      -- Fulfilled: closed + "Did you donate?" in one push
    'donate_question', -- "Did you donate?" fell due
    'donate_reminder'  -- the one reminder
  )),
  request_id uuid not null
    references public.blood_requests (id) on delete cascade,
  -- Set for the kinds sent to one interested donor.
  response_id uuid references public.donor_responses (id) on delete cascade,
  created_at timestamptz not null default now(),
  -- When the Edge Function took it, and when it finished.
  claimed_at timestamptz,
  sent_at timestamptz,
  attempts integer not null default 0,
  last_error text,
  check ((response_id is null) = (kind in ('new_request', 'emergency')))
);

comment on table public.push_events is
  'Push notifications waiting to be sent. Only the server reads or writes.';

-- The function looks only at unsent events.
create index push_events_unsent_idx
  on public.push_events (id) where sent_at is null;

alter table public.push_events enable row level security;
-- No policies: users can't see or add events.
revoke all on public.push_events from anon, authenticated;

-- An event the Edge Function should (still) take: not sent, fewer than 5
-- tries, and not taken in the last 5 minutes (a taken event whose send
-- crashed is tried again after that).
create function public.push_event_is_pending(
  p_sent_at timestamptz,
  p_claimed_at timestamptz,
  p_attempts integer
)
returns boolean
language sql
stable
set search_path = ''
as $$
  select p_sent_at is null
     and p_attempts < 5
     and (p_claimed_at is null or p_claimed_at < now() - interval '5 minutes');
$$;

revoke execute on function
  public.push_event_is_pending(timestamptz, timestamptz, integer)
  from public, anon, authenticated;

-- 6. Waking the Edge Function ------------------------------------------------
-- Reads the function's address and the shared secret from Vault (section 10)
-- and calls it. Until both secrets exist it does nothing; events wait.

create function public.wake_push_sender()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  function_url text;
  secret text;
begin
  select s.decrypted_secret into function_url
  from vault.decrypted_secrets s where s.name = 'push_function_url';
  select s.decrypted_secret into secret
  from vault.decrypted_secrets s where s.name = 'push_webhook_secret';
  if function_url is null or secret is null then
    return;
  end if;

  perform net.http_post(
    url := function_url,
    body := '{}'::jsonb,
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-push-secret', secret
    ),
    timeout_milliseconds := 30000
  );
end;
$$;

revoke execute on function public.wake_push_sender()
  from public, anon, authenticated;

-- Once per insert statement (not per row): one call sends them all.
-- "new table as added" holds the inserted rows, so an insert of zero rows
-- doesn't wake anything.
create function public.wake_on_new_push_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from added) then
    perform public.wake_push_sender();
  end if;
  return null;
end;
$$;

revoke execute on function public.wake_on_new_push_events()
  from public, anon, authenticated;

create trigger push_events_wake_sender
  after insert on public.push_events
  referencing new table as added
  for each statement
  execute function public.wake_on_new_push_events();

-- 7. Queuing events ----------------------------------------------------------
-- security definer: these run while a user posts or closes a request, and
-- users can't write push_events themselves.

-- A request was posted.
create function public.queue_new_request_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.push_events (kind, request_id)
  values ('new_request', new.id);
  return null;
end;
$$;

create trigger blood_requests_queue_new_push
  after insert on public.blood_requests
  for each row execute function public.queue_new_request_push();

-- An Emergency Alert was sent. send_emergency_alert() checks the 15-day
-- limit and then writes this row, so watching the row is enough.
create function public.queue_emergency_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.request_id is not null then
    insert into public.push_events (kind, request_id)
    values ('emergency', new.request_id);
  end if;
  return null;
end;
$$;

create trigger emergency_alerts_queue_push
  after insert or update on public.emergency_alerts
  for each row execute function public.queue_emergency_push();

-- A request was closed: one push per interested donor. Fulfilled asks
-- "Did you donate?" in the same push (closed_ask) when it hasn't been
-- asked yet. This trigger's name sorts after
-- blood_requests_apply_close_to_responses, and Postgres runs triggers in
-- name order, so the responses are already updated here.
create function public.queue_close_pushes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'fulfilled' then
    with asked as (
      update public.donor_responses r
      set question_sent_at = now()
      where r.request_id = new.id
        and r.answered_at is null
        and r.ended_early_at is null
        and r.question_sent_at is null
      returning r.id
    )
    insert into public.push_events (kind, request_id, response_id)
    select 'closed_ask', new.id, a.id from asked a;
  end if;

  -- Everyone else who responded (Cancelled: all of them).
  insert into public.push_events (kind, request_id, response_id)
  select 'request_closed', new.id, r.id
  from public.donor_responses r
  where r.request_id = new.id
    and not exists (
      select 1 from public.push_events e
      where e.response_id = r.id and e.kind = 'closed_ask'
    );

  return null;
end;
$$;

create trigger blood_requests_queue_close_push
  after update of status on public.blood_requests
  for each row
  when (old.status is distinct from new.status)
  execute function public.queue_close_pushes();

revoke execute on function public.queue_new_request_push()
  from public, anon, authenticated;
revoke execute on function public.queue_emergency_push()
  from public, anon, authenticated;
revoke execute on function public.queue_close_pushes()
  from public, anon, authenticated;

-- "Did you donate?" and its reminder, queued by the scheduled job.
-- Both only while the 24-hour wait is running, so responses from before
-- this migration don't all get a push at once.
create function public.queue_due_donate_questions()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  settings public.app_settings;
begin
  select * into settings from public.app_settings;

  with due as (
    update public.donor_responses r
    set question_sent_at = now()
    where r.answered_at is null
      and r.ended_early_at is null
      and r.question_sent_at is null
      and r.ask_donated_at <= now()
      and now() < r.ask_donated_at
                  + make_interval(hours => settings.answer_wait_hours)
    returning r.id, r.request_id
  )
  insert into public.push_events (kind, request_id, response_id)
  select 'donate_question', d.request_id, d.id from due d;

  with due as (
    update public.donor_responses r
    set reminder_sent_at = now()
    where r.answered_at is null
      and r.ended_early_at is null
      and r.question_sent_at is not null
      and r.reminder_sent_at is null
      and r.question_sent_at
          + make_interval(hours => settings.donate_reminder_hours) <= now()
      and now() < r.ask_donated_at
                  + make_interval(hours => settings.answer_wait_hours)
    returning r.id, r.request_id
  )
  insert into public.push_events (kind, request_id, response_id)
  select 'donate_reminder', d.request_id, d.id from due d;
end;
$$;

revoke execute on function public.queue_due_donate_questions()
  from public, anon, authenticated;

-- 8. Who gets each event, and the Edge Function's side -----------------------

-- The users an event goes to, worked out when it is sent (so a donor who
-- turned Red or switched alerts OFF in the meantime is skipped). Rules from
-- docs/requirements.md, "Notifications and emergency alerts":
--   new_request: Green donors whose group can give to the patient, in the
--     request's district, alerts ON, not hidden (3-hour window or an
--     unanswered question), not the poster. Only while the request is live.
--   emergency: every donor in the district with alerts ON, any group or
--     status, not the poster. Only while the request is live.
--   the others: the one donor who responded. These are about their own
--     response, not alerts, so the alerts switch doesn't apply. A question
--     or reminder already answered is skipped.
create function public.push_recipients(
  p_kind text,
  p_request_id uuid,
  p_response_id uuid
)
returns setof uuid
language sql
stable
set search_path = ''
as $$
  select d.user_id
  from public.blood_requests q
  join public.donor_profiles d on d.district = q.district
  join public.blood_compatibility c
    on c.patient_group = q.blood_group and c.donor_group = d.blood_group
  where p_kind = 'new_request'
    and q.id = p_request_id
    and public.request_is_live(q.status, q.required_date)
    and d.receive_alerts
    and d.user_id <> q.owner_id
    and public.donor_status(d.is_available, d.last_donation_date, d.gender)
        = 'available'
    and not public.donor_is_blocked(d.user_id)

  union

  select d.user_id
  from public.blood_requests q
  join public.donor_profiles d on d.district = q.district
  where p_kind = 'emergency'
    and q.id = p_request_id
    and public.request_is_live(q.status, q.required_date)
    and d.receive_alerts
    and d.user_id <> q.owner_id

  union

  select r.donor_id
  from public.donor_responses r
  where p_kind in
      ('request_closed', 'closed_ask', 'donate_question', 'donate_reminder')
    and r.id = p_response_id
    and (p_kind in ('request_closed', 'closed_ask') or r.answered_at is null);
$$;

revoke execute on function public.push_recipients(text, uuid, uuid)
  from public, anon, authenticated;

-- Takes up to p_limit waiting events for sending. Returns one row per
-- event with the request details the message needs and the recipients'
-- device tokens (empty when nobody should get it; the function then just
-- marks it sent). "skip locked": two calls at once take different events.
create function public.claim_push_events(p_limit integer default 20)
returns table (
  event_id bigint,
  kind text,
  request_id uuid,
  blood_group text,
  units_needed integer,
  hospital text,
  district text,
  required_date date,
  tokens text[]
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  return query
  with picked as (
    update public.push_events e
    set claimed_at = now(), attempts = e.attempts + 1
    where e.id in (
      select p.id from public.push_events p
      where public.push_event_is_pending(p.sent_at, p.claimed_at, p.attempts)
      order by p.id
      limit greatest(1, least(p_limit, 100))
      for update skip locked
    )
    returning e.*
  )
  select
    pk.id,
    pk.kind,
    pk.request_id,
    q.blood_group,
    q.units_needed,
    q.hospital,
    q.district,
    q.required_date,
    coalesce(
      (select array_agg(t.token order by t.token)
       from public.device_tokens t
       where t.user_id in (
         select public.push_recipients(pk.kind, pk.request_id, pk.response_id)
       )),
      '{}'
    )
  from picked pk
  join public.blood_requests q on q.id = pk.request_id
  order by pk.id;
end;
$$;

-- Marks events sent. p_error notes partial failures (some tokens failed).
create function public.finish_push_events(
  p_event_ids bigint[],
  p_error text default null
)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.push_events
  set sent_at = now(), last_error = p_error
  where id = any(p_event_ids);
$$;

-- Gives events back to be tried again (e.g. Google sign-in failed).
create function public.release_push_events(
  p_event_ids bigint[],
  p_error text
)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.push_events
  set claimed_at = null, last_error = p_error
  where id = any(p_event_ids) and sent_at is null;
$$;

-- Deletes tokens FCM says no longer exist (app uninstalled, data cleared).
create function public.delete_device_tokens(p_tokens text[])
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.device_tokens where token = any(p_tokens);
$$;

-- Only the Edge Function (service_role) may run these four.
revoke execute on function public.claim_push_events(integer)
  from public, anon, authenticated;
revoke execute on function public.finish_push_events(bigint[], text)
  from public, anon, authenticated;
revoke execute on function public.release_push_events(bigint[], text)
  from public, anon, authenticated;
revoke execute on function public.delete_device_tokens(text[])
  from public, anon, authenticated;
grant execute on function public.claim_push_events(integer) to service_role;
grant execute on function public.finish_push_events(bigint[], text)
  to service_role;
grant execute on function public.release_push_events(bigint[], text)
  to service_role;
grant execute on function public.delete_device_tokens(text[])
  to service_role;

-- 9. The scheduled job -------------------------------------------------------
-- Every minute: queue due questions and reminders (that wakes the function
-- by itself), and wake it for events waiting to be tried again.

create function public.run_push_schedule()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.queue_due_donate_questions();
  if exists (
    select 1 from public.push_events p
    where public.push_event_is_pending(p.sent_at, p.claimed_at, p.attempts)
      and p.created_at < now() - interval '1 minute'
  ) then
    perform public.wake_push_sender();
  end if;
end;
$$;

revoke execute on function public.run_push_schedule()
  from public, anon, authenticated;

-- Same name again replaces the job, so running this file twice is safe.
select cron.schedule(
  'reddify-push',
  '* * * * *',
  $$select public.run_push_schedule()$$
);

-- 10. Secrets (run separately, once, with your own values) ------------------
-- Never commit these. <secret> is the same value you give the function with
-- `npx supabase secrets set PUSH_WEBHOOK_SECRET=<secret>`; <ref> is the
-- project ref (Dashboard > Project Settings).
--
-- select vault.create_secret('<secret>', 'push_webhook_secret');
-- select vault.create_secret(
--   'https://<ref>.supabase.co/functions/v1/send-push', 'push_function_url');
--
-- To change one later:
-- select vault.update_secret(
--   (select id from vault.secrets where name = 'push_webhook_secret'),
--   '<new-secret>');

-- 11. Check it worked (optional; run separately) -----------------------------
--
-- select donate_reminder_hours from public.app_settings;       -- 12
-- select jobname, schedule from cron.job;                      -- reddify-push
--
-- Users can't touch the outbox or other people's tokens (each should
-- fail with permission denied, or return nothing):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<donor-id>","role":"authenticated"}', true);
--   select * from public.push_events;                    -- permission denied
--   select public.claim_push_events();                   -- permission denied
--   insert into public.device_tokens (token, user_id)
--   values ('x', '<donor-id>');                          -- permission denied
--   select public.register_device_token('test-token');
--   select token from public.device_tokens;              -- test-token
-- rollback;
--
-- Posting queues an event (rollback, so nothing is sent):
-- begin;
--   set local role authenticated;
--   select set_config('request.jwt.claims',
--     '{"sub":"<seeker-id>","role":"authenticated"}', true);
--   insert into public.blood_requests (owner_id, patient_name, blood_group,
--     units_needed, hospital, district, required_date, contact_phone)
--   values ('<seeker-id>', 'Test', 'B+', 1, 'Test Hospital', 'Dhaka',
--     public.today_in_dhaka(), '01700000003');
--   reset role;
--   select kind, request_id from public.push_events order by id desc limit 1;
--   select * from public.push_recipients('new_request',
--     (select id from public.blood_requests order by created_at desc limit 1),
--     null);   -- the Green, compatible Dhaka donors with alerts ON
-- rollback;
--
-- Did the function run? Recent calls and their status codes:
-- select id, status_code, content::text, created from net._http_response
-- order by id desc limit 5;
-- select id, kind, sent_at, attempts, last_error from public.push_events
-- order by id desc limit 10;
