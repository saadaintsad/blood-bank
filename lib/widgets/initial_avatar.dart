import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// A round avatar showing the first letter of [name], e.g. "S" for
/// "Sample Seeker". The app never loads photos from the network, so this
/// is how a person is shown.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.name, this.size = 56});

  final String name;

  /// Width and height in dp.
  final double size;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      // The name is read out next to it, so the letter itself is skipped.
      child: ExcludeSemantics(
        child: Text(
          initial,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: AppColors.primaryDark),
        ),
      ),
    );
  }
}
