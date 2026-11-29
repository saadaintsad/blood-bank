import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/donor_registration_provider.dart';
import '../../../../theme/spacing.dart';
import '../../../../widgets/location_fields.dart';

/// District, area and optional extra details.
///
/// The fields themselves are the shared LocationFields widget, which Edit
/// profile uses too.
class LocationStep extends StatelessWidget {
  const LocationStep({super.key});

  @override
  Widget build(BuildContext context) {
    final registration = context.watch<DonorRegistrationProvider>();
    final showErrors = registration.showErrors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Seekers search for donors by district and area. Your area is '
          'shown, never your exact address.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        LocationFields(
          district: registration.district,
          area: registration.area,
          extraLocationDetails: registration.extraLocationDetails,
          districtError: showErrors ? registration.districtError : null,
          areaError: showErrors ? registration.areaError : null,
          onDistrictChanged: registration.setDistrict,
          onAreaChanged: registration.setArea,
          onExtraChanged: (value) => registration.extraLocationDetails = value,
        ),
      ],
    );
  }
}
