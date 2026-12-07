import 'package:flutter/widgets.dart';

import 'enums.dart';

/// One tip in the donation guide: what to do (or avoid) before or after
/// giving blood.
///
/// The picture for a tip is built from an icon, not a photo, because the
/// app never uses network images (see CLAUDE.md).
class GuideStep {
  const GuideStep({
    required this.phase,
    required this.advice,
    required this.icon,
    required this.title,
    required this.description,
  });

  /// Before or after donating.
  final GuidePhase phase;

  /// A thing to do, or a thing to avoid.
  final GuideAdvice advice;

  /// The icon drawn inside the tip's picture.
  final IconData icon;

  final String title;
  final String description;
}
