-- Reddify: answering "Did you donate?" ends the 3-hour hidden window
--
-- Run once in the Supabase Dashboard: SQL Editor > New query > paste this
-- whole file > Run. Needs 20261203000000_interests.sql to have run first.
--
-- The bug: a donor who tapped I'm Interested, saw the request marked
-- Fulfilled and answered No stayed hidden from search_donors(),
-- get_donor_phone() and new-request pushes until 3 hours after the tap.
-- docs/requirements.md says No returns the donor to their previous status
-- at once. Yes makes them Yellow, who may also appear in search.
--
-- The fix: the 3-hour part of response_blocks_donor() now only counts
-- while the response is unanswered. Everything else is the same as in
-- 20261203000000_interests.sql: same name, parameters, return type,
-- language, volatility (stable) and empty search_path. It was never
-- security definer, and it still isn't. Same as isInHiddenWindow() in
-- lib/utils/interest_rules.dart.
--
-- "create or replace" keeps the function's grants, so donor_is_blocked(),
-- express_interest() and search_donors() use the new rule without changes.

create or replace function public.response_blocks_donor(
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
    -- New: "p_answered_at is null", so an answer ends the 3 hours.
    (p_answered_at is null
      and now() >= p_tapped_at
      and now() < public.response_hidden_until(p_tapped_at, p_ended_early_at))
    or (p_answered_at is null
      and p_ended_early_at is null
      and now() >= p_ask_donated_at
      and now() < p_ask_donated_at + make_interval(hours => s.answer_wait_hours))
  from public.app_settings s;
$$;

-- Test (SQL Editor, after a donor taps I'm Interested and answers No
-- within 3 hours; replace the id):
--   select public.donor_is_blocked('<donor-user-id>');   -- false
--   select public.response_blocks_donor(now() - interval '1 hour',
--     now() - interval '10 minutes', null, now());       -- false
--   select public.response_blocks_donor(now() - interval '1 hour',
--     now() + interval '1 day', null, null);              -- true (unanswered)
