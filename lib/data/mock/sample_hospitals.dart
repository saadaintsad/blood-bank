import '../../models/hospital.dart';

// SAMPLE DATA: made-up hospitals for mock mode. The names are fictional,
// but each point lies in the real neighbourhood named as its area, so
// "Get directions" opens a sensible spot on the map. In Supabase mode the
// real list comes from OpenStreetMap (the `hospitals` table).
//
// sample-hospital-1 ("Sample Hospital") is the hospital of request-1 in
// sample_requests.dart. One name has an apostrophe on purpose, so the
// picker and directions are tried with one.

const List<Hospital> sampleHospitals = [
  Hospital(
    id: 'sample-hospital-1',
    name: 'Sample Hospital',
    area: 'Dhanmondi',
    district: 'Dhaka',
    latitude: 23.7465,
    longitude: 90.3760,
  ),
  Hospital(
    id: 'sample-hospital-2',
    name: 'Sample Medical College Hospital',
    area: 'Shahbagh',
    district: 'Dhaka',
    latitude: 23.7389,
    longitude: 90.3958,
  ),
  Hospital(
    id: 'sample-hospital-3',
    name: "Sample Children's Hospital",
    area: 'Mohammadpur',
    district: 'Dhaka',
    latitude: 23.7662,
    longitude: 90.3589,
  ),
  Hospital(
    id: 'sample-hospital-4',
    name: 'Sample General Hospital',
    area: 'Mirpur',
    district: 'Dhaka',
    latitude: 23.8069,
    longitude: 90.3687,
  ),
  Hospital(
    id: 'sample-hospital-5',
    name: 'Sample Specialised Hospital',
    area: 'Uttara',
    district: 'Dhaka',
    latitude: 23.8759,
    longitude: 90.3795,
  ),
];
