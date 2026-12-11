import 'dart:io';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/expense_item.dart';
import '../models/group.dart';
import '../utils/money.dart';
import '../utils/receipt_parser.dart';
import '../widgets/item_split_card.dart';
import 'add_expense_screen.dart';

// Third step of receipt scanning: the user checks and fixes what was read
// from the receipt (store, date, total and items). "Continue to split"
// opens the expense form filled with it. Returns true when the expense
// was saved.
class ReceiptReviewScreen extends StatefulWidget {
  // What receipt_parser.dart found in the receipt text.
  final ParsedReceipt receipt;
  // The receipt photo on this phone; it is saved with the expense.
  final String photoPath;
  // The group data for the expense form (see ReceiptCameraScreen).
  // Without them the "Continue to split" button is not shown.
  final Group? group;
  final List<Map<String, Object?>> members;
  final String? currentUserId;

  const ReceiptReviewScreen({
    super.key,
    required this.receipt,
    required this.photoPath,
    this.group,
    this.members = const [],
    this.currentUserId,
  });

  @override
  State<ReceiptReviewScreen> createState() => _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends State<ReceiptReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storeController = TextEditingController();
  final _totalController = TextEditingController();
  late DateTime _date;
  // True when no usable date was read; a hint says today is chosen.
  bool _dateNotRead = true;
  // One draft for every item. Only the name and amount fields are used
  // here; who had the item is chosen later in the expense form.
  final List<ItemDraft> _items = [];
  // Items whose price was read but whose name was not.
  final Set<ItemDraft> _unreadNames = {};

  @override
  void initState() {
    super.initState();
    final receipt = widget.receipt;

    _storeController.text = receipt.storeName ?? '';
    if (receipt.total != null) {
      _totalController.text = formatMoneyForInput(receipt.total!);
    }

    // Today, unless a usable date was read. The date picker only allows
    // dates from 2020 until today, so other dates are not used.
    _date = DateTime.now();
    final readDate = receipt.date;
    if (readDate != null &&
        !readDate.isAfter(_date) &&
        !readDate.isBefore(DateTime(2020))) {
      _date = readDate;
      _dateNotRead = false;
    }

    for (final item in receipt.items) {
      final draft = ItemDraft(
        name: item.name,
        amount: formatMoneyForInput(item.amount),
      );
      _items.add(draft);
      if (item.name.isEmpty) _unreadNames.add(draft);
    }
  }

