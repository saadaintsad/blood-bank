import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/post_request_provider.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../utils/constants.dart';
import '../../../utils/contact_launcher.dart';
import '../../../utils/request_rules.dart';
import '../../../utils/validators.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/labelled_field.dart';

/// The value of the "Other (type the name)" entry. Hospital ids are
/// UUIDs or 'sample-hospital-N', so this can never clash with one.
const String _otherValue = 'other';

/// The Hospital field on Post Request. It depends on the district:
///
/// * no district yet: a disabled picker saying to choose one first;
/// * loading: a small spinner;
/// * the district has hospitals on our list: a picker you can type into,
///   with "Other (type the name)" always at the end, which adds a name box;
/// * no list for the district (or it failed to load): just the name box.
///
/// The state is in PostRequestProvider.
class HospitalPicker extends StatelessWidget {
  const HospitalPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final post = context.watch<PostRequestProvider>();
    final errorText = post.showErrors ? post.hospitalError : null;

    if (post.district == null) {
      return LabelledField(
        label: 'Hospital',
        child: DropdownMenu<String>(
          enabled: false,
          expandedInsets: EdgeInsets.zero,
          hintText: 'Choose the district first',
          leadingIcon: const Icon(Icons.local_hospital_outlined),
          dropdownMenuEntries: const [],
        ),
      );
    }

    if (post.isLoadingHospitals) {
      return LabelledField(
        label: 'Hospital',
        errorText: errorText,
        child: const _LoadingRow(),
      );
    }

    if (!post.showsHospitalList) {
      // No list here: type the name, as before the list existed.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HospitalNameField(label: 'Hospital', post: post),
          _Note(
            post.hospitalsFailed
                ? "Couldn't load the hospital list. Type the name instead."
                : 'No hospital list for ${post.district} yet. Type the name.',
          ),
        ],
      );
    }

    final selected = post.isOtherHospital
        ? _otherValue
        : post.selectedHospital?.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabelledField(
          label: 'Hospital',
          errorText: errorText,
          child: DropdownMenu<String>(
            // A new key per district starts a fresh picker, so the text
            // of a hospital from the previous district doesn't stay.
            key: ValueKey(post.district),
            initialSelection: selected,
            expandedInsets: EdgeInsets.zero,
            enableFilter: true,
            requestFocusOnTap: true,
            menuHeight: 320,
            hintText: 'Type or choose a hospital',
            leadingIcon: const Icon(Icons.local_hospital_outlined),
            filterCallback: _filter,
            dropdownMenuEntries: [
              for (final hospital in post.hospitalChoices)
                DropdownMenuEntry(
                  value: hospital.id,
                  label: hospital.label,
                  // Long names wrap to two lines instead of running off.
                  labelWidget: Text(
                    hospital.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const DropdownMenuEntry(
                value: _otherValue,
                label: 'Other (type the name)',
                leadingIcon: Icon(Icons.edit_outlined),
              ),
            ],
            onSelected: (value) {
              if (value == null) return;
              if (value == _otherValue) {
                post.chooseOtherHospital();
              } else {
                post.selectHospital(
                  post.hospitalChoices.firstWhere((h) => h.id == value),
                );
              }
            },
          ),
        ),
        if (post.isOtherHospital) ...[
          const SizedBox(height: AppSpacing.md),
          _HospitalNameField(label: 'Hospital name', post: post),
        ],
        const _OsmAttribution(),
      ],
    );
  }

  /// Keeps the hospitals whose name or area contains what was typed (any
  /// case), and always keeps "Other" at the end, so a hospital missing
  /// from our list can still be typed in.
  static List<DropdownMenuEntry<String>> _filter(
    List<DropdownMenuEntry<String>> entries,
    String filter,
  ) {
    final query = filter.trim().toLowerCase();
    return [
      for (final entry in entries)
        if (entry.value == _otherValue ||
            query.isEmpty ||
            entry.label.toLowerCase().contains(query))
          entry,
    ];
  }
}

/// Today's free-text hospital box.
class _HospitalNameField extends StatelessWidget {
  const _HospitalNameField({required this.label, required this.post});

  final String label;
  final PostRequestProvider post;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: label,
      hint: 'Hospital name',
      icon: Icons.local_hospital_outlined,
      initialValue: post.hospital,
      maxLength: maxHospitalLength,
      onChanged: (value) => post.hospital = value,
      validator: (value) =>
          Validators.requiredField(value, fieldName: 'Hospital'),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.minTouchTarget,
      child: Row(
        children: [
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            'Loading hospitals…',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// A small grey line under the field.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: AppColors.inkMuted),
    );
  }
}

/// "Hospital data © OpenStreetMap contributors", which the OSM licence
/// asks for. Tapping it opens OSM's copyright page.
class _OsmAttribution extends StatelessWidget {
  const _OsmAttribution();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        onPressed: () => openWebPage(Uri.parse(AppStrings.osmCopyrightUrl)),
        child: Text(
          AppStrings.osmAttribution,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.inkMuted),
        ),
      ),
    );
  }
}
