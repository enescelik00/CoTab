// Add a receipt by saving preview-screen raw text as a new .txt file here,
// then add its expected fields to expected.json under the same file name.
import 'dart:convert';
import 'dart:io';

import 'package:cotab/utils/receipt_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

String? _dateOnly(DateTime? date) {
  if (date == null) return null;
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

void main() {
  test('receipt fixture accuracy', () {
    final folder = Directory('test/fixtures/receipts');
    final expected =
        jsonDecode(File('${folder.path}/expected.json').readAsStringSync())
            as Map<String, dynamic>;
    final files = folder
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.txt'))
        .toList();
    files.sort((a, b) => a.path.compareTo(b.path));
    expect(files.isNotEmpty, true);

    var correctTotals = 0;
    var correctDates = 0;
    var correctStores = 0;
    var correctVats = 0;
    var correctItemCounts = 0;
    for (final file in files) {
      final fileName = file.uri.pathSegments.last;
      final values = expected[fileName] as Map<String, dynamic>;
      final parsed = parseReceiptText(file.readAsStringSync());
      if (parsed.total == values['total']) correctTotals++;
      if (_dateOnly(parsed.date) == values['date']) correctDates++;
      if (parsed.storeName == values['store']) correctStores++;
      if (parsed.vat == values['vat']) correctVats++;
      if (parsed.items.length == values['itemCount']) correctItemCounts++;
    }

    debugPrint(
      'Receipt accuracy (${files.length} fixtures): '
      'total $correctTotals/${files.length}, '
      'date $correctDates/${files.length}, '
      'store $correctStores/${files.length}, '
      'VAT $correctVats/${files.length}, '
      'items $correctItemCounts/${files.length}',
    );
    expect(
      correctTotals,
      files.length,
      reason: 'Every fixture total must match',
    );
    expect(correctDates, files.length, reason: 'Every fixture date must match');
  });
}
