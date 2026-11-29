import 'package:flutter/material.dart';

import '../../../theme/spacing.dart';
import '../../../widgets/date_field.dart';

/// Asks which day the donor gave blood after they tap Yes. Resolves to
/// the chosen date, or null if they close the dialog.
///
/// [initialDate] is the earlier of today and the request's required date.
/// The picker allows [firstDate] to [lastDate] (today), so the date can't
/// be in the future.
Future<DateTime?> showYesDateDialog(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _YesDateDialog(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

// Stateful because the dialog remembers the date picked inside it until
// the donor confirms.
class _YesDateDialog extends StatefulWidget {
  const _YesDateDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_YesDateDialog> createState() => _YesDateDialogState();
}

class _YesDateDialogState extends State<_YesDateDialog> {
  // `late` means "set before first use": initState sets it.
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Thank you for donating'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'When did you give blood? It will be added to your donation '
            'history.',
          ),
          const SizedBox(height: AppSpacing.md),
          DateField(
            value: _date,
            firstDate: widget.firstDate,
            lastDate: widget.lastDate,
            helpText: 'Date of donation',
            onChanged: (date) => setState(() => _date = date),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _date),
          child: const Text('Save donation'),
        ),
      ],
    );
  }
}