  @override
  void dispose() {
    _storeController.dispose();
    _totalController.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  // The expense form needs the group, its members and the signed-in user.
  bool get _canContinue {
    return widget.group != null &&
        widget.currentUserId != null &&
        widget.members.isNotEmpty;
  }

  // The sum of the item amounts typed so far, in kuruş.
  int _itemsTotal() {
    int total = 0;
    for (final item in _items) {
      total += parseMoney(item.amountController.text) ?? 0;
    }
    return total;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _date = picked;
      _dateNotRead = false;
    });
  }

  void _addItem() {
    setState(() {
      _items.add(ItemDraft());
    });
  }

  void _removeItem(ItemDraft item) {
    setState(() {
      _items.remove(item);
      _unreadNames.remove(item);
    });
    // The text fields are taken off the screen in the next build; free the
    // controllers only after that (same as in the expense form).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      item.dispose();
    });
  }

  // Checks the fields and opens the expense form. With items it starts in
  // the item split, without items in the equal split.
  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final group = widget.group!;
    final now = DateTime.now().millisecondsSinceEpoch;
    final items = <ExpenseItem>[];
    for (int i = 0; i < _items.length; i++) {
      items.add(
        ExpenseItem(
          // A temporary id: the expense form does not use the ids of the
          // items of a new expense. The real ids are made when saving.
          id: 'receipt-item-$i',
          groupId: group.id,
          expenseId: '',
          name: _items[i].nameController.text.trim(),
          amount: parseMoney(_items[i].amountController.text)!,
          updatedAt: now,
        ),
      );
    }

    final storeName = _storeController.text.trim();
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddExpenseScreen(
          group: group,
          members: widget.members,
          currentUserId: widget.currentUserId!,
          items: items,
          initialTitle: storeName.isEmpty ? null : storeName,
          initialAmount: parseMoney(_totalController.text),
          initialDate: _date,
          receiptPath: widget.photoPath,
        ),
      ),
    );

    // The expense was saved. Every receipt screen returns true, so they
    // all close one after the other and the group screen is shown again.
    if (saved == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final helperStyle = textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final vat = widget.receipt.vat;

    return Scaffold(
      appBar: AppBar(title: Text(texts.receiptReviewTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // A small picture of the receipt; nothing if it cannot be shown.
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(widget.photoPath),
                    height: 120,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // A far, blurry or crumpled photo: the user may take it again.
              if (widget.receipt.total == null) ...[
                Text(texts.receiptTotalNotRead, style: helperStyle),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _storeController,
                // Says why the field is empty, so the user knows to type it.
                decoration: InputDecoration(
                  labelText: texts.receiptStoreLabel,
                  helperText: widget.receipt.storeName == null
                      ? texts.receiptStoreNotRead
                      : null,
                  helperMaxLines: 2,
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              _buildDateField(texts),
              const SizedBox(height: 16),
              TextFormField(
                controller: _totalController,
                decoration: InputDecoration(labelText: texts.receiptTotalLabel),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                // Rebuild so the check under the items is updated.
                onChanged: (value) => setState(() {}),
                validator: (value) {
                  final total = parseMoney(value ?? '');
                  if (total == null || total <= 0) {
                    return texts.amountInvalid;
                  }
                  return null;
                },
              ),
              if (vat != null) ...[
                const SizedBox(height: 8),
                Text(texts.receiptVat(formatMoney(vat)), style: helperStyle),
              ],
              const SizedBox(height: 24),
              Text(texts.receiptItemsTitle, style: textTheme.titleMedium),
              const SizedBox(height: 8),
              if (_items.isEmpty)
                Text(texts.receiptNoItems, style: helperStyle)
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        for (final item in _items) _buildItemRow(texts, item),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: Text(texts.receiptAddItem),
              ),
              if (_items.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildTotalsCheck(texts),
              ],
              if (_canContinue) ...[
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _continue,
                  child: Text(texts.receiptContinueButton),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Looks like a text field; tapping it opens the date picker.
  Widget _buildDateField(AppLocalizations texts) {
    // With the year, so it can be compared with the date on the receipt.
    final dateText = MaterialLocalizations.of(context).formatShortDate(_date);

    return InkWell(
      onTap: _pickDate,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: texts.expenseDateLabel,
          helperText: _dateNotRead ? texts.receiptDateNotRead : null,
          helperMaxLines: 2,
          suffixIcon: const Icon(Icons.calendar_today),
        ),
        child: Text(dateText),
      ),
    );
  }

  // One item: name and amount fields and a remove button.
  Widget _buildItemRow(AppLocalizations texts, ItemDraft item) {
    return Padding(
      // The key keeps every row with its own item when one above it is
      // removed.
      key: ObjectKey(item),
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: item.nameController,
              decoration: InputDecoration(
                labelText: texts.itemNameLabel,
                helperText: _unreadNames.contains(item)
                    ? texts.receiptItemNameNotRead
                    : null,
              ),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return texts.receiptItemNameRequired;
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: item.amountController,
              decoration: InputDecoration(labelText: texts.amountLabel),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (value) => setState(() {}),
              validator: (value) {
                final amount = parseMoney(value ?? '');
                if (amount == null || amount <= 0) {
                  return texts.receiptItemAmountInvalid;
                }
                return null;
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: texts.removeItemTooltip,
            onPressed: () => _removeItem(item),
          ),
        ],
      ),
    );
  }

  // The sum of the items next to the receipt total: green when they are
  // the same, red with a hint when they are not.
  Widget _buildTotalsCheck(AppLocalizations texts) {
    final colors = Theme.of(context).colorScheme;
    final itemsTotal = _itemsTotal();
    final total = parseMoney(_totalController.text) ?? 0;
    final isRight = total > 0 && itemsTotal == total;
    final color = isRight ? colors.primary : colors.error;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          isRight ? Icons.check_circle_outline : Icons.error_outline,
          color: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                texts.receiptItemsTotal(
                  formatMoney(itemsTotal),
                  formatMoney(total),
                ),
                style: TextStyle(color: color),
              ),
              Text(
                isRight
                    ? texts.receiptTotalsMatch
                    : texts.receiptTotalsMismatch,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
