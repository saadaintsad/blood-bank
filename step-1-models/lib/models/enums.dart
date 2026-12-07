/// Small fixed sets of values used by the models.
library;

/// A donor's availability, from docs/requirements.md.
///
/// This is an "enhanced enum": each value carries its own label, so the
/// text shown to users is defined in one place.
enum DonorStatus {
  /// Green. Can donate now and appears in search.
  available('Available'),

  /// Yellow. Donated recently and is waiting out the gap between
  /// donations. Screens usually show "Available in X days" instead.
  recentlyDonated('Recently donated'),

  /// Red. Set by the donor (for example during exams). Hidden from search.
  notAvailable('Not available');

  const DonorStatus(this.label);

  /// Default text shown next to the status colour.
  final String label;
}

/// Where a blood request is in its life: Open → Fulfilled, or
/// Open → Cancelled (see "Blood requests" in docs/requirements.md).
enum RequestStatus {
  open('Open'),
  fulfilled('Fulfilled'),
  cancelled('Cancelled'),

  /// Shown, never saved by the app: an Open request 48 hours past the end
  /// of its required date counts as closed (utils/request_rules.dart).
  /// The database works it out the same way (request_is_live()), so
  /// nothing ever stores it.
  expired('Expired');

  const RequestStatus(this.label);

  final String label;
}

/// A donor's gender. It decides the waiting period between donations
/// (see utils/eligibility.dart), so registration asks for it.
enum Gender {
  male('Male'),
  female('Female'),
  other('Other');

  const Gender(this.label);

  /// Text shown on the gender buttons.
  final String label;
}

/// Where an entry in a donor's donation history came from.
enum DonationSource {
  /// The last donation date the donor gave when registering. It counts as
  /// the first entry in their history.
  registration('From registration'),

  /// A "Yes" to "Did you successfully donate blood?" after I'm Interested.
  interest('Through Reddify'),

  /// Added by the donor with Add donation.
  manual('Added by you');

  const DonationSource(this.label);

  /// Short text shown on the history row.
  final String label;
}

/// Which part of the world a news story is about. The Articles screen
/// uses it for the All / World / Bangladesh filter.
enum NewsScope {
  /// A story about blood donation anywhere in the world.
  world('World'),

  /// A story about blood donation in Bangladesh.
  national('Bangladesh');

  const NewsScope(this.label);

  /// Text shown on the filter chip and on each news card.
  final String label;
}

/// Whether a blood bank or blood service website is in Bangladesh or
/// abroad. The Articles screen groups its links by this.
enum LinkRegion {
  bangladesh('Bangladesh'),
  international('International');

  const LinkRegion(this.label);

  /// Heading shown above the group of links.
  final String label;
}

/// When a donation guide tip applies: before the donor gives blood or
/// after.
enum GuidePhase {
  before('Before you donate'),
  after('After you donate');

  const GuidePhase(this.label);

  /// Heading shown above the group of tips.
  final String label;
}

/// Whether a donation guide tip is something to do or something to avoid.
/// It is shown as a text label ("DO" / "AVOID") as well as an icon, so the
/// meaning never depends on colour alone.
enum GuideAdvice {
  doThis('DO'),
  avoid('AVOID');

  const GuideAdvice(this.label);

  /// Short label shown on the tip.
  final String label;
}
