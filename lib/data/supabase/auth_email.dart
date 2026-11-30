/// Supabase signs people in with an email address, but Reddify users only
/// have a mobile number. So each number gets a made-up address on our own
/// domain, e.g. 01712345678 → 01712345678@reddify.app. No email is ever
/// sent to it (email confirmation is off).
///
/// The database trigger reads the number back from the part before the
/// "@" (see supabase/migrations), so the two must always agree.
const String authEmailDomain = 'reddify.app';

/// The login email for a number already normalized to 01XXXXXXXXX
/// (see normalizeBangladeshiPhone in utils/phone_number.dart).
String authEmailForPhone(String normalizedPhone) {
  return '$normalizedPhone@$authEmailDomain';
}

/// The mobile number inside a login email, or null if [email] is not one
/// of ours.
String? phoneFromAuthEmail(String? email) {
  if (email == null || !email.endsWith('@$authEmailDomain')) return null;
  return email.substring(0, email.length - authEmailDomain.length - 1);
}
