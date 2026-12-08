# Reddify – project guide for Claude Code

## What this is
Reddify (tagline "Every drop finds its way.") is a Flutter (Dart) Android app that connects blood seekers with voluntary donors in Bangladesh. It is a university mobile app course project. It is modelled on Bangladesh's government blood bank website (bloodbank.org.bd) and similar local blood donation apps, so it should feel close to apps people already know, only clearer and more polished.

- Full rules: `docs/requirements.md`. How the app behaves end to end: `docs/walkthrough.md`.
  Read both before building any screen. If a screen needs a rule that isn't in them, ask me; don't invent one.
- Product record for the impeccable skill: `PRODUCT.md`.
- Target users: blood seekers (patients and families), voluntary donors (students and young adults), general users.
- On-screen name is always `AppStrings.appName` ("Reddify"). Never hardcode "Blood Bank" in the UI.

## Current phase: backend, one feature at a time
- The UI is built. Features now move from mock to Supabase one repository at a time; screens don't change.
- Done: **step 1, Supabase Auth** (`SupabaseAuthRepository` + `profiles` table), **step 2, donor profiles and donations** (`SupabaseDonorRepository`, `SupabaseDonationRepository`; `donor_profiles`, `donations`, `app_settings`, `blood_compatibility`, `search_donors()`), **step 3, blood requests** (`SupabaseRequestRepository`; `blood_requests`, `emergency_alerts`, `get_seeker_phone()`, `get_donor_phone()`, `send_emergency_alert()`, `donations.request_id`) **step 4, "I'm Interested" and "Did you donate?"** (`SupabaseInterestRepository`; `donor_responses`, `express_interest()`, `get_interested_donors()`, `answer_donate_question()`, a close trigger on `blood_requests`) and **step 5, push notifications** (FCM, Android only; `device_tokens`, `push_events` outbox, Edge Function `send-push`, pg_cron job `reddify-push`).
- Requests in Supabase: `contact_phone` can't be read directly (column rights); expiry is computed on read (`request_is_live()` in SQL, `isLive()` in Dart), never stored. Max live requests, days ahead and the emergency cooldown live in both `app_settings` and `utils/request_rules.dart` / `emergency_rules.dart`. Text limits match the SQL checks (`utils/field_limits.dart`, `request_rules.dart`).
- Donor status in Supabase: only Red is stored (`is_available = false`); Green/Yellow are computed on read from `last_donation_date` + gender (`donor_status()` in SQL, `startingStatus` in Dart). Age and waiting days live in both `app_settings` and `utils/eligibility.dart`; change both together. Other users see donors only through `search_donors()`.
- Responses in Supabase: nobody writes `donor_responses` directly; the functions check every rule with the same messages as the mock. The 3-hour window and the 24-hour wait are computed on read (`donor_is_blocked()` in SQL, `blocksDonor()` in Dart), and `search_donors()` / `get_donor_phone()` leave blocked donors out. Closing a request updates its responses in a trigger (`apply_request_close_to_responses`, same rule as `MockStore.applyRequestClosed`). 'interest' donations are inserted only by `answer_donate_question()`; the app may insert 'manual' only. A Yes date can't be before the tap day (`interestDonationDateError`). The hours live in both `app_settings` and `interest_rules.dart` / `donate_question_rules.dart`.
- Push in Supabase: triggers and the every-minute cron job only queue `push_events` (kind + id); the `send-push` Edge Function (`supabase/functions/send-push/`, deployed with `--no-verify-jwt`) claims them, picks recipients in SQL (`push_recipients()`) and sends FCM HTTP v1. The database calls it through pg_net with the `x-push-secret` header; the secret is in Vault (`push_webhook_secret`, `push_function_url`) and in the function secret `PUSH_WEBHOOK_SECRET`. `FIREBASE_SERVICE_ACCOUNT` is a function secret. Never put either in code. The app saves its token with `register_device_token()` after login and removes it with `remove_device_token()` on logout (`FcmPushNotifications`, wired through `AuthProvider`). Chrome and mock mode use `MockPushNotifications` (nothing arrives). `PushMessageListener` shows a snackbar for pushes while the app is open and opens Request details or the Dashboard on a tap (`push_routing.dart`). Push kinds in SQL `push_events.kind`, `models/push_message.dart` and `send-push/messages.ts` must match. The reminder hours live only in `app_settings.donate_reminder_hours`.
- Hospitals (after step 5): our own list, no Google Places. `hospitals` table (readable by everyone incl. anon, no write rights: Dashboard only), seeded from OpenStreetMap by `tool/fetch_hospitals.py` into `20261208000001_hospitals_seed.sql` (generated; rerun the script, don't hand-edit; every OSM string goes through `sql_text()`, run `python tool/fetch_hospitals.py --self-test`). `blood_requests.hospital_id` is nullable ("Other" = typed name); the trigger `check_request_hospital()` checks the district and copies the listed name into `hospital`. `requestColumns` embeds `hospitals(latitude, longitude)` for "Get directions" (`utils/directions.dart`, Google Maps URL, no location permission). Post Request: District comes before Hospital (`HospitalPicker`). Show "Hospital data © OpenStreetMap contributors" (`AppStrings.osmAttribution`) wherever the list is shown. Mock mode: 5 fictional sample hospitals at real Dhaka coordinates (`sample_hospitals.dart`); `request-1` is linked to "Sample Hospital".
- All data goes through repository interfaces in `lib/data/repositories/`: mocks in `lib/data/mock/`, Supabase versions in `lib/data/supabase/`. Keep the mocks; the tests use them.
- **Mock or Supabase:** `BackendConfig` (`data/backend_config.dart`). With `--dart-define-from-file=env.json` (SUPABASE_URL, SUPABASE_ANON_KEY; gitignored, template `env.example.json`) accounts are Supabase; without it everything is mock. VS Code: "Reddify (Supabase, Chrome)" / "Reddify (mock, Chrome)" in `.vscode/launch.json`. Never hard-code the keys; never use the service_role key.
- **Supabase mode vs mock mode:** in Supabase mode accounts, donor profiles, donations, requests and "I'm Interested" responses are all real and survive a reload; nothing reads `MockStore`. Sample accounts, donors, requests and responses exist only in mock mode. `MockInterestRepository` still takes optional `RequestRepository` / `DonorRepository` / `DonationRepository` params (tests mix repositories with them). AuthProvider decides `isDonor` from `DonorRepository.getProfile`.
- SQL lives in `supabase/migrations/` (timestamped files), which I run in the Supabase SQL Editor. Every table gets RLS.
- Supabase settings: email confirmation off, magic links off, require current password on, minimum password length 8 (matches `Validators.password`). Logins use `<01XXXXXXXXX>@reddify.app` (`data/supabase/auth_email.dart`).
- State management: Provider (approved in this file, but tell me when you add it to `pubspec.yaml`).
- Mock data must read as clearly fictional sample data. No invented statistics, testimonials or partner hospitals.
- I preview in Chrome (`flutter run -d chrome`): `PhoneFrame` shows the app 430 px wide on wide screens. I take a screenshot of each screen.

## Folder structure (keep to this)
```
lib/
  main.dart
  app.dart                  # MaterialApp, theme, routes
  theme/                    # colors.dart, text_styles.dart, spacing.dart, app_theme.dart
  models/                   # user.dart, donor.dart, blood_request.dart, donation.dart, enums.dart
  data/
    repositories/           # abstract interfaces
    mock/                   # mock implementations + sample data
    supabase/               # Supabase implementations
  providers/                # ChangeNotifier classes
  screens/
    auth/                   # login, seeker_signup, donor_registration/
    home/
    dashboard/
    search/
    requests/
    donor/
    profile/
  widgets/                  # shared widgets: buttons, donor_card, status_chip, blood_group_badge, ...
  utils/                    # validators (BD phone 01XXXXXXXXX), blood compatibility, eligibility dates
```
- One screen per file. One public widget per file in `widgets/`. A screen's private sub-widgets may live in `screens/<area>/widgets/`.
- No big widgets, models or mock data inside screen files; screen files are for layout.
- No file over ~300 lines; split into widgets instead.

## Design rules
- Use only colors, text styles and spacing from `lib/theme/`. No hard-coded colors or font sizes in screens.
- Status colors: Green = Available, Yellow = Recently donated, Red = Not available. Always show a text label too,
  never color alone. The status red must look clearly different from the brand crimson.
- Primary action on a screen is a full-width red button; secondary actions are outlined.
- Every list screen needs empty, loading and error states.
- Minimum tap target 48 dp. Support small Android screens (360 dp wide); check 360 and 390 widths.
- Material 3 components (NavigationBar, chips, snackbars, dialogs) themed through `app_theme.dart`.
- Never use network images. Use icons, illustrations built from Flutter widgets, and initial-letter avatars.

### Design direction: "Donor Card Stamp" (chosen with the impeccable skill)
The look comes from the printed donor cards that campus blood clubs hand out: **the blood group is a stamp, not a pill.**
- Crimson `#A3122A` for primary actions, stamps and the app bar / top band. Card-stock background `#F4F1EC`. Card surface `#FFFDF9` with a 1 px warm border (`#E5DED5`). Slate ink `#1E2326` for text.
- Type: Archivo via google_fonts. Pick Material roles from `Theme.of(context).textTheme`; don't hand-pick sizes.
- Blood group: always `BloodGroupBadge`, in the same fixed-size square at the start of a row. Use the large tilted stamp at most once per screen.
- Signature layout: a crimson band at the top with one `RaisedCard` overlapping its bottom edge (Home hero, Login).
- Generous spacing, rounded cards, WCAG AA contrast.
- Use `docs/inspiration.pdf` for inspiration only. Don't copy it; improve on it.
- Status: `StatusChip` with `DonorStatus` (`models/enums.dart`) and the `AppColors.status…` tokens. The status red is a bright scarlet, never the brand crimson.
- Full direction contract: `.impeccable/surfaces/lib.md`. Where it conflicts with this file, this file wins.
- Use the impeccable skill for design work. Its final review and DESIGN.md are still pending.

## Working rules
- Before a new feature, show me a short plan (screens, widgets, files) and wait for my OK.
- **After every task, run `flutter analyze` and `flutter test` and fix all errors before reporting done.**
- Then give me a short walkthrough of the new files and the main Flutter concepts used.
- New logic in `utils/`, `providers/` or `data/` gets unit tests in `test/` (same folder layout).
- Explain any Flutter concept I might not know in a short comment or in your reply. I'm learning Flutter.
- Beginner-readable code: clear names, short comments explaining *why*, `const` constructors, nothing clever.
- Don't add packages without asking. Currently in use: google_fonts, provider, url_launcher (Call / SMS / Maps), supabase_flutter, firebase_core, firebase_messaging (push, Android only). Dev only: flutter_launcher_icons (app icons).

## Conventions already in the code
- `utils/constants.dart` holds app strings (`AppStrings`), `bloodGroups` and `bangladeshDistricts`. Spacing, radius and sizes live in `theme/spacing.dart`.
- Phone numbers: users may type `01…`, `+8801…` or `8801…`; `normalizeBangladeshiPhone()` (`utils/phone_number.dart`) turns them into the stored `01XXXXXXXXX`. Always normalize before saving or sending.
- Fixed screen copy (not data) may live next to its screen, e.g. `screens/home/home_content.dart`. Anything that will come from Supabase goes through `data/repositories/`.
- Mock login starts with the sample accounts in `data/mock/sample_users.dart` (`01700000001` Sample Seeker, `01700000002` Sample Donor, `01700000003` Sample Requester with an open B+ Dhaka request; password `demo1234`). Find Blood shows donors' phone numbers only to users with an open request. 15 sample donors live in `data/mock/sample_donors.dart`; their dates count back from `MockStore.today`. Accounts created in the app also work until the page reloads.
- Sample requests and responses live in `data/mock/sample_requests.dart` (mock mode only). `request-1` (Sample Requester, B+, Dhaka, needed tomorrow) already has Nusrat and Mitu as interested donors, tapped 5 h and 4 h before `MockStore.now`, so their 3-hour windows are over and they still show in Find Blood. `request-2` (owned by sample donor Farhana, A−, Dhaka) gives Sample Donor (O+) a request they can't give to, so Open Requests shows one compatible and one incompatible request. Tests move time forward with `store.now = ...`.
- Named routes: names in `utils/app_routes.dart` (`AppRoutes`), route table in `app.dart`. The bottom tabs (Home, Find Blood, Requests, Dashboard) have no route of their own; there is no "Coming soon" placeholder any more.
- Mock repositories share one in-memory `MockStore` (`data/mock/mock_store.dart`), created once in `app.dart` and passed to every mock repository. That is how an account made on sign-up can log in later, and how a donor profile saved by `MockDonorRepository` makes `MockAuthRepository` return `isDonor: true`. New mock repositories read and write the same store; tests create a fresh `MockStore()` each time.
- `request-3` (fulfilled, owned by sample donor Karim) has an unanswered "Did you donate?" from Sample Donor that is already past its 24 h wait, so Sample Donor's Dashboard shows the question but they can still respond to `request-1`. Each sample donor's `lastDonationDate` is seeded as a `registration` entry in their donation history.
- "Did you donate?" rules live in `utils/donate_question_rules.dart`. While a question is due and less than 24 h old, the donor is hidden from Find Blood and can't tap I'm Interested (`blockingResponseOf`). Yes and Add donation both go through `MockStore.recordDonation`, which keeps Red if the donor set it.
- `AppUser.isDonor` decides donor-only UI (Sample Donor is a donor, Sample Seeker is not).
- Navigation: `AppRoutes.home` is `RootScreen`: logged out it shows Home; logged in it shows `MainShell`, with bottom tabs Home · Find Blood · Requests · Dashboard. Requests shows My Requests, and donors also get a "My Requests | Open Requests" TabBar (Open Requests lists their district). Switch tabs with `showTab(context, AppTab…)` (`utils/navigation.dart`, `MainTabProvider`), never by pushing those routes. Each tab is rebuilt fresh on every select. Profile and Settings (Change password, Log out) are opened from the Dashboard's profile card and its gear icon.
- Providers made per screen or per tab live in `lib/app_pages.dart` and extend `SafeChangeNotifier`, so late loads after a tab switch don't crash.

## Next tasks (agreed, not started)
- Agree the next task before starting.

## Commands
```sh
flutter run -d chrome   # preview in Chrome (430 px phone frame), all mock
flutter run -d chrome --dart-define-from-file=env.json   # with Supabase
flutter analyze         # must pass after every task
flutter test            # must pass after every task
flutter run -d <phone> --dart-define-from-file=env.json   # Android, with push
npx supabase functions deploy send-push --no-verify-jwt   # after editing the function
python tool/generate_icons.py && dart run flutter_launcher_icons   # rebuild app + notification icons
```
