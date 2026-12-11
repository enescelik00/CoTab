// Real receipt photos, read by ML Kit on an Android emulator with
// tool/receipt_ocr_dump.dart. Each test/fixtures/receipts/ocr/testN.json file
// holds the text and the four corners of every OCR line, so these tests run
// the same row ordering and parsing as the app, without a phone.
// Card numbers and approval codes in the files are replaced with zeros.
//
// test7-test10, test11-test13 and test14-test15 are the same receipt photographed
// in different ways (turned by 90 degrees, tilted, from far away, blurry).
// In test6 another receipt and a label lie above the receipt.
import 'dart:convert';
import 'dart:io';

import 'package:cotab/services/receipt_ocr_service.dart';
import 'package:cotab/utils/receipt_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

// What is really printed on each receipt. The store is a word of its name;
// null means the store name is not checked.
const _receipts = {
  'test1': (
    store: 'A101',
    date: '2025-12-10',
    total: 20800,
    vat: 222,
    items: 4,
  ),
  'test2': (
    store: 'A101',
    date: '2025-12-10',
    total: 20800,
    vat: 222,
    items: 4,
  ),
  'test3': (
    store: 'CANKURTARAN',
    date: '2026-11-22',
    total: 257500,
    vat: 23409,
    items: 10,
  ),
  'test4': (
    store: 'PILAV',
    date: '2026-11-30',
    total: 54000,
    vat: 4909,
    items: 1,
  ),
  'test5': (
    store: 'CHEF',
    date: '2026-11-13',
    total: 45500,
    vat: 4136,
    items: 1,
  ),
  // The store is TAVURMA; OCR reads the M as N.
  'test6': (
    store: 'TAVUR',
    date: '2026-11-12',
    total: 73000,
    vat: 6636,
    items: 1,
  ),
  'test7': (
    store: 'PROFITEROL',
    date: '2026-11-13',
    total: 60000,
    vat: 5455,
    items: 1,
  ),
  'test8': (
    store: 'PROFITEROL',
    date: '2026-11-13',
    total: 60000,
    vat: 5455,
    items: 1,
  ),
  'test9': (
    store: 'PROFITEROL',
    date: '2026-11-13',
    total: 60000,
    vat: 5455,
    items: 1,
  ),
  'test10': (
    store: 'PROFITEROL',
    date: '2026-11-13',
    total: 60000,
    vat: 5455,
    items: 1,
  ),
  'test11': (
    store: 'BALIK',
    date: '2026-11-27',
    total: 90000,
    vat: 8182,
    items: 1,
  ),
  'test12': (
    store: 'BALIK',
    date: '2026-11-27',
    total: 90000,
    vat: 8182,
    items: 1,
  ),
  'test13': (
    store: 'BALIK',
    date: '2026-11-27',
    total: 90000,
    vat: 8182,
    items: 1,
  ),
  'test14': (
    store: 'AYSEL',
    date: '2026-11-15',
    total: 49901,
    vat: 4537,
    items: 2,
  ),
  'test15': (
    store: 'AYSEL',
    date: '2026-11-15',
    total: 49901,
    vat: 4537,
    items: 2,
  ),
  'test16': (
    store: 'EROL USTA PIDE',
    date: '2026-11-18',
    total: 64000,
    vat: 5818,
    items: 1,
  ),
  'test17': (
    store: 'PILAV',
    date: '2026-11-06',
    total: 62000,
    vat: 5636,
    items: 1,
  ),
  'test18': (
    store: 'TARIHI',
    date: '2026-11-06',
    total: 64000,
    vat: 5818,
    items: 1,
  ),
};

List<OcrLine> _readLines(String name) {
  final file = File('test/fixtures/receipts/ocr/$name.json');
  final lines = <OcrLine>[];
  for (final line in jsonDecode(file.readAsStringSync()) as List) {
    final corners = <Offset>[];
    for (final corner in line['corners'] as List) {
      corners.add(
        Offset((corner[0] as num).toDouble(), (corner[1] as num).toDouble()),
      );
    }
    lines.add(OcrLine(text: line['text'] as String, corners: corners));
  }
  return lines;
}

