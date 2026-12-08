/// The Google Maps link behind "Get directions" on Request details.
library;

import '../models/blood_request.dart';

/// A Google Maps directions link to [request]'s hospital.
///
/// With a hospital from our list it goes to the exact point
/// ("23.7465,90.376"). For a typed-in name it searches for
/// "name, district" instead, and Maps finds the place itself.
///
/// No origin is given: Maps starts from the phone's own location, so
/// Reddify never needs the location permission. On Android this link
/// opens the Google Maps app; elsewhere it opens maps in the browser.
/// (These "Maps URLs" are free and need no API key.)
Uri directionsUri(BloodRequest request) {
  final latitude = request.hospitalLatitude;
  final longitude = request.hospitalLongitude;
  final destination = latitude != null && longitude != null
      ? '$latitude,$longitude'
      : '${request.hospital}, ${request.district}';

  // queryParameters encodes spaces, commas and apostrophes for us.
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': destination,
  });
}
