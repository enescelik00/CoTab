// Test reports for the receipt reader. In an APK built for testing, the
// receipt check screen can copy a report with the OCR lines of the photo
// and the values the tester checked. tool/add_receipt_report.dart turns the
// report into a test (see docs/Fis_Okuma_Dogruluk.md).
import 'dart:convert';

import '../services/receipt_ocr_service.dart';
import 'receipt_parser.dart';

// True only in an APK built with --dart-define=RECEIPT_TEST=true, so users
// of the normal app never see the report button.
const receiptTestMode = bool.fromEnvironment('RECEIPT_TEST');

// Matches 6 or more digits in a row: card, approval, tax and phone numbers.
// Prices (at most 5 digits before the comma) and dates are kept.
final _longNumberPattern = RegExp(r'\d{6,}');
// Matches the last digits of a card number after stars: "****9753".
final _cardEndPattern = RegExp(r'(\*{2,}[\s*]*)(\d{1,4})');

// Replaces personal numbers with zeros, so a report can be shared.
String maskReceiptNumbers(String text) {
  return text
      .replaceAllMapped(_longNumberPattern, (match) => '0' * match[0]!.length)
      .replaceAllMapped(
        _cardEndPattern,
        (match) => match[1]! + '0' * match[2]!.length,
      );
}

// "2026-12-10", or null.
String? _day(DateTime? date) {
  if (date == null) return null;
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

List<Map<String, Object?>> _itemsJson(List<ParsedReceiptItem> items) {
  return [
    for (final item in items) {'name': item.name, 'amount': item.amount},
  ];
}

// The report as JSON text:
// - lines: the OCR lines of the photo with their corners, numbers masked
// - read: what the app read
// - checked: the values on the check screen, which the tester compared
//   with the receipt; they are the right answers of the test
// - unknown: fields whose right answer is not known (empty fields, fields
//   with a red note, the VAT which cannot be changed on the screen)
// - changed: fields the tester changed
String buildReceiptReport({
  required List<OcrLine> lines,
  required ParsedReceipt read,
  required String store,
  required DateTime? date,
  required int? total,
  required int? discount,
  required List<ParsedReceiptItem> items,
  required List<String> unknown,
}) {
  final changed = <String>[];
  if (store != (read.storeName ?? '')) changed.add('store');
  if (_day(date) != _day(read.date)) changed.add('date');
  if (total != read.total) changed.add('total');
  if (discount != read.discount) changed.add('discount');
  if (jsonEncode(_itemsJson(items)) != jsonEncode(_itemsJson(read.items))) {
    changed.add('items');
  }

  return jsonEncode({
    'cotabReceiptReport': 1,
    'lines': [
      for (final line in lines)
        {
          'text': maskReceiptNumbers(line.text),
          'corners': [
            for (final corner in line.corners)
              [corner.dx.round(), corner.dy.round()],
          ],
        },
    ],
    'read': {
      'store': read.storeName,
      'date': _day(read.date),
      'total': read.total,
      'vat': read.vat,
      'discount': read.discount,
      'items': _itemsJson(read.items),
    },
    'checked': {
      'store': store,
      'date': _day(date),
      'total': total,
      'discount': discount,
      'items': _itemsJson(items),
    },
    'unknown': unknown,
    'changed': changed,
  });
}
