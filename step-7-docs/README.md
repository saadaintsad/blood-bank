# Reddify

**Every drop finds its way.**

Reddify is a Flutter (Dart) Android app that connects people who urgently need blood with voluntary blood donors in their district in Bangladesh. It is a university mobile app course project, built one feature at a time.

## Features

- **Accounts:** log in with a Bangladeshi mobile number (`01XXXXXXXXX`) and a password. One account is both seeker and donor.
- **Donor profiles:** a multi-step registration (age 18–60, blood group, district and area, consent). Status is Green (available), Yellow (recently donated) or Red (set by the donor).
- **Find Blood:** search donors by blood group and district. Phone numbers show only to users with an open request.
- **Blood requests:** post a request (up to 3 open), close it as Fulfilled or Cancelled, and send an Emergency Alert once every 15 days.
- **"I'm Interested":** donors respond to requests and later answer "Did you donate?".
- **Push notifications:** new request, emergency, "Did you donate?" and request closed (Firebase Cloud Messaging, Android).
- **Articles:** blood donation news from the world and Bangladesh, links to blood banks, and a picture guide to what to do before and after donating.

## Tech

Flutter, Dart, Material 3, Provider, Supabase (auth, database, Row Level Security, Edge Functions) and Firebase Cloud Messaging.

## Run it

```sh
flutter pub get
flutter run -d chrome            # all mock data, no setup needed
flutter run -d chrome --dart-define-from-file=env.json   # with Supabase
flutter analyze
flutter test
```

Copy `env.example.json` to `env.json` and fill in your Supabase URL and anon key to use Supabase. Never commit `env.json`, and never use the service_role key in the app.

## More

- `docs/requirements.md`: every product rule.
- `docs/walkthrough.md`: the app end to end, as a story.
- `CLAUDE.md`: project guide and conventions.
