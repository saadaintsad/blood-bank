import 'package:flutter/material.dart';

/// The "Available to donate" switch. Off means the donor chose Not
/// available (Red): hidden from Find Blood and no request alerts.
///
/// Used on the Dashboard's status card and in Settings, so both look and
/// read the same.
class AvailabilitySwitchTile extends StatelessWidget {
  const AvailabilitySwitchTile({
    super.key,
    required this.isSwitchedOn,
    required this.onChanged,
    this.contentPadding = EdgeInsets.zero,
  });

  /// False when the donor chose Not available.
  final bool isSwitchedOn;

  /// Called with the new value. Null disables the switch (while saving).
  final ValueChanged<bool>? onChanged;

  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // SwitchListTile: a whole row that toggles a Switch, so the tap
    // target is the full width, not just the small switch.
    return SwitchListTile(
      contentPadding: contentPadding,
      title: Text('Available to donate', style: textTheme.titleSmall),
      subtitle: Text(
        isSwitchedOn
            ? 'Turn off to take a break, e.g. during exams'
            : 'Off: you are set to Not available',
        style: textTheme.bodySmall,
      ),
      value: isSwitchedOn,
      onChanged: onChanged,
    );
  }
}
