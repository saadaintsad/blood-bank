/// A hospital from our own list (the `hospitals` table, seeded from
/// OpenStreetMap; sample ones in mock mode). Post Request offers these
/// in its hospital picker, and "Get directions" uses the coordinates.
class Hospital {
  const Hospital({
    required this.id,
    required this.name,
    required this.district,
    required this.latitude,
    required this.longitude,
    this.area,
  });

  final String id;
  final String name;

  /// A neighbourhood such as "Dhanmondi", or null when we don't know it.
  final String? area;

  final String district;
  final double latitude;
  final double longitude;

  /// What the picker shows: "Name · Area", or just the name. The area
  /// tells apart branches with similar names.
  String get label => area == null ? name : '$name · $area';
}
