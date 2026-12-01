// send-push: sends the push notifications waiting in public.push_events.
//
// Who calls it: only the database (pg_net, from a trigger or the
// every-minute pg_cron job), with the shared secret in the x-push-secret
// header. Deployed with --no-verify-jwt because Supabase's own JWT check
// would let anyone with the public anon key in; the secret is the real
// lock.
//
// It takes no input. It claims the queued events, sends each to the
// tokens the database chose, deletes tokens FCM says are dead and marks the
// events sent. So even a call with the right secret can only deliver real
// events, once each.
//
// Secrets it reads (set with `npx supabase secrets set ...`):
//   PUSH_WEBHOOK_SECRET       the same value as Vault's push_webhook_secret
//   FIREBASE_SERVICE_ACCOUNT  the Firebase service-account JSON
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided by Supabase.

import { createClient } from "jsr:@supabase/supabase-js@2";
import { createSender } from "./fcm.ts";
import { messageFor, type PushEvent } from "./messages.ts";

// Events per claim, tokens sent at the same time, and claims per call (so
// one call can't run forever; the cron job picks up the rest next minute).
const batchSize = 20;
const parallelSends = 20;
const maxRounds = 10;

// Compares in constant time, so the time taken doesn't reveal how many
// leading characters of a guess were right.
function sameSecret(given: string, expected: string): boolean {
  const a = new TextEncoder().encode(given);
  const b = new TextEncoder().encode(expected);
  let diff = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) {
    diff |= (a[i] ?? 0) ^ b[i];
  }
  return diff === 0;
}

Deno.serve(async (request) => {
  const expected = Deno.env.get("PUSH_WEBHOOK_SECRET") ?? "";
  const given = request.headers.get("x-push-secret") ?? "";
  if (request.method !== "POST" || expected.length < 32 ||
      !sameSecret(given, expected)) {
    return new Response("Forbidden", { status: 403 });
  }

  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  let sentEvents = 0;
  let sentPushes = 0;

  for (let round = 0; round < maxRounds; round++) {
    const { data, error } = await db.rpc("claim_push_events", {
      p_limit: batchSize,
    });
    if (error) {
      console.error("claim_push_events failed", error.message);
      return new Response("Claim failed", { status: 500 });
    }
    const events = (data ?? []) as PushEvent[];
    if (events.length === 0) break;
    const eventIds = events.map((e) => e.event_id);

    // Sign in to Google once per round. If that fails, give the events back
    // to be tried again later (up to 5 tries).
    let send: Awaited<ReturnType<typeof createSender>>;
    try {
      send = await createSender();
    } catch (e) {
      const message = e instanceof Error ? e.message : String(e);
      console.error("FCM sign-in failed", message);
      await db.rpc("release_push_events", {
        p_event_ids: eventIds,
        p_error: message,
      });
      return new Response("FCM sign-in failed", { status: 500 });
    }

    const deadTokens: string[] = [];
    let failed = 0;

    // Every (event, token) pair, sent [parallelSends] at a time.
    const jobs = events.flatMap((event) => {
      const message = messageFor(event);
      return event.tokens.map((token) => ({ token, message }));
    });
    for (let i = 0; i < jobs.length; i += parallelSends) {
      const chunk = jobs.slice(i, i + parallelSends);
      const results = await Promise.all(
        chunk.map((job) => send(job.token, job.message)),
      );
      results.forEach((result, j) => {
        if (result === "sent") sentPushes++;
        if (result === "dead_token") deadTokens.push(chunk[j].token);
        if (result === "failed") failed++;
      });
    }

    if (deadTokens.length > 0) {
      await db.rpc("delete_device_tokens", { p_tokens: deadTokens });
    }
    // Marked sent even when a few tokens failed: sending again would
    // repeat the push on every phone that already got it.
    await db.rpc("finish_push_events", {
      p_event_ids: eventIds,
      p_error: failed > 0 ? `${failed} sends failed` : null,
    });
    sentEvents += events.length;
  }

  return Response.json({ events: sentEvents, pushes: sentPushes });
});
