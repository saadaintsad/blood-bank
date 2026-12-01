// The text of each push, from the event the database queued.
//
// `data.type` and `data.request_id` tell the app which screen to open on a
// tap (lib/models/push_message.dart reads them). Keep the type names the
// same as push_events.kind in the SQL.

import type { FcmMessage } from "./fcm.ts";

export interface PushEvent {
  event_id: number;
  kind: string;
  request_id: string;
  blood_group: string;
  units_needed: number;
  hospital: string;
  district: string;
  required_date: string; // "2026-12-05"
  tokens: string[];
}

// A real minus sign (−), like the blood group stamps in the app.
function group(bloodGroup: string): string {
  return bloodGroup.replace("-", "−");
}

function units(count: number): string {
  return count === 1 ? "1 unit" : `${count} units`;
}

// Today's date in Bangladesh as "YYYY-MM-DD" (Dhaka is UTC+6 all year).
function todayInDhaka(now: Date): string {
  return new Date(now.getTime() + 6 * 60 * 60 * 1000)
    .toISOString()
    .slice(0, 10);
}

const months = [
  "Jan", "Feb", "Mar", "Apr", "May", "Jun",
  "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];

/** "today", "tomorrow" or "on 5 Dec". */
export function whenNeeded(requiredDate: string, now = new Date()): string {
  const today = todayInDhaka(now);
  const dayMs = 24 * 60 * 60 * 1000;
  const days = Math.round(
    (Date.parse(requiredDate) - Date.parse(today)) / dayMs,
  );
  if (days <= 0) return "today";
  if (days === 1) return "tomorrow";
  const [, month, day] = requiredDate.split("-").map(Number);
  return `on ${day} ${months[month - 1]}`;
}

export function messageFor(event: PushEvent, now = new Date()): FcmMessage {
  const data = { type: event.kind, request_id: event.request_id };
  const g = group(event.blood_group);
  const place = `${event.hospital}, ${event.district}`;

  switch (event.kind) {
    case "new_request":
      return {
        title: `${g} blood needed`,
        body: `${place} · ${units(event.units_needed)} · needed ${
          whenNeeded(event.required_date, now)
        }`,
        data,
      };
    case "emergency":
      return {
        title: `Emergency: ${g} blood needed`,
        body: `${place}. Can you help or share?`,
        data,
      };
    case "closed_ask":
      return {
        title: `${g} request closed`,
        body: "This request was closed by the seeker. Did you donate? " +
          "Answer on your Dashboard.",
        data,
      };
    case "donate_question":
      return {
        title: "Did you donate?",
        body: `Did you successfully donate blood at ${event.hospital}? ` +
          "Answer on your Dashboard.",
        data,
      };
    case "donate_reminder":
      return {
        title: "Reminder: did you donate?",
        body: `Did you successfully donate blood at ${event.hospital}? ` +
          "Answer on your Dashboard.",
        data,
      };
    default: // "request_closed"
      return {
        title: `${g} request closed`,
        body: "This request was closed by the seeker.",
        data,
      };
  }
}
