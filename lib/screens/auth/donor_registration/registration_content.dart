/// Fixed text used by the donor registration screens.
///
/// It is screen copy, not data, so it lives next to the screen instead of
/// in a repository.
library;

/// The consent message, word for word from "Donor registration and
/// profile" in docs/requirements.md. Donors must agree to finish.
/// "Available or waiting to donate again" means Green or Yellow; the app
/// never shows those colour names as words.
const String donorConsentText =
    'Your name, blood group, area and availability will be visible to '
    'Reddify users. Your phone number will be visible to users with an '
    'active blood request while you are available or waiting to donate '
    'again.';
