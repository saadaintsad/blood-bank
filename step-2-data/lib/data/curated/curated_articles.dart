/// The hand-picked news stories and links shown on the Articles screen.
///
/// Every story is real: it has a link to the publisher, and the summary is
/// written in our own words (nothing is copied). Nothing here is invented.
/// There are no made-up statistics: every figure comes from the story
/// that is linked.
///
/// To add a story, copy one entry, change the fields and keep the list
/// newest first. Open the link in a browser before you commit it.
library;

import '../../models/blood_bank_link.dart';
import '../../models/enums.dart';
import '../../models/news_article.dart';

/// The day this list was last checked and updated. Shown on the News tab,
/// so readers know how fresh it is.
final DateTime curatedArticlesUpdatedOn = DateTime(2026, 12, 7);

/// News stories, newest first.
final List<NewsArticle> curatedNews = [
  NewsArticle(
    id: 'news-bd-du-drive',
    title: 'Free blood grouping and donation drive at Dhaka University',
    summary:
        'A student organisation held a free blood grouping and voluntary '
        'donation programme on the Dhaka University campus, with Badhan '
        'volunteers helping run the tests and collect blood. Organisers '
        'want students to know their blood group and to respond quickly '
        'in an emergency.',
    source: 'Bangladesh Pratidin',
    publishedOn: DateTime(2026, 11, 14),
    url: 'https://en.bd-pratidin.com/shuvosangho/2026/11/14/73365',
    scope: NewsScope.national,
  ),
  NewsArticle(
    id: 'news-bd-robi-drive',
    title: 'Record 132 donors at a Dhaka corporate blood drive',
    summary:
        'Robi Axiata held a donation drive at its Dhaka headquarters with '
        'the Bangladesh Thalassemia Foundation, marking National Voluntary '
        'Blood Donation Day. The 132 donors were its biggest turnout so '
        'far, and everyone also got free basic health screenings.',
    source: 'BSS',
    publishedOn: DateTime(2026, 11, 8),
    url: 'https://www.bssnews.net/others/443429',
    scope: NewsScope.national,
  ),
  NewsArticle(
    id: 'news-bd-national-day',
    title: 'Health minister urges more voluntary blood donation',
    summary:
        'At an event in Dhaka on 2 November, National Voluntary Blood '
        'Donation and Posthumous Eye Donation Day, the Health and Family '
        'Welfare Minister called for greater public awareness of '
        'voluntary blood donation, to prevent deaths caused by blood '
        'shortages.',
    source: 'Dhaka Tribune',
    publishedOn: DateTime(2026, 11, 2),
    url:
        'https://www.dhakatribune.com/bangladesh/health/423533/'
        'health-minister-calls-for-awareness-of-blood-eye',
    scope: NewsScope.national,
  ),
  NewsArticle(
    id: 'news-bd-dengue-shortage',
    title: "Dengue season puts pressure on Bangladesh's blood supply",
    summary:
        'A report says the demand for blood rises between August and '
        'October with dengue cases, while some regular voluntary donors '
        'are themselves ill with dengue or flu. Organisers say donation '
        'should continue steadily through the year, not only when a '
        'patient needs blood urgently.',
    source: 'Bangladesh Pratidin',
    publishedOn: DateTime(2026, 10, 23),
    url: 'https://en.bd-pratidin.com/special/2026/10/23/72300',
    scope: NewsScope.national,
  ),
  NewsArticle(
    id: 'news-aabb-income-gap',
    title: 'Voluntary donation gap between rich and poor countries',
    summary:
        "AABB's summary of the WHO report says voluntary donors give "
        '98.4% of blood in high-income countries but 63.4% in low-income '
        'ones. It adds that 59 countries still rely on family replacement '
        'or paid donors for more than half of their blood.',
    source: 'AABB',
    publishedOn: DateTime(2026, 6, 17),
    url:
        'https://www.aabb.org/news-resources/news/article/2026/06/17/'
        'voluntary-donations-now-account-for-more-than-85--of-global-'
        'blood-collections--who-reports',
    scope: NewsScope.world,
  ),
  NewsArticle(
    id: 'news-bd-quantum-wbdd',
    title: 'Over 800 young voluntary donors honoured in Dhaka',
    summary:
        'For World Blood Donor Day, the Quantum Foundation thanked more '
        'than 800 young voluntary donors at an event where a regular '
        'recipient living with thalassaemia and a donor who has given '
        'blood 57 times shared their stories.',
    source: 'Bangladesh Post',
    publishedOn: DateTime(2026, 6, 14),
    url: 'https://bangladeshpost.net/posts/over-800-voluntary-blood-donors-honoured-170010',
    scope: NewsScope.national,
  ),
  NewsArticle(
    id: 'news-who-wbdd-2026',
    title: 'World Blood Donor Day 2026: "One Drop of Humanity"',
    summary:
        'On 14 June, WHO and its partners marked World Blood Donor Day '
        'with a campaign that thanks voluntary unpaid donors and urges '
        'young people to become the next generation of regular donors.',
    source: 'World Health Organization',
    publishedOn: DateTime(2026, 6, 14),
    url: 'https://www.who.int/campaigns/world-blood-donor-day/2026',
    scope: NewsScope.world,
  ),
  NewsArticle(
    id: 'news-who-report-2026',
    title: 'WHO report: most blood now comes from voluntary donors',
    summary:
        "WHO's global status report, published before World Blood Donor "
        'Day, found that more than 85% of blood donations worldwide now '
        'come from voluntary unpaid donors. It also warns that access to '
        'safe blood is still uneven, with shortages in lower-income '
        'countries. The data comes from 168 countries.',
    source: 'UN News',
    publishedOn: DateTime(2026, 6, 12),
    url: 'https://news.un.org/en/story/2026/06/1167703',
    scope: NewsScope.world,
  ),
];

