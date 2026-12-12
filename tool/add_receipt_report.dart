// Development tool, not part of the app: turns a test report copied on a
// phone ("Copy test report" on the receipt check screen of a test APK) into
// a receipt photo test.
//
// How to use:
//   1. Save the copied report in a text file, for example report.txt.
//   2. dart run tool/add_receipt_report.dart report.txt
//      (add "--set measure" or "--set dev" to choose the set yourself)
//   3. flutter test test/receipt_photo_test.dart
//
// The tool writes the OCR lines to test/fixtures/receipts/ocr/testN.json and
// adds the checked values to test/fixtures/receipts/photo_answers.json.
// A photo of a receipt that is already there (same date and total) gets the
// same receipt name and set. Every third new receipt goes to the measure
// set, the others to the dev set (see receipt_photo_test.dart).
import 'dart:convert';
import 'dart:io';

const _ocrFolder = 'test/fixtures/receipts/ocr';
const _answersFile = 'test/fixtures/receipts/photo_answers.json';

void main(List<String> arguments) {
  if (arguments.isEmpty) {
    stderr.writeln(
      'Usage: dart run tool/add_receipt_report.dart report.txt [--set dev|measure]',
    );
    exit(1);
  }
  String? chosenSet;
  final setIndex = arguments.indexOf('--set');
  if (setIndex != -1 && setIndex + 1 < arguments.length) {
    chosenSet = arguments[setIndex + 1];
    if (chosenSet != 'dev' && chosenSet != 'measure') {
      stderr.writeln('The set must be dev or measure.');
      exit(1);
    }
  }

  // The report may have other text around it (for example from a chat).
  final text = File(arguments.first).readAsStringSync();
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start == -1 || end <= start) {
    stderr.writeln('No report found in ${arguments.first}.');
    exit(1);
  }
  final report = jsonDecode(text.substring(start, end + 1)) as Map;
  if (report['cotabReceiptReport'] != 1) {
    stderr.writeln('This is not a CoTab receipt test report.');
    exit(1);
  }

  final photo = _nextPhotoName();
  _writeLines(photo, report['lines'] as List);

  final answers = (jsonDecode(File(_answersFile).readAsStringSync()) as List)
      .cast<Map<String, Object?>>();
  final checked = report['checked'] as Map;
  final unknown = (report['unknown'] as List).cast<String>();
  final items = (checked['items'] as List).cast<Map>();

  final answer = <String, Object?>{
    'photo': photo,
    'receipt': null,
    'set': null,
    'source': 'report',
    'store': checked['store'],
    'date': checked['date'],
    'total': checked['total'],
    // The VAT cannot be changed on the check screen, so it is not known.
    'vat': null,
    'items': items.length,
    'itemNames': [for (final item in items) item['name']],
    'unknown': unknown,
  };
  if (checked['discount'] != null) answer['discount'] = checked['discount'];

  // Another photo of a receipt that is already there.
  final same = _sameReceipt(answers, answer, unknown);
  if (same != null) {
    answer['receipt'] = same['receipt'];
    answer['set'] = same['set'];
    if (chosenSet != null && chosenSet != same['set']) {
      stdout.writeln(
        'Note: this receipt is already in the ${same['set']} set, so the '
        'photo stays there. Photos of one receipt must be in one set.',
      );
    }
  } else {
    // New receipts from reports have names like "report-test19".
    final reportReceipts = {
      for (final other in answers)
        if ((other['receipt'] as String).startsWith('report-'))
          other['receipt'],
    };
    final number = reportReceipts.length + 1;
    answer['receipt'] = 'report-$photo';
    answer['set'] = chosenSet ?? (number % 3 == 2 ? 'measure' : 'dev');
  }

  answers.add(answer);
  File(_answersFile).writeAsStringSync(
    '[\n${answers.map((entry) => '  ${jsonEncode(entry)}').join(',\n')}\n]\n',
  );

  stdout.writeln(
    'Added $photo (receipt ${answer['receipt']}, set ${answer['set']}).',
  );
  final notKnown = unknown.where((field) => field != 'vat').toList();
  if (notKnown.isNotEmpty) {
    stdout.writeln('Not counted, because not checked: ${notKnown.join(', ')}');
  }
}

// The next free photo name: test19, test20, ...
String _nextPhotoName() {
  var highest = 0;
  for (final file in Directory(_ocrFolder).listSync()) {
    final match = RegExp(r'test(\d+)\.json$').firstMatch(file.path);
    if (match != null) {
      final number = int.parse(match.group(1)!);
      if (number > highest) highest = number;
    }
  }
  return 'test${highest + 1}';
}

// Writes the OCR lines like the other files: one line of the photo per row.
// The numbers are masked again, in case the report was made by hand.
void _writeLines(String photo, List lines) {
  final rows = [
    for (final line in lines.cast<Map>())
      jsonEncode({
        'text': _mask(line['text'] as String),
        'corners': line['corners'],
      }),
  ];
  File('$_ocrFolder/$photo.json').writeAsStringSync('[${rows.join(',\n')}]\n');
}

// The same masking as maskReceiptNumbers in lib/utils/receipt_report.dart.
String _mask(String text) {
  return text
      .replaceAllMapped(RegExp(r'\d{6,}'), (match) => '0' * match[0]!.length)
      .replaceAllMapped(
        RegExp(r'(\*{2,}[\s*]*)(\d{1,4})'),
        (match) => match[1]! + '0' * match[2]!.length,
      );
}

// An answer for the same receipt: the same date and total.
Map<String, Object?>? _sameReceipt(
  List<Map<String, Object?>> answers,
  Map<String, Object?> answer,
  List<String> unknown,
) {
  if (unknown.contains('date') || unknown.contains('total')) return null;
  for (final other in answers) {
    final otherUnknown = (other['unknown'] as List? ?? const []);
    if (otherUnknown.contains('date') || otherUnknown.contains('total')) {
      continue;
    }
    if (other['date'] == answer['date'] && other['total'] == answer['total']) {
      return other;
    }
  }
  return null;
}
