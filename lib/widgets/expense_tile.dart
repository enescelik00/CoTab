import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/expense.dart';
import '../utils/expense_categories.dart';
import '../utils/money.dart';

// One expense in the list: category icon, title, who paid and when, and
// the amount on the right. A receipt icon marks an expense with a receipt
// photo. Tapping it calls onTap (edit), pressing and
// holding it calls onLongPress (delete).
class ExpenseTile extends StatelessWidget {
  final Expense expense;
  final String payerName;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const ExpenseTile({
    super.key,
    required this.expense,
    required this.payerName,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;

    final date = DateTime.fromMillisecondsSinceEpoch(expense.expenseDate);
    final dateText = MaterialLocalizations.of(context).formatMediumDate(date);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        child: Icon(categoryIcon(expense.category)),
      ),
      // A small receipt icon after the title when the expense was added
      // from a scanned receipt.
      title: Row(
        children: [
          Flexible(child: Text(expense.title)),
          if (expense.receiptPath != null) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.receipt_long_outlined,
              size: 16,
              color: colors.onSurfaceVariant,
              semanticLabel: texts.receiptAttached,
            ),
          ],
        ],
      ),
      subtitle: Text(texts.expensePaidBy(payerName, dateText)),
      trailing: Text(
        formatMoney(expense.amount),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}
