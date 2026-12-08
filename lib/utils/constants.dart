/// App-wide constant values: names and fixed lists.
///
/// Spacing, corner radius and sizes are design values, so they live in
/// theme/spacing.dart instead.
library;

/// Text that appears in many places.
class AppStrings {
  AppStrings._();

  static const String appName = 'Reddify';
  static const String tagline = 'Every drop finds its way.';

  /// Articles (tips and news) on Bangladesh's government blood bank site,
  /// linked from Home.
  static const String bloodBankArticlesUrl =
      'https://www.bloodbank.org.bd/blog';

  /// The hospital list comes from OpenStreetMap, whose licence (ODbL)
  /// asks us to credit it. Shown under the hospital picker.
  static const String osmAttribution =
      'Hospital data © OpenStreetMap contributors';

  /// Where the credit links to: OpenStreetMap's copyright page.
  static const String osmCopyrightUrl =
      'https://www.openstreetmap.org/copyright';
}

/// The eight ABO/Rh blood groups.
///
/// We store a plain hyphen ("A-") because it is easy to type and to save in
/// a database later. BloodGroupBadge shows it with a proper minus sign.
const List<String> bloodGroups = [
  'A+',
  'A-',
  'B+',
  'B-',
  'O+',
  'O-',
  'AB+',
  'AB-',
];

/// All 64 districts of Bangladesh, in alphabetical order, using the
/// current official English spellings.
const List<String> bangladeshDistricts = [
  'Bagerhat',
  'Bandarban',
  'Barguna',
  'Barishal',
  'Bhola',
  'Bogura',
  'Brahmanbaria',
  'Chandpur',
  'Chapainawabganj',
  'Chattogram',
  'Chuadanga',
  "Cox's Bazar",
  'Cumilla',
  'Dhaka',
  'Dinajpur',
  'Faridpur',
  'Feni',
  'Gaibandha',
  'Gazipur',
  'Gopalganj',
  'Habiganj',
  'Jamalpur',
  'Jashore',
  'Jhalokathi',
  'Jhenaidah',
  'Joypurhat',
  'Khagrachhari',
  'Khulna',
  'Kishoreganj',
  'Kurigram',
  'Kushtia',
  'Lakshmipur',
  'Lalmonirhat',
  'Madaripur',
  'Magura',
  'Manikganj',
  'Meherpur',
  'Moulvibazar',
  'Munshiganj',
  'Mymensingh',
  'Naogaon',
  'Narail',
  'Narayanganj',
  'Narsingdi',
  'Natore',
  'Netrokona',
  'Nilphamari',
  'Noakhali',
  'Pabna',
  'Panchagarh',
  'Patuakhali',
  'Pirojpur',
  'Rajbari',
  'Rajshahi',
  'Rangamati',
  'Rangpur',
  'Satkhira',
  'Shariatpur',
  'Sherpur',
  'Sirajganj',
  'Sunamganj',
  'Sylhet',
  'Tangail',
  'Thakurgaon',
];

/// Common areas (thanas and neighbourhoods) of Dhaka, in alphabetical
/// order. Donors in Dhaka pick from this list; donors in other districts
/// type their area, because a list for every district would be huge.
const List<String> dhakaAreas = [
  'Adabor',
  'Azimpur',
  'Badda',
  'Banani',
  'Bangshal',
  'Baridhara',
  'Bashundhara',
  'Cantonment',
  'Dakshinkhan',
  'Demra',
  'Dhanmondi',
  'Gendaria',
  'Gulshan',
  'Hazaribagh',
  'Jatrabari',
  'Kafrul',
  'Kalabagan',
  'Kamrangirchar',
  'Khilgaon',
  'Khilkhet',
  'Kotwali',
  'Lalbagh',
  'Malibagh',
  'Mirpur',
  'Mohakhali',
  'Mohammadpur',
  'Motijheel',
  'Nilkhet',
  'Pallabi',
  'Paltan',
  'Ramna',
  'Rampura',
  'Sabujbagh',
  'Shahbagh',
  'Shyamoli',
  'Shyampur',
  'Sutrapur',
  'Tejgaon',
  'Turag',
  'Uttara',
  'Uttarkhan',
  'Wari',
];
