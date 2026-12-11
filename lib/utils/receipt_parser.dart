// One product line read from a receipt. The amount is in kuruş.
// The name is empty when only the price could be read; the user types it.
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
// Matches a price inside a receipt row. OCR sometimes adds a space after the
// comma ("900, 00"). A space is not a thousands separator here, because
// "%10 455,00" (VAT rate and price) would be read as 10.455,00.
final _pricePattern = RegExp(
  r'(?<![%\d.,A-Za-z])\*?\s*((?:\d{1,3}(?:\.\d{3})+|\d+)[,.]\s?\d{1,2})(?![\d.,])',
);
// Matches what may follow the price at the end of an item row ("TL", ")").
final _priceEndPattern = RegExp(
  r'^\s*(?:TL|₺)?\s*[).:]?\s*$',
  caseSensitive: false,
);
// Matches Turkish receipt dates with a two or four digit year. The second
// separator may be lost by OCR ("15.112026"), and the year may be split by
// a space ("20 26").
final _datePattern = RegExp(
  r'(?<!\d)(\d{1,2})[./-](\d{1,2})(?:[./-](\d{4}|20\s\d{2}(?![:\d])|\d{2})|(\d{4}))(?!\d)',
);
// Matches a 24-hour time on the same line as a date.
final _timePattern = RegExp(r'(?<!\d)(\d{1,2}):(\d{2})(?!\d)');
// Matches characters that OCR reads instead of 0 or 1 between digits.
final _zeroLookAlikePattern = RegExp(r'(?<=\d)[)Oo](?=\d)');
final _oneLookAlikePattern = RegExp(r'(?<=\d)[lLI|](?=\d)');
// Matches the VAT rate printed between an item name and its price.
final _vatRatePattern = RegExp(r'%\s*0?(?:1|8|10|18|20)(?!\d)');
// Matches a VAT rate at the end of an item name that OCR misread, such as
// "CAY K10", "YEMEK Z10", "Yiyecek *10", "TATLI 10" or "YİYECEK 9".
final _vatRateEndPattern = RegExp(
  r'(?:\s+(?:[%*KZOo9]?0?(?:1|8|10|18|20)|9|%))+\s*$',
);
// Matches a plain VAT line such as "KDV  *68,34" or "KDV %20  *68,34",
// used only when there is no VAT total line. "KDV DAHİL" is not a VAT amount.
final _vatLinePattern = RegExp(r'^\*?\s*KDV(?!\s*DAH)');
// Matches a quantity row above a product row, such as "2 X 12,50",
// "9Adt X *25,00", "10,000 LT x 41,00" or "X 14,50" when OCR lost the count.
final _quantityPattern = RegExp(
  r'^\s*(?:(\d+(?:[,.]\d+)?)\s*(?:ADET|ADT|AD|KG|GR|LT|L|PK|M)?\.?\s*)?X\s*\*?\s*(\d+[,.]\s?\d{1,2})',
);
// Matches the quantity row of an e-invoice: "1 Adet x 614,00 TL/Adet".
// OCR often reads the 1 as "I".
final _invoiceQuantityPattern = RegExp(
  r'^\s*(\d+|[IL])\s*ADE?T\b\D*(\d+[,.]\s?\d{1,2})',
);
// Matches labels that cannot be product names.
final _nonItemPattern = RegExp(
  r'T[O0]PLA[MN]|TOP\s*KDV|KDV|NAKİT|NAKIT|KART|PARA\s*ÜSTÜ|PARA\s*USTU|ÖDENEN|ODENEN|İNDİRİM|INDIRIM|FİŞ|FIŞ|\bZ\s*NO|EKÜ|EKU|TARİH|TARIH|SAAT|MERSİS|MERSIS|VKN|\bVD\b|TEL',
);
// Matches common header labels and address words while finding the store.
final _headerPattern = RegExp(
  r'FİŞ|FIŞ|TARİH|TARIH|SAAT|VKN|VERGİ|VERGI|TEL|MERSİS|MERSIS|\bMAH\b|\bCAD\b|\bSOK\b|NO:|\bV\.?\s?D\b',
);
// Matches bank names printed on the card slip, which are not the store.
final _bankPattern = RegExp(
  r'GARANTİ|GARANTI|BBVA|AKBANK|ZİRAAT|ZIRAAT|HALKBANK|VAKIFBANK|QNB|ENPARA|KUVEYT|DENİZBANK|DENIZBANK|İŞ BANKASI|IS BANKASI',
);
// Matches letters in a possible store name.
final _letterPattern = RegExp(r'[A-ZÇĞİÖŞÜ]');
// Matches the separator between lira and kuruş.
final _decimalSeparatorPattern = RegExp(r'[,.]');
// Matches thousands separators in the lira part.
final _thousandsPattern = RegExp(r'[. ]');
// Matches line breaks in raw OCR text.
final _lineBreakPattern = RegExp(r'\r?\n');
// Matches digits while checking whether a store line is mostly numbers.
final _digitPattern = RegExp(r'\d');
// Matches extra stars and colons around an item name.
final _edgeMarksPattern = RegExp(r'^[\s*:;.]+|[\s*:;.]+$');
// Matches repeated spaces in an item name.
final _spacesPattern = RegExp(r'\s+');
// Matches an S or $ that OCR read instead of 5 after a price star ("*S4,55").
final _starFivePattern = RegExp(r'(?<=\*\s?)[S$](?=\d)');
// Matches the words of a label, for the label keys below.
final _wordPattern = RegExp(r'[^\s:./\-*]+');

