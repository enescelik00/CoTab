// One product line read from a receipt. The amount is in kuruş.
class ParsedReceiptItem {
  final String name;
  final int amount;
  const ParsedReceiptItem({required this.name, required this.amount});
}

// Fields may be missing because the user checks OCR results on the review screen.
class ParsedReceipt {
  final String? storeName;
  final DateTime? date;
  final int? total;
  final int? vat;
  final List<ParsedReceiptItem> items;
  const ParsedReceipt({
    this.storeName,
    this.date,
    this.total,
    this.vat,
    this.items = const [],
  });

  int get itemsTotal => items.fold(0, (sum, item) => sum + item.amount);
}

// Matches a decimal price, with optional dot or space thousands separators.
final _amountPattern = RegExp(
  r'(?:\d{1,3}(?:[. ]\d{3})+|\d+)[,.]\d{1,2}(?!\d)',
);
// Matches a decimal price at the end of a receipt row.
final _lastPricePattern = RegExp(
  r'(?:\*+\s*)?((?:\d{1,3}(?:[. ]\d{3})+|\d+)[,.]\d{1,2})\s*(?:TL|₺)?\s*$',
  caseSensitive: false,
);
// Matches Turkish receipt dates with a two or four digit year.
final _datePattern = RegExp(
  r'(?<!\d)(\d{1,2})[./-](\d{1,2})[./-](\d{4}|\d{2})(?!\d)',
);
// Matches a 24-hour time on the same line as a date.
final _timePattern = RegExp(r'(?<!\d)(\d{1,2}):(\d{2})(?!\d)');
// Matches the VAT rate printed between an item name and its price.
final _vatRatePattern = RegExp(r'%\s*0?(?:1|8|10|18|20)(?!\d)');
// Matches total labels, including common OCR readings of TOPLAM.
final _totalPattern = RegExp(r'(?:^|[^A-Z])(?:T[O0]PLA[MN]|TOP)(?=$|[^A-Z])');
// Matches receipt VAT total labels, not an item's VAT rate.
final _vatTotalPattern = RegExp(
  r'TOP\s*KDV|KDV\s*T[O0]PLA[MN]|T[O0]PLA[MN]\s*KDV',
);
// Matches a plain VAT line such as "KDV  *68,34" or "KDV %20  *68,34",
// used only when there is no VAT total line. "KDV DAHİL" is not a VAT amount.
final _vatLinePattern = RegExp(r'^\*?\s*KDV(?!\s*DAH)');
// Matches the first header rows after the store name (date, receipt number).
// The store name is printed above them, so the search stops here.
final _storeEndPattern = RegExp(r'FİŞ\s*NO|FIŞ\s*NO|TARİH|TARIH');
// Matches payment labels used only when no printed total is found.
final _paymentPattern = RegExp(
  r'NAKİT|NAKIT|KREDİ\s*KARTI|KREDI\s*KARTI|K\.?\s*KARTI|ÖDENEN|ODENEN',
);
// Matches labels that cannot be product names.
final _nonItemPattern = RegExp(
  r'T[O0]PLA[MN]|TOP\s*KDV|KDV|NAKİT|NAKIT|KART|PARA\s*ÜSTÜ|PARA\s*USTU|ÖDENEN|ODENEN|İNDİRİM|INDIRIM|FİŞ|FIŞ|\bZ\s*NO|EKÜ|EKU|TARİH|TARIH|SAAT|MERSİS|MERSIS|VKN|\bVD\b|TEL',
);
// Matches common header labels and address words while finding the store.
final _headerPattern = RegExp(
  r'FİŞ|FIŞ|TARİH|TARIH|SAAT|VKN|VERGİ|VERGI|TEL|MERSİS|MERSIS|\bMAH\b|\bCAD\b|\bSOK\b|NO:',
);
// Matches letters in a possible store name.
final _letterPattern = RegExp(r'[A-ZÇĞİÖŞÜ]');
// Matches a quantity-only row above a product row, such as "2 X 12,50",
// "2 AD X 12,50" or "10,000 LT x 41,00" (amount, optional unit, X, unit price).
final _quantityPattern = RegExp(
  r'^\s*\d+(?:[,.]\d+)?\s*(?:ADET|AD|KG|GR|LT|L|PK|M)?\.?\s*[X*]\s*\d+[,.]\d{1,2}\s*(?:TL|₺)?\s*$',
);
// Matches the separator between lira and kuruş.
final _decimalSeparatorPattern = RegExp(r'[,.]');
// Matches thousands separators in the lira part.
final _thousandsPattern = RegExp(r'[. ]');
// Matches line breaks in raw OCR text.
final _lineBreakPattern = RegExp(r'\r?\n');
// Matches digits while checking whether a store line is mostly numbers.
final _digitPattern = RegExp(r'\d');
// Matches extra stars around an item name.
final _edgeStarsPattern = RegExp(r'^\s*\*+|\*+\s*$');
// Matches repeated spaces in an item name.
final _spacesPattern = RegExp(r'\s+');

String _matchText(String text) => text
    .replaceAll('i', 'İ')
    .replaceAll('ı', 'I')
    .toUpperCase()
    .replaceAll('0', 'O');

