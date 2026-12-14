// Real receipt photos. Each test/fixtures/receipts/ocr/testN.json file
// holds the text and the four corners of every OCR line, so these tests run
// the same row ordering and parsing as the app, without a phone. The files
// come from tool/receipt_ocr_dump.dart (emulator) or from test reports
// copied on a phone (tool/add_receipt_report.dart). Card numbers and
// approval codes in the files are replaced with zeros.
//
// test/fixtures/receipts/photo_answers.json says what is really printed on
// each receipt. Photos of the same receipt have the same "receipt" name.
// Every receipt is in one of two sets:
// - dev: the parser rules were written while looking at these receipts.
// - measure: nobody looks at these to write rules. Their score shows how
//   well the parser reads receipts it has not seen.
import 'dart:convert';
import 'dart:io';

import 'package:cotab/services/receipt_ocr_service.dart';
import 'package:cotab/utils/receipt_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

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
    final answers =
        jsonDecode(
              File(
                'test/fixtures/receipts/photo_answers.json',
              ).readAsStringSync(),
            )
            as List;
    final dev = _Score();
    final measure = _Score();

    for (final answer in answers.cast<Map<String, Object?>>()) {
      final photo = answer['photo'] as String;
      final parsed = parseReceiptText(orderReceiptLines(_readLines(photo)));
      final score = answer['set'] == 'measure' ? measure : dev;
      score.add(answer, parsed);
    }

    debugPrint('Real photo accuracy, dev set: ${dev.summary()}');
    debugPrint('Real photo accuracy, measure set: ${measure.summary()}');

    // Before the fixes of 2026-12-11: total 6/15, date 9/15, VAT 7/15,
    // items 5/15, and the items added up to the total on 1 photo of 15.
    // test16-test18 were added on 2026-12-12; before the fixes of that day
    // the 18 photos gave store 10/18. The date was counted right on the
    // A101 photos by mistake; with the real year it is 14/18.
    // Only the dev set has limits: the measure set is only measured.
    expect(dev.totals.right, greaterThanOrEqualTo(17));
    expect(dev.dates.right, greaterThanOrEqualTo(14));
    expect(dev.vats.right, greaterThanOrEqualTo(16));
    expect(dev.itemCounts.right, greaterThanOrEqualTo(17));
    expect(dev.stores.right, greaterThanOrEqualTo(15));
    expect(dev.sums.right, greaterThanOrEqualTo(17));
    // A store name that cannot be read is left empty, never shown as noise.
    expect(dev.wrongStores, 0);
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

// Right answers out of the photos where the answer is known.
class _Count {
  var right = 0;
  var checked = 0;

  void add(bool isRight) {
    checked++;
    if (isRight) right++;
  }

  @override
  String toString() => '$right/$checked';
}

// The score of one set of photos.
class _Score {
  final totals = _Count();
  final dates = _Count();
  final vats = _Count();
  final itemCounts = _Count();
  final stores = _Count();
  // Photos where the found items minus the discount add up to the total,
  // so the item split is right.
  final sums = _Count();
  // Item names read exactly right, when the answer has the names.
  final names = _Count();
  var wrongStores = 0;

  void add(Map<String, Object?> answer, ParsedReceipt parsed) {
    // Fields whose right answer is not known are not counted.
    final unknown = (answer['unknown'] as List? ?? const []).cast<String>();
    // A VAT of null is known: the receipt has no VAT.
    bool known(String field) =>
        answer.containsKey(field) && !unknown.contains(field);

    if (known('total')) totals.add(parsed.total == answer['total']);
    if (known('date')) dates.add(_dateOnly(parsed.date) == answer['date']);
    if (known('vat')) vats.add(parsed.vat == answer['vat']);
    if (known('items')) {
      itemCounts.add(parsed.items.length == answer['items']);
    }
    if (known('store')) {
      final store = _letters(answer['store'] as String);
      final isRight = _letters(parsed.storeName ?? '').contains(store);
      stores.add(isRight);
      if (!isRight && parsed.storeName != null) wrongStores++;
    }
    if (parsed.items.isNotEmpty && parsed.total != null) {
      sums.add(parsed.itemsTotal - (parsed.discount ?? 0) == parsed.total);
    }
    final itemNames = answer['itemNames'] as List?;
    if (itemNames != null && !unknown.contains('items')) {
      for (var i = 0; i < itemNames.length; i++) {
        final name = i < parsed.items.length ? parsed.items[i].name : '';
        names.add(_letters(name) == _letters(itemNames[i] as String));
      }
    }
  }

  String summary() =>
      'total $totals, date $dates, VAT $vats, item count $itemCounts, '
      'store $stores (wrong $wrongStores), items add up $sums, '
      'item names $names';
}
