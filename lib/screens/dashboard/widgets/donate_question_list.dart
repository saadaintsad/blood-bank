import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/donate_question.dart';
import '../../../providers/dashboard_provider.dart';
import '../../../theme/spacing.dart';
import '../../../utils/eligibility.dart';
import 'donate_question_card.dart';
import 'yes_date_dialog.dart';

/// Every "Did you successfully donate blood?" question that is waiting
/// for an answer, oldest first. Shows nothing when there are none.
class DonateQuestionList extends StatelessWidget {
  const DonateQuestionList({super.key});

  Future<void> _answerYes(BuildContext context, DonateQuestion question) async {
    final dashboard = context.read<DashboardProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final initial = dashboard.defaultYesDate(question);
    final tapDay = dateOnly(question.response.tappedAt);
    final date = await showYesDateDialog(
      context,
      initialDate: initial,
      // Usually the day they tapped I'm Interested, but never after the
      // starting date (a late tap on a request needed the day before).
      firstDate: tapDay.isBefore(initial) ? tapDay : initial,
      lastDate: dashboard.today,
    );
    if (date == null) return; // Closed the dialog: nothing is saved.

    final error = await dashboard.answerYes(question, date);
    messenger.showSnackBar(
      SnackBar(
        content: Text(error ?? 'Donation added to your history. Thank you!'),
      ),
    );
  }

  Future<void> _answerNo(BuildContext context, DonateQuestion question) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<DashboardProvider>().answerNo(question);
    messenger.showSnackBar(
      SnackBar(
        content: Text(error ?? 'Thanks for letting us know. Nothing changes.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final questions = dashboard.donateQuestions;
    if (questions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final question in questions) ...[
          DonateQuestionCard(
            question: question,
            isPastFallback: dashboard.isPastFallback(question),
            isBusy: dashboard.answeringId == question.response.id,
            onYes: () => _answerYes(context, question),
            onNo: () => _answerNo(context, question),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