/// Blood banks and donor organisations. Reddify does not run any of them.
final List<BloodBankLink> curatedBloodBankLinks = [
  const BloodBankLink(
    id: 'link-badhan',
    name: 'Badhan',
    description:
        'A student-led voluntary blood donors organisation, founded at the '
        'University of Dhaka in 1997. It offers free blood group testing '
        'and helps patients find donors.',
    url: 'https://badhan.org/',
    region: LinkRegion.bangladesh,
  ),
  const BloodBankLink(
    id: 'link-bdrcs',
    name: 'Bangladesh Red Crescent Society',
    description:
        'Runs blood banks and collection centres, and takes voluntary, '
        'non-remunerated donations.',
    url: 'https://donate.bdrcs.org/?p=4534',
    region: LinkRegion.bangladesh,
  ),
  const BloodBankLink(
    id: 'link-who-blood-safety',
    name: 'WHO: Blood safety and availability',
    description:
        "The World Health Organization's facts on blood safety, who "
        'donates, and how national blood systems work.',
    url:
        'https://www.who.int/news-room/fact-sheets/detail/'
        'blood-safety-and-availability',
    region: LinkRegion.international,
  ),
  const BloodBankLink(
    id: 'link-who-wbdd',
    name: 'WHO: World Blood Donor Day',
    description:
        'The yearly global campaign on 14 June that thanks voluntary '
        'donors.',
    url: 'https://www.who.int/campaigns/world-blood-donor-day/2026',
    region: LinkRegion.international,
  ),
  const BloodBankLink(
    id: 'link-red-cross-us',
    name: 'American Red Cross: Blood donation',
    description:
        'Plain guidance on who can give blood and what to expect when you '
        'donate.',
    url: 'https://www.redcrossblood.org/',
    region: LinkRegion.international,
  ),
  const BloodBankLink(
    id: 'link-nhsbt',
    name: 'NHS Blood and Transplant (UK)',
    description:
        "The UK's blood service. Reddify's waiting periods between "
        'donations follow its guidance.',
    url: 'https://www.blood.co.uk/',
    region: LinkRegion.international,
  ),
];
