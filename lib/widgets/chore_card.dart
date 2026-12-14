import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/chore.dart';
import '../utils/chore_rotation.dart';

// One chore on the chore screen: its name and how often it repeats, whose
// turn it is now (with a "Done" button) and who is next.
class ChoreCard extends StatelessWidget {
  final Chore chore;
  final DateTime today;
  final bool isCurrentTurnDone;
  // The name of a member by user id ("You" for the signed-in user).
  final String Function(String userId) nameOf;
  final VoidCallback onToggleDone;
  final VoidCallback onLongPress;

  const ChoreCard({
    super.key,
    required this.chore,
    required this.today,
    required this.isCurrentTurnDone,
    required this.nameOf,
    required this.onToggleDone,
    required this.onLongPress,
  });

  // "Every day", "Every 3 days", "Every week", "Every 2 weeks"
  static String frequencyText(AppLocalizations texts, int everyDays) {
    if (everyDays == 1) {
      return texts.choreEveryDay;
    }
    if (everyDays == 7) {
      return texts.choreEveryWeek;
    }
    if (everyDays == 14) {
      return texts.choreEveryTwoWeeks;
    }
    return texts.choreEveryNDays(everyDays);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final dates = MaterialLocalizations.of(context);

    final turn = turnOnDay(chore, today);
    final nowUserId = memberOfTurn(chore, turn);
    final nextUserId = memberOfTurn(chore, turn + 1);
    final nextDate = turnStartDate(chore, turn + 1);

    return Card(
      child: InkWell(
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                    child: const Icon(Icons.cleaning_services_outlined),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(chore.name, style: textTheme.titleMedium),
                        Text(
                          frequencyText(texts, chore.everyDays),
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      texts.choreNowTurn(nameOf(nowUserId ?? '')),
                      style: textTheme.bodyLarge,
                    ),
                  ),
                  if (isCurrentTurnDone)
                    Icon(Icons.check_circle, color: colors.primary),
                  TextButton(
                    onPressed: onToggleDone,
                    child: Text(
                      isCurrentTurnDone
                          ? texts.choreUndoButton
                          : texts.choreDoneButton,
                    ),
                  ),
                ],
              ),
              Text(
                texts.choreNextTurn(
                  nameOf(nextUserId ?? ''),
                  dates.formatMediumDate(nextDate),
                ),
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
