import 'package:flutter/material.dart';

import '../theme/spacing.dart';
import '../utils/constants.dart';
import '../utils/field_limits.dart';
import '../utils/validators.dart';
import 'app_text_field.dart';
import 'labelled_field.dart';
import 'privacy_note.dart';
import 'searchable_dropdown.dart';

/// District, area and optional extra details, used by donor registration
/// and Edit profile.
///
/// Dhaka donors pick their area from a list; everyone else types it. The
/// widget holds no state itself: the screen's provider keeps the values
/// and passes them in, and hears about changes through the callbacks.
class LocationFields extends StatelessWidget {
  const LocationFields({
    super.key,
    required this.district,
    required this.area,
    required this.extraLocationDetails,
    required this.onDistrictChanged,
    required this.onAreaChanged,
    required this.onExtraChanged,
    this.districtError,
    this.areaError,
  });

  final String? district;
  final String area;
  final String extraLocationDetails;
  final ValueChanged<String> onDistrictChanged;
  final ValueChanged<String> onAreaChanged;
  final ValueChanged<String> onExtraChanged;

  /// Errors for the pickers, or null to show none. The typed area field
  /// checks itself with a validator instead.
  final String? districtError;
  final String? areaError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabelledField(
          label: 'District',
          child: SearchableDropdown(
            options: bangladeshDistricts,
            selected: district,
            hint: 'Type or choose a district',
            icon: Icons.location_city_outlined,
            errorText: districtError,
            onSelected: onDistrictChanged,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _buildAreaField(),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'Extra details (optional)',
          hint: 'Road, block or a landmark',
          icon: Icons.signpost_outlined,
          initialValue: extraLocationDetails,
          maxLength: maxExtraLocationLength,
          onChanged: onExtraChanged,
          textInputAction: TextInputAction.done,
        ),
        const PrivacyNote('Private. Never shown to other users.'),
      ],
    );
  }

  Widget _buildAreaField() {
    if (district == 'Dhaka') {
      return LabelledField(
        label: 'Area',
        child: SearchableDropdown(
          // A new key when the district changes makes Flutter build a
          // fresh dropdown, so the old district's area doesn't linger.
          key: const ValueKey('dhaka-area'),
          options: dhakaAreas,
          selected: area.isEmpty ? null : area,
          hint: 'Type or choose an area',
          icon: Icons.place_outlined,
          errorText: areaError,
          onSelected: onAreaChanged,
        ),
      );
    }

    if (district == null) {
      return const LabelledField(
        label: 'Area',
        child: SearchableDropdown(
          options: [],
          selected: null,
          hint: 'Choose a district first',
          icon: Icons.place_outlined,
          enabled: false,
        ),
      );
    }

    return AppTextField(
      key: ValueKey('area-$district'),
      label: 'Area',
      hint: 'Area or neighbourhood',
      icon: Icons.place_outlined,
      initialValue: area,
      maxLength: maxAreaLength,
      onChanged: onAreaChanged,
      validator: (value) => Validators.requiredField(value, fieldName: 'Area'),
    );
  }
}
