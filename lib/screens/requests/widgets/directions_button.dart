import 'package:flutter/material.dart';

import '../../../models/blood_request.dart';
import '../../../utils/contact_launcher.dart';
import '../../../utils/directions.dart';
import '../../../widgets/app_button.dart';

/// "Get directions" on Request details: opens Google Maps with directions
/// from wherever the phone is to the request's hospital (see
/// directionsUri). Reddify itself never asks for the location.
class DirectionsButton extends StatelessWidget {
  const DirectionsButton({
    super.key,
    required this.request,
    this.openLink = openMaps,
  });

  final BloodRequest request;

  /// Opens the link and returns false if it couldn't. The app uses
  /// [openMaps]; tests pass a fake so no real map opens.
  final Future<bool> Function(Uri url) openLink;

  Future<void> _open(BuildContext context) async {
    // Read the messenger before the `await`: the context may be gone after.
    final messenger = ScaffoldMessenger.of(context);
    final opened = await openLink(directionsUri(request));
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Couldn't open Google Maps. Please try again."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: 'Get directions',
      icon: Icons.directions_outlined,
      // A second, quieter action: the screen's main one is I'm Interested
      // or Mark Fulfilled.
      variant: AppButtonVariant.outlined,
      onPressed: () => _open(context),
    );
  }
}