String _matchText(String text) => text
    .replaceAll('i', 'İ')
    .replaceAll('ı', 'I')
    .toUpperCase()
    .replaceAll('0', 'O');

// The letters of a label without spaces, Turkish letters and digits that
// OCR reads instead of letters: "T0PL AM" and "TOPLAM" both become "TOPLAM",
// "F15 NO" becomes "FISNO". Words that are only digits are dropped.
String _labelKey(String text) {
  final key = StringBuffer();
  for (final match in _wordPattern.allMatches(text)) {
    final word = match.group(0)!;
    if (!RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü$]').hasMatch(word)) continue;
    for (final char in word.split('')) {
      final letter = _keyLetters[char] ?? char.toUpperCase();
      if (RegExp(r'^[A-Z]$').hasMatch(letter)) key.write(letter);
    }
  }
  return key.toString();
}

const _keyLetters = {
  'ç': 'C', 'Ç': 'C', 'ğ': 'G', 'Ğ': 'G', 'ı': 'I', 'İ': 'I', 'i': 'I',
  'ö': 'O', 'Ö': 'O', 'ş': 'S', 'Ş': 'S', 'ü': 'U', 'Ü': 'U',
  '0': 'O', '1': 'I', '5': 'S', '8': 'B', r'$': 'S',
  // Accents that OCR adds to plain letters.
  'Í': 'I', 'í': 'I', 'Ì': 'I', 'ì': 'I', 'É': 'E', 'é': 'E', 'È': 'E',
  'è': 'E', 'Á': 'A', 'á': 'A', 'À': 'A', 'à': 'A', 'Ó': 'O', 'ó': 'O',
  'Ú': 'U', 'ú': 'U', 'Ù': 'U', 'ù': 'U', 'ủ': 'U',
};

// How many letters must be added, removed or changed to turn [a] into [b].
int _distance(String a, String b) {
  var previous = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final current = [i];
    for (var j = 1; j <= b.length; j++) {
      final change = a[i - 1] == b[j - 1] ? 0 : 1;
      current.add(
        [
          current[j - 1] + 1,
          previous[j] + 1,
          previous[j - 1] + change,
        ].reduce((x, y) => x < y ? x : y),
      );
    }
    previous = current;
  }
  return previous[b.length];
}

// True when [key] is [label] with at most [mistakes] OCR mistakes.
bool _isLabel(String key, String label, int mistakes) =>
    key.isNotEmpty && _distance(key, label) <= mistakes;

// True when [key] starts with [label], allowing at most one OCR mistake.
bool _startsWithLabel(String key, String label) =>
    key.length >= label.length &&
    _isLabel(key.substring(0, label.length), label, 1);

enum _LineKind {
  vatTotal,
  plainVat,
  total,
  subtotal,
  payment,
  discount,
  header,
  other,
}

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

int? _priceAmount(RegExpMatch match) =>
    parseReceiptAmount(match.group(1)!.replaceAll(' ', ''));