int? parseReceiptAmount(String text) {
  for (final match in _amountPattern.allMatches(text)) {
    if (match.start > 0 && text[match.start - 1] == '%') continue;
    final value = match.group(0)!;
    final separator = value.lastIndexOf(_decimalSeparatorPattern);
    final lira = int.tryParse(
      value.substring(0, separator).replaceAll(_thousandsPattern, ''),
    );
    final fraction = value.substring(separator + 1);
    final kurus = int.tryParse(
      fraction.length == 1 ? '${fraction}0' : fraction,
    );
    if (lira != null && kurus != null) return lira * 100 + kurus;
  }
  return null;
}

DateTime? _readDate(String line) {
  for (final match in _datePattern.allMatches(line)) {
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    var year = int.parse(match.group(3)!);
    if (match.group(3)!.length == 2) year += 2000;
    if (day < 1 || month < 1 || month > 12) continue;
    final time = _timePattern.firstMatch(line);
    final hour = time == null ? 0 : int.parse(time.group(1)!);
    final minute = time == null ? 0 : int.parse(time.group(2)!);
    if (hour > 23 || minute > 59) continue;
    final date = DateTime(year, month, day, hour, minute);
    if (date.year == year && date.month == month && date.day == day) {
      return date;
    }
  }
  return null;
}

int? _lineAmount(String line) {
  final match = _lastPricePattern.firstMatch(line);
  return match == null ? null : parseReceiptAmount(match.group(1)!);
}

int? _labelAmount(List<String> lines, int index) {
  final amount = _lineAmount(lines[index]);
  if (amount != null) return amount;
  if (index + 1 < lines.length) {
    final next = lines[index + 1];
    final price = _lastPricePattern.firstMatch(next);
    if (price != null && next.substring(0, price.start).trim().isEmpty) {
      return parseReceiptAmount(price.group(1)!);
    }
  }
  return null;
}

ParsedReceipt parseReceiptText(String text) {
  if (text.trim().isEmpty) return const ParsedReceipt();
  final lines = text
      .split(_lineBreakPattern)
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (lines.isEmpty) return const ParsedReceipt();

  String? storeName;
  var storeIndex = -1;
  for (var i = 0; i < lines.length && i < 4; i++) {
    final line = lines[i];
    final upper = _matchText(line);
    // The store name is above the date and receipt number. If the top of
    // the receipt is cut off, there is no store name; the user types it.
    if (_readDate(line) != null || _storeEndPattern.hasMatch(upper)) break;
    if (!_letterPattern.hasMatch(upper) || _headerPattern.hasMatch(upper)) {
      continue;
    }
    final letters = _letterPattern.allMatches(upper).length;
    final digits = _digitPattern.allMatches(line).length;
    if (letters <= digits) continue;
    storeName = line;
    storeIndex = i;
    break;
  }

  DateTime? date;
  int? vat;
  int? plainVat;
  int? plainTotal;
  int? subtotal;
  int? paymentTotal;
  var totalIndex = lines.length;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final upper = _matchText(line);
    date ??= _readDate(line);
    if (_vatTotalPattern.hasMatch(upper)) {
      vat = _labelAmount(lines, i) ?? vat;
    } else if (_vatLinePattern.hasMatch(upper)) {
      // One line per VAT rate is possible, so the amounts are added up.
      final amount = _lineAmount(line);
      if (amount != null) plainVat = (plainVat ?? 0) + amount;
    } else if (_totalPattern.hasMatch(upper)) {
      final amount = _labelAmount(lines, i);
      if (amount != null) {
        if (upper.contains('ARA')) {
          subtotal = amount;
        } else {
          plainTotal = amount;
          totalIndex = i;
        }
      }
    } else if (_paymentPattern.hasMatch(upper)) {
      paymentTotal = _labelAmount(lines, i) ?? paymentTotal;
    }
  }

  final items = <ParsedReceiptItem>[];
  for (var i = storeIndex + 1; i < totalIndex; i++) {
    final line = lines[i];
    final upper = _matchText(line);
    // Discounts are skipped, so their value may explain a total difference.
    if (_nonItemPattern.hasMatch(upper) ||
        _totalPattern.hasMatch(upper) ||
        _quantityPattern.hasMatch(line.toUpperCase()) ||
        _datePattern.hasMatch(line)) {
      continue;
    }
    final price = _lastPricePattern.firstMatch(line);
    if (price == null) continue;
    final amount = parseReceiptAmount(price.group(1)!);
    if (amount == null || amount <= 0) continue;
    var name = line.substring(0, price.start);
    final rate = _vatRatePattern.firstMatch(name);
    if (rate != null) name = name.substring(0, rate.start);
    name = name
        .replaceAll(_edgeStarsPattern, '')
        .replaceAll(_spacesPattern, ' ')
        .trim();
    if (name.isEmpty || !_letterPattern.hasMatch(_matchText(name))) continue;
    items.add(ParsedReceiptItem(name: name, amount: amount));
  }

  return ParsedReceipt(
    storeName: storeName,
    date: date,
    total: plainTotal ?? subtotal ?? paymentTotal,
    vat: vat ?? plainVat,
    items: items,
  );
}
