import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/expense_item.dart';
import '../models/group.dart';
import '../services/receipt_ocr_service.dart';
import '../utils/money.dart';
import '../utils/receipt_parser.dart';
import '../utils/receipt_report.dart';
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
  // True when the photo screen is below this one. When the total was not
  // read, a "Take again" button closes this screen with false, and the
  // photo screen goes back to the camera.
  final bool canRetake;
  // The OCR lines of the photo, for the test report.
  final List<OcrLine>? ocrLines;
  // Shows "Copy test report": only in an APK built for testing.
  final bool showTestReport;

  const ReceiptReviewScreen({
    super.key,
    required this.receipt,
    required this.photoPath,
    this.group,
    this.members = const [],
    this.currentUserId,
    this.canRetake = false,
    this.ocrLines,
    this.showTestReport = receiptTestMode,
  });

  @override
  State<ReceiptReviewScreen> createState() => _ReceiptReviewScreenState();
}

class _ReceiptReviewScreenState extends State<ReceiptReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storeController = TextEditingController();
  final _totalController = TextEditingController();
  // Only shown when the receipt has a discount under the items.
  final _discountController = TextEditingController();
  late DateTime _date;
  // True when no usable date was read; a hint says today is chosen.
  bool _dateNotRead = true;
  // One draft for every item. Only the name and amount fields are used
  // here; who had the item is chosen later in the expense form.
  final List<ItemDraft> _items = [];
  // Items whose price was read but whose name was not.
  final Set<ItemDraft> _unreadNames = {};
  // Names that may be misread, with the name as it was read. The note goes
  // away when the user changes the name.
  final Map<ItemDraft, String> _namesToCheck = {};
  // How many of an item were bought, when more than one.
  final Map<ItemDraft, int> _quantities = {};
  // True when the read date is more than 30 days ago: often a misread year
  // ("2025" for 2026).
  bool _dateLooksOld = false;

  @override
  void initState() {
    super.initState();
    final receipt = widget.receipt;

    _storeController.text = receipt.storeName ?? '';
    if (receipt.total != null) {
      _totalController.text = formatMoneyForInput(receipt.total!);
    }
    if (receipt.discount != null) {
      _discountController.text = formatMoneyForInput(receipt.discount!);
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
      _dateLooksOld = _date.difference(DateTime.now()).inDays < -30;
    }

    for (final item in receipt.items) {
      final draft = ItemDraft(
        name: item.name,
        amount: formatMoneyForInput(item.amount),
      );
      _items.add(draft);
      if (item.name.isEmpty) _unreadNames.add(draft);
      if (item.checkName && item.name.isNotEmpty) {
        _namesToCheck[draft] = item.name;
      }
      if (item.quantity != null) _quantities[draft] = item.quantity!;
    }
  }

  @override
  void dispose() {
    _storeController.dispose();
    _totalController.dispose();
    _discountController.dispose();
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

  // The discount typed in the discount field, in kuruş; 0 without one.
  int _discount() {
    if (widget.receipt.discount == null || _items.isEmpty) return 0;
    return parseMoney(_discountController.text) ?? 0;
  }

  // True when something the user should check was not read and is still
  // empty.
  bool get _somethingNotRead {
    final receipt = widget.receipt;
    if (receipt.total == null && _totalController.text.trim().isEmpty) {
      return true;
    }
    if (receipt.storeName == null && _storeController.text.trim().isEmpty) {
      return true;
    }
    for (final item in _unreadNames) {
      if (item.nameController.text.trim().isEmpty) return true;
    }
    for (final item in _namesToCheck.keys) {
      if (_mustCheckName(item)) return true;
    }
    return _dateNotRead || _dateLooksOld;
  }

  // True while a name that may be misread is still as it was read.
  bool _mustCheckName(ItemDraft item) {
    final readName = _namesToCheck[item];
    return readName != null && item.nameController.text.trim() == readName;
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
      _dateLooksOld = false;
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
      _namesToCheck.remove(item);
      _quantities.remove(item);
    });
    // The text fields are taken off the screen in the next build; free the
    // controllers only after that (same as in the expense form).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      item.dispose();
    });
  }

  // Fields whose right answer is not known: empty fields, fields with a
  // red note, and the VAT, which cannot be changed on this screen.
  List<String> _unknownFields() {
    final unknown = <String>['vat'];
    if (_storeController.text.trim().isEmpty) unknown.add('store');
    if (_dateNotRead || _dateLooksOld) unknown.add('date');
    final total = parseMoney(_totalController.text);
    if (total == null) unknown.add('total');
    var itemsKnown = total != null && _itemsTotal() - _discount() == total;
    for (final item in _items) {
      if (item.nameController.text.trim().isEmpty ||
          _mustCheckName(item) ||
          parseMoney(item.amountController.text) == null) {
        itemsKnown = false;
      }
    }
    if (!itemsKnown) unknown.add('items');
    return unknown;
  }

  // Asks if every field was compared with the receipt, then copies the
  // test report (see receipt_report.dart).
  Future<void> _copyTestReport() async {
    final texts = AppLocalizations.of(context)!;
    final unknown = _unknownFields();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(texts.receiptCopyTestReport),
        content: Text(
          unknown.length > 1
              ? '${texts.receiptTestReportQuestion}\n\n'
                    '${texts.receiptTestReportUnknown}'
              : texts.receiptTestReportQuestion,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(texts.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(texts.receiptTestReportConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final report = buildReceiptReport(
      lines: widget.ocrLines!,
      read: widget.receipt,
      store: _storeController.text.trim(),
      date: _dateNotRead ? null : _date,
      total: parseMoney(_totalController.text),
      discount: widget.receipt.discount == null || _items.isEmpty
          ? null
          : parseMoney(_discountController.text),
      items: [
        for (final item in _items)
          ParsedReceiptItem(
            name: item.nameController.text.trim(),
            amount: parseMoney(item.amountController.text) ?? 0,
          ),
      ],
      unknown: unknown,
    );
    await Clipboard.setData(ClipboardData(text: report));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(texts.receiptTestReportCopied)));
  }

  // Checks the fields and opens the expense form. With items it starts in
  // the item split, without items in the equal split.
  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final texts = AppLocalizations.of(context)!;
    final group = widget.group!;
    final now = DateTime.now().millisecondsSinceEpoch;
    // The items keep their printed prices here. In the item split every
    // item is paid by the people who had it, so the discount is shared out
    // over the items and they add up to what was really paid.
    final amounts = shareReceiptDiscount([
      for (final item in _items) parseMoney(item.amountController.text)!,
    ], _discount());
    final items = <ExpenseItem>[];
    for (int i = 0; i < _items.length; i++) {
      items.add(
        ExpenseItem(
          // A temporary id: the expense form does not use the ids of the
          // items of a new expense. The real ids are made when saving.
          id: 'receipt-item-$i',
          groupId: group.id,
          expenseId: '',
          name: _itemName(texts, _items[i]),
          amount: amounts[i],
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
    // Notes under fields that were not read are red, so they are seen.
    final notReadStyle = textTheme.bodySmall?.copyWith(color: colors.error);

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
              // Says at the top that some fields must be checked. A far,
              // blurry or crumpled photo: the user may take it again.
              if (_somethingNotRead) ...[
                _buildWarning(
                  widget.receipt.total == null
                      ? texts.receiptTotalNotRead
                      : texts.receiptCheckWarning,
                  // A photo whose total could not be read is often far,
                  // blurry or crumpled: taking it again helps most.
                  retake: widget.receipt.total == null && widget.canRetake
                      ? OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context, false),
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: Text(texts.receiptRetake),
                        )
                      : null,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _storeController,
                // Says why the field is empty, so the user knows to type it.
                decoration: InputDecoration(
                  labelText: texts.receiptStoreLabel,
                  helperText:
                      widget.receipt.storeName == null &&
                          _storeController.text.trim().isEmpty
                      ? texts.receiptStoreNotRead
                      : null,
                  helperStyle: notReadStyle,
                  helperMaxLines: 2,
                ),
                textCapitalization: TextCapitalization.words,
                onChanged: (value) => setState(() {}),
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
              // The discount is shown on its own, as on the receipt.
              if (widget.receipt.discount != null && _items.isNotEmpty) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _discountController,
                  decoration: InputDecoration(
                    labelText: texts.receiptDiscountLabel,
                    helperText: texts.receiptDiscountNote,
                    helperMaxLines: 2,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (value) => setState(() {}),
                  validator: (value) {
                    final discount = parseMoney(value ?? '');
                    if (discount == null ||
                        discount < 0 ||
                        discount >= _itemsTotal()) {
                      return texts.amountInvalid;
                    }
                    return null;
                  },
                ),
              ],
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
              if (widget.showTestReport && widget.ocrLines != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _copyTestReport,
                  icon: const Icon(Icons.content_copy),
                  label: Text(texts.receiptCopyTestReport),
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
    final colors = Theme.of(context).colorScheme;
    // With the year, so it can be compared with the date on the receipt.
    final dateText = MaterialLocalizations.of(context).formatShortDate(_date);

    return InkWell(
      onTap: _pickDate,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: texts.expenseDateLabel,
          helperText: _dateNotRead
              ? texts.receiptDateNotRead
              : (_dateLooksOld ? texts.receiptDateOld : null),
          helperStyle: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: colors.error),
          helperMaxLines: 2,
          suffixIcon: const Icon(Icons.calendar_today),
        ),
        child: Text(dateText),
      ),
    );
  }

  // The red note under an item name, or null.
  String? _nameNote(AppLocalizations texts, ItemDraft item) {
    if (_unreadNames.contains(item) &&
        item.nameController.text.trim().isEmpty) {
      return texts.receiptItemNameNotRead;
    }
    if (_mustCheckName(item)) return texts.receiptItemNameCheck;
    return null;
  }

  // "9 × 25,00 ₺" under the amount of an item bought more than once, or
  // null when the amount is not a whole number of unit prices any more.
  String? _quantityNote(AppLocalizations texts, ItemDraft item) {
    final quantity = _quantities[item];
    final amount = parseMoney(item.amountController.text);
    if (quantity == null || amount == null || amount % quantity != 0) {
      return null;
    }
    return texts.receiptItemQuantity(quantity, formatMoney(amount ~/ quantity));
  }

  // The item name for the item split, with the quantity: "ÇAY (9 adet)".
  String _itemName(AppLocalizations texts, ItemDraft item) {
    final name = item.nameController.text.trim();
    final quantity = _quantities[item];
    final amount = parseMoney(item.amountController.text);
    if (quantity == null || amount == null || amount % quantity != 0) {
      return name;
    }
    return texts.receiptItemNameWithQuantity(name, quantity);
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
                helperText: _nameNote(texts, item),
                helperMaxLines: 2,
                helperStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) => setState(() {}),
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
              decoration: InputDecoration(
                labelText: texts.amountLabel,
                helperText: _quantityNote(texts, item),
              ),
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

  // A box at the top that says some fields must be checked.
  Widget _buildWarning(String text, {Widget? retake}) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: colors.onErrorContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            if (retake != null) ...[const SizedBox(height: 8), retake],
          ],
        ),
      ),
    );
  }

  // The sum of the items next to the receipt total: green when they are
  // the same, red with a hint when they are not. With a discount, the
  // items minus the discount must be the total.
  Widget _buildTotalsCheck(AppLocalizations texts) {
    final colors = Theme.of(context).colorScheme;
    final itemsTotal = _itemsTotal();
    final discount = _discount();
    final total = parseMoney(_totalController.text) ?? 0;
    final isRight = total > 0 && itemsTotal - discount == total;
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
                widget.receipt.discount == null
                    ? texts.receiptItemsTotal(
                        formatMoney(itemsTotal),
                        formatMoney(total),
                      )
                    : texts.receiptItemsAfterDiscount(
                        formatMoney(itemsTotal),
                        formatMoney(discount),
                        formatMoney(itemsTotal - discount),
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