DateTime? _readDate(String line) {
  final text = line
      .replaceAll(_zeroLookAlikePattern, '0')
      .replaceAll(_oneLookAlikePattern, '1');
  for (final match in _datePattern.allMatches(text)) {
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final yearText = (match.group(3) ?? match.group(4)!).replaceAll(' ', '');
    var year = int.parse(yearText);
    if (yearText.length == 2) year += 2000;
    if (day < 1 || month < 1 || month > 12 || year < 2000 || year > 2099) {
      continue;
    }
    final time = _timePattern.firstMatch(text);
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

// The price at the end of an item row, or null.
RegExpMatch? _endPrice(String line) {
  RegExpMatch? last;
  for (final match in _pricePattern.allMatches(line)) {
    last = match;
  }
  if (last == null || !_priceEndPattern.hasMatch(line.substring(last.end))) {
    return null;
  }
  return last;
}

// The last price anywhere in a label row: "TOPLAM 499,01 TL 1" gives 499,01.
int? _lineAmount(String line) {
  RegExpMatch? last;
  for (final match in _pricePattern.allMatches(line)) {
    last = match;
  }
  return last == null ? null : _priceAmount(last);
}

// The amount of a label row, or of the next row when the amount is alone
// on it ("T0PLAM" and "*37,50" on two rows).
int? _labelAmount(List<String> lines, int index) {
  final amount = _lineAmount(lines[index]);
  if (amount != null) return amount;
  if (index + 1 < lines.length) {
    final next = lines[index + 1];
    final price = _endPrice(next);
    if (price != null && next.substring(0, price.start).trim().isEmpty) {
      return _priceAmount(price);
    }
  }
  return null;
}

// The text before the last price, used to recognise labels such as TOPLAM.
// "TOPLAM 499,01 TL 1" gives "TOPLAM ".
String _labelPart(String line) {
  RegExpMatch? last;
  for (final match in _pricePattern.allMatches(line)) {
    last = match;
  }
  return last == null ? line : line.substring(0, last.start);
}

_LineKind _kindOf(String line) {
  final upper = _matchText(line);
  final key = _labelKey(_labelPart(line));
  if (key.contains('TOPKDV') ||
      key.contains('KDVTOPLAM') ||
      key.contains('TOPLAMKDV') ||
      _isLabel(key, 'TOPKDV', 2)) {
    return _LineKind.vatTotal;
  }
  if (_vatLinePattern.hasMatch(upper)) return _LineKind.plainVat;
  if (key.contains('INDIRIM')) return _LineKind.discount;
  if (_isLabel(key, 'TOPLAM', 1) ||
      key == 'TOP' ||
      _isLabel(key, 'GENELTOPLAM', 1)) {
    return _LineKind.total;
  }
  if (_isLabel(key, 'ARATOPLAM', 1)) return _LineKind.subtotal;
  if (_isLabel(key, 'NAKIT', 1) ||
      _isLabel(key, 'KREDI', 1) ||
      _isLabel(key, 'KREDIKARTI', 2) ||
      _isLabel(key, 'KKARTI', 1) ||
      _isLabel(key, 'ODENEN', 1)) {
    return _LineKind.payment;
  }
  // Header rows have no price: "FİŞ NO : 0029", "TARİH 22/11/2026", "SAAT",
  // the tax office and the address.
  if (_endPrice(line) == null &&
      (_isReceiptHeader(line) || _headerPattern.hasMatch(upper))) {
    return _LineKind.header;
  }
  return _LineKind.other;
}

// The rows printed between the store and the products: the date, the time
// and the receipt number ("F15 NO" is "FİŞ NO" read by OCR).
bool _isReceiptHeader(String line) {
  final key = _labelKey(line);
  return _readDate(line) != null ||
      _startsWithLabel(key, 'FISNO') ||
      _startsWithLabel(key, 'TARIH') ||
      _startsWithLabel(key, 'SAAT');
}

// The amount of a quantity row ("4 X 14,50" is 58,00), or null when the
// row is not a quantity row. When OCR lost the count, the price that tilted
// onto this row is used instead.
({int? amount})? _quantityRow(String line) {
  final upper = line.toUpperCase();
  final match =
      _quantityPattern.firstMatch(upper) ??
      _invoiceQuantityPattern.firstMatch(upper);
  if (match == null) return null;
  final unitPrice = parseReceiptAmount(match.group(2)!.replaceAll(' ', ''));
  final count = match.group(1);
  if (unitPrice == null) return (amount: null);
  if (count == null) {
    final rest = line.substring(match.end);
    return (amount: _lineAmount(rest));
  }
  return (amount: _multiply(count, unitPrice));
}

// Count times unit price with whole numbers: "10,000" x 4100 is 41000.
int? _multiply(String count, int unitPrice) {
  if (count == 'I' || count == 'L') return unitPrice;
  final parts = count.split(_decimalSeparatorPattern);
  final digits = int.tryParse(parts.join());
  if (digits == null) return null;
  var divider = 1;
  if (parts.length > 1) {
    for (var i = 0; i < parts.last.length; i++) {
      divider *= 10;
    }
  }
  return (digits * unitPrice + divider ~/ 2) ~/ divider;
}

// The cleaned product name before a price, or an empty name.
String _itemName(String text) {
  var name = text;
  final rate = _vatRatePattern.firstMatch(name);
  if (rate != null) name = name.substring(0, rate.start);
  return name
      .replaceAll(_vatRateEndPattern, '')
      .replaceAll(_edgeMarksPattern, '')
      .replaceAll(_spacesPattern, ' ')
      .trim();
}

// A name needs two letters; "K20" and "0013" are OCR noise, not names.
bool _hasName(String name) =>
    _letterPattern.allMatches(name.toUpperCase()).length >= 2;

ParsedReceipt parseReceiptText(String text) {
  if (text.trim().isEmpty) return const ParsedReceipt();
  final lines = text
      .split(_lineBreakPattern)
      .map((line) => line.trim().replaceAll(_starFivePattern, '5'))
      .where((line) => line.isNotEmpty)
      .toList();
  if (lines.isEmpty) return const ParsedReceipt();
  final kinds = lines.map(_kindOf).toList();

  String? storeName;
  var storeIndex = -1;
  for (var i = 0; i < lines.length && i < 4; i++) {
    final line = lines[i];
    final upper = _matchText(line);
    // The store name is above the date, the receipt number and the prices.
    // If the top of the receipt is cut off, there is no store name; the user
    // types it.
    if (_endPrice(line) != null || _isReceiptHeader(line)) break;
    if (kinds[i] == _LineKind.header) continue;
    if (kinds[i] != _LineKind.other) break;
    // "Mğz Adı: ..." is a label row, not the name itself.
    if (line.contains(':') || _bankPattern.hasMatch(upper)) continue;
    final letters = _letterPattern.allMatches(upper).length;
    final digits = _digitPattern.allMatches(line).length;
    if (letters < 3 || letters <= digits) continue;
    storeName = line;
    storeIndex = i;
    break;
  }

  DateTime? date;
  int? total;
  int? subtotal;
  int? paymentTotal;
  int? discount;
  int? totalDiscount;
  final vatAmounts = <int>[];
  int? plainVat;
  for (var i = 0; i < lines.length; i++) {
    if (date == null) {
      date = _readDate(lines[i]);
      // Many receipts print the time on the next row: "SAAT : 22:17:07".
      final time = i + 1 < lines.length
          ? _timePattern.firstMatch(lines[i + 1])
          : null;
      if (date != null &&
          !_timePattern.hasMatch(lines[i]) &&
          time != null &&
          int.parse(time.group(1)!) < 24 &&
          int.parse(time.group(2)!) < 60) {
        date = DateTime(
          date.year,
          date.month,
          date.day,
          int.parse(time.group(1)!),
          int.parse(time.group(2)!),
        );
      }
    }
    switch (kinds[i]) {
      case _LineKind.vatTotal:
        final amount = _labelAmount(lines, i);
        if (amount != null) vatAmounts.add(amount);
      case _LineKind.plainVat:
        // One line per VAT rate is possible, so the amounts are added up.
        final amount = _lineAmount(lines[i]);
        if (amount != null) plainVat = (plainVat ?? 0) + amount;
      case _LineKind.total:
        total ??= _labelAmount(lines, i);
      case _LineKind.subtotal:
        subtotal ??= _labelAmount(lines, i);
      case _LineKind.payment:
        paymentTotal ??= _labelAmount(lines, i);
      case _LineKind.discount:
        final amount = _lineAmount(lines[i]);
        if (amount == null) break;
        if (_labelKey(lines[i]).startsWith('TOPLAM')) {
          totalDiscount = amount;
        } else {
          discount = (discount ?? 0) + amount;
        }
      case _LineKind.header:
      case _LineKind.other:
        break;
    }
  }
  total ??= subtotal ?? paymentTotal;

  // VAT is part of the total, so a bigger amount is a misread row.
  int? vat;
  if (plainVat != null) vatAmounts.add(plainVat);
  for (final amount in vatAmounts) {
    if (total == null || amount < total) {
      vat = amount;
      break;
    }
  }

  final items = _readItems(lines, kinds, storeIndex);
  _fixItems(items, total, totalDiscount ?? discount);

  return ParsedReceipt(
    storeName: storeName,
    date: date,
    total: total,
    vat: vat,
    items: items,
  );
}

// Product rows are between the last header row (date, receipt number) and
// the first summary row (TOPKDV, TOPLAM, payment).
List<ParsedReceiptItem> _readItems(
  List<String> lines,
  List<_LineKind> kinds,
  int storeIndex,
) {
  const summaryKinds = [
    _LineKind.vatTotal,
    _LineKind.plainVat,
    _LineKind.total,
    _LineKind.subtotal,
    _LineKind.payment,
  ];
  var end = lines.length;
  for (var i = storeIndex + 1; i < lines.length; i++) {
    if (summaryKinds.contains(kinds[i])) {
      end = i;
      break;
    }
  }
  var start = storeIndex + 1;
  for (var i = start; i < end; i++) {
    if (kinds[i] == _LineKind.header) start = i + 1;
  }

  // On a tilted or crumpled receipt a name and its price may be read as two
  // rows. A name without a price waits for the next price, and a price
  // without a name waits for the next name.
  final items = <ParsedReceiptItem>[];
  String? waitingName;
  int? waitingAmount;
  var waitingFromQuantity = false;

  for (var i = start; i < end; i++) {
    final line = lines[i];
    final upper = _matchText(line);

    final quantity = _quantityRow(line);
    if (quantity != null) {
      waitingName = null;
      waitingAmount = quantity.amount;
      waitingFromQuantity = true;
      continue;
    }
    if (kinds[i] != _LineKind.other || _nonItemPattern.hasMatch(upper)) {
      waitingName = null;
      continue;
    }

    final price = _endPrice(line);
    final name = _itemName(
      price == null ? line : line.substring(0, price.start),
    );
    if (price == null) {
      if (!_hasName(name)) continue;
      if (waitingAmount != null) {
        items.add(ParsedReceiptItem(name: name, amount: waitingAmount));
        waitingAmount = null;
      } else {
        waitingName = name;
      }
      continue;
    }

    final amount = _priceAmount(price);
    if (amount == null || amount <= 0) continue;
    if (_hasName(name)) {
      items.add(ParsedReceiptItem(name: name, amount: amount));
      waitingName = null;
      waitingAmount = null;
    } else if (waitingName != null) {
      items.add(ParsedReceiptItem(name: waitingName, amount: amount));
      waitingName = null;
    } else {
      // Two prices in a row: the name of the first one was not read. Its
      // amount is kept with an empty name so the total still matches.
      if (waitingAmount != null && !waitingFromQuantity) {
        items.add(ParsedReceiptItem(name: '', amount: waitingAmount));
      }
      waitingAmount = amount;
      waitingFromQuantity = false;
    }
  }
  return items;
}

// Fixes item amounts with the printed total when the difference has a
// known cause. Nothing changes when the items already match the total.
void _fixItems(List<ParsedReceiptItem> items, int? total, int? discount) {
  if (total == null || items.isEmpty) return;
  var sum = items.fold(0, (sum, item) => sum + item.amount);
  if (sum == total) return;

  // 1. A discount under the items: share it out by the item amounts, so
  // the items add up to what was really paid.
  if (discount != null && sum - discount == total) {
    var left = total;
    for (var i = 0; i < items.length; i++) {
      final amount = i == items.length - 1
          ? left
          : (items[i].amount * total + sum ~/ 2) ~/ sum;
      left -= amount;
      items[i] = ParsedReceiptItem(name: items[i].name, amount: amount);
    }
    return;
  }

  // 2. The star before a price is sometimes read as a digit: "*58,00"
  // becomes "458,00". If removing the first digit of exactly one item makes
  // the items match the total, that item is fixed.
  var fixIndex = -1;
  var fixAmount = 0;
  for (var i = 0; i < items.length; i++) {
    final digits = items[i].amount.toString();
    if (digits.length < 4) continue;
    final amount = int.parse(digits.substring(1));
    if (sum - items[i].amount + amount == total) {
      if (fixIndex != -1) return;
      fixIndex = i;
      fixAmount = amount;
    }
  }
  if (fixIndex != -1) {
    items[fixIndex] = ParsedReceiptItem(
      name: items[fixIndex].name,
      amount: fixAmount,
    );
    return;
  }

  // 3. A single item that is less than 1 TL away from the total has a
  // misread kuruş part ("730,8" for 730,00).
  if (items.length == 1 && (items.first.amount - total).abs() < 100) {
    items[0] = ParsedReceiptItem(name: items.first.name, amount: total);
  }
}