String? _dateOnly(DateTime? date) {
  if (date == null) return null;
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

// Capital letters and digits only, so "BEYOGL U PROFiTER0L" contains
// "PROFITEROL".
String _letters(String text) => text
    .toUpperCase()
    .replaceAll('0', 'O')
    .replaceAll('İ', 'I')
    .replaceAll('Ş', 'S')
    .replaceAll('Ö', 'O')
    .replaceAll(RegExp('[^A-Z0-9]'), '');

void main() {
  test('real receipt photo accuracy', () {
    var totals = 0;
    var dates = 0;
    var vats = 0;
    var itemCounts = 0;
    var stores = 0;
    var wrongStores = 0;
    var checkedStores = 0;

    for (final entry in _receipts.entries) {
      final expected = entry.value;
      final parsed = parseReceiptText(orderReceiptLines(_readLines(entry.key)));
      if (parsed.total == expected.total) totals++;
      if (_dateOnly(parsed.date) == expected.date) dates++;
      if (parsed.vat == expected.vat) vats++;
      if (parsed.items.length == expected.items) itemCounts++;
      checkedStores++;
      if (_letters(parsed.storeName ?? '').contains(_letters(expected.store))) {
        stores++;
      } else if (parsed.storeName != null) {
        wrongStores++;
      }

      // Found items minus the discount must add up to the total, so the
      // split is right.
      if (parsed.items.isNotEmpty && parsed.total != null) {
        expect(
          parsed.itemsTotal - (parsed.discount ?? 0),
          parsed.total,
          reason: entry.key,
        );
      }
    }

    final count = _receipts.length;
    debugPrint(
      'Real photo accuracy ($count photos): total $totals/$count, '
      'date $dates/$count, VAT $vats/$count, items $itemCounts/$count, '
      'store $stores/$checkedStores',
    );
    // Before the fixes of 2026-12-11: total 6/15, date 9/15, VAT 7/15,
    // items 5/15, and the items added up to the total on 1 photo of 15.
    // test16-test18 were added on 2026-12-12; before the fixes of that day
    // the 18 photos gave store 10/18 (date 15/18).
    expect(totals, greaterThanOrEqualTo(17));
    expect(dates, greaterThanOrEqualTo(16));
    expect(vats, greaterThanOrEqualTo(16));
    expect(itemCounts, greaterThanOrEqualTo(17));
    expect(stores, greaterThanOrEqualTo(15));
    // A store name that cannot be read is left empty, never shown as noise.
    expect(wrongStores, 0);
  });

  test('a receipt turned by 90 degrees is read like a straight one', () {
    final parsed = parseReceiptText(orderReceiptLines(_readLines('test7')));
    expect(parsed.total, 60000);
    expect(parsed.vat, 5455);
    expect(parsed.date, DateTime(2026, 11, 13, 22, 17));
    expect(parsed.items.length, 1);
  });

  test('a crumpled receipt with misread labels and shifted prices', () {
    // TOPLAM is read as "TOFLAM", "*58,00" as "458,00", and one price is a
    // row above its name.
    final parsed = parseReceiptText(orderReceiptLines(_readLines('test1')));
    expect(parsed.total, 20800);
    expect(parsed.items.map((item) => item.amount).toList(), [
      5800,
      2950,
      11950,
      100,
    ]);
  });

  test('an e-invoice keeps its prices, discount and weight row', () {
    final parsed = parseReceiptText(orderReceiptLines(_readLines('test15')));
    expect(parsed.total, 49901);
    expect(parsed.vat, 4537);
    expect(parsed.discount, 17499);
    expect(parsed.items.map((item) => item.amount).toList(), [61400, 6000]);
    expect(
      parsed.items.first.name,
      '%50 Kampanyalı Çiğ Köfte (800 gr. + 400 gr.)',
    );
    expect(parsed.date, DateTime(2026, 11, 15, 16, 50));
  });
}
