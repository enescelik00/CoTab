import 'receipt_text.dart';

// One product line read from a receipt. The amount is in kuruş.
// The name is empty when only the price could be read; the user types it.
class ParsedReceiptItem {
  final String name;
  final int amount;
  // How many were bought ("9 Adt X 25,00" is 9), only when more than one.
  // The amount is then [quantity] times the unit price.
  final int? quantity;
  // True when the name may be misread ("HAULC PAKET"); the user checks it.
  final bool checkName;
  const ParsedReceiptItem({
    required this.name,
    required this.amount,
    this.quantity,
    this.checkName = false,
  });
}

// Fields may be missing because the user checks OCR results on the review screen.
class ParsedReceipt {
  final String? storeName;
  final DateTime? date;
  final int? total;
  final int? vat;
  // The discount printed under the items ("TOPLAM İNDİRİM 174,99"). The
  // items keep their printed prices, so items minus discount is the total.
  // Null when there is no discount.
  final int? discount;
  final List<ParsedReceiptItem> items;
  const ParsedReceipt({
    this.storeName,
    this.date,
    this.total,
    this.vat,
    this.discount,
    this.items = const [],
  });

  int get itemsTotal => items.fold(0, (sum, item) => sum + item.amount);
}

// Shares a discount out over item amounts by their size, so the items add
// up to what was really paid. Used for the item split, where every item is
// paid by the people who had it. [amounts] and the result are in kuruş.
// Example: 600,00 and 74,00 with a discount of 174,99 give 444,21 and 54,80.
List<int> shareReceiptDiscount(List<int> amounts, int discount) {
  var sum = 0;
  for (final amount in amounts) {
    sum += amount;
  }
  if (sum <= 0 || discount <= 0 || discount >= sum) return List.of(amounts);
  final paid = sum - discount;
  var left = paid;
  final result = <int>[];
  for (var i = 0; i < amounts.length; i++) {
    // The last item gets what is left, so nothing is lost by rounding.
    final amount = i == amounts.length - 1
        ? left
        : (amounts[i] * paid + sum ~/ 2) ~/ sum;
    left -= amount;
    result.add(amount);
  }
  return result;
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
// separator may be lost by OCR ("15.112026"), the year may be split by a
// space ("20 26"), and a space may follow a separator ("06/11/ 2026").
final _datePattern = RegExp(
  r'(?<!\d)(\d{1,2})[./-]\s?(\d{1,2})(?:[./-]\s?(\d{4}|20\s\d{2}(?![:\d])|\d{2})|(\d{4}))(?!\d)',
);
// Matches a 24-hour time on the same line as a date.
// OCR may add a space after the colon ("19: 25").
final _timePattern = RegExp(r'(?<!\d)(\d{1,2}):\s?(\d{2})(?!\d)');
// Matches a time after SAAT whose colon was lost: "SAAT 19 25".
final _timeWithoutColonPattern = RegExp(r'^SAAT\W*(\d{1,2})\s(\d{2})(?!\d)');
// Matches characters that OCR reads instead of 0 or 1 between digits.
// "10.12.2)25", "15/O8/2026", "l5/08/2026" and "28/I1/2026".
final _zeroLookAlikePattern = RegExp(
  r'(?<=\d)[)Oo](?=\d)|(?<=[./-])[Oo](?=\d)|(?<![A-Za-z])[Oo](?=\d[./-])',
);
final _oneLookAlikePattern = RegExp(
  r'(?<=\d)[lLI|](?=\d)|(?<=[./-])[lI|](?=\d)|(?<![A-Za-z])[lI|](?=\d[./-])',
);
// Matches the VAT rate printed between an item name and its price.
final _vatRatePattern = RegExp(r'%\s*0?(?:1|8|10|18|20)(?!\d)');
// Matches a VAT rate at the end of an item name that OCR misread, such as
// "CAY K10", "YEMEK Z10", "Yiyecek *10", "Büyük Yo10", "TATLI 10",
// "YİYECEK 9", "YİYECEK 710", "GÜVEÇ X18" or "PAS S10".
final _vatRateEndPattern = RegExp(
  r'(?:\s+(?:[%*KZYOoXS79]{0,2}0?(?:1|8|10|18|20)|9|%))+\s*$',
);
// Matches a plain VAT line such as "KDV  *68,34" or "KDV %20  *68,34",
// used only when there is no VAT total line. "KDV DAHİL" is not a VAT amount.
// "KDV MATRAHI" is the amount without VAT, not the VAT.
final _vatLinePattern = RegExp(r'^\*?\s*KDV(?!\s*DAH)(?!.*MATRAH)');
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
  r'T[O0]PLA[MN]|TOP\s*KDV|KDV|NAKİT|NAKIT|PARA\s*ÜSTÜ|PARA\s*USTU|ÖDENEN|ODENEN|İNDİRİM|INDIRIM|İSKONTO|ISKONTO|FİŞ|FIŞ|\bZ\s*NO|EKÜ|EKU|TAR[İI]H(?![A-ZÇĞİÖŞÜ])|\bSAAT\s*[:\d]|MERSİS|MERSIS|VKN|\bVD\b|\bTEL\s*[:\d]',
);
// Matches common header labels and address words while finding the store.
final _headerPattern = RegExp(
  r'FİŞ|FIŞ|TAR[İI]H(?![A-ZÇĞİÖŞÜ])|\bSAAT\s*(?:[:\d]|$)|VKN|VERGİ|VERGI|\bTEL\s*(?:[:\d.]|$)|MERSİS|MERSIS|\bMAH\b|\bCAD\b|\bSOK\b|CADDES|SOKA[KĞ]|MAHALLES|BULVAR|NO:|\bV\.?\s?D\b',
);
// Matches the value after a label: "SAAT : 13:46", "FİŞ NO 0029".
final _labelValuePattern = RegExp(r'[\d:]');
// Matches bank names printed on the card slip, which are not the store.
final _bankPattern = RegExp(
  r'GARANTİ|GARANTI|BBVA|AKBANK|ZİRAAT|ZIRAAT|HALKBANK|VAKIFBANK|QNB|ENPARA|KUVEYT|DENİZBANK|DENIZBANK|İŞ BANKASI|IS BANKASI',
);
// Matches a web address, where the store chain is often printed.
final _webAddressPattern = RegExp(r'WW|HTTP|\.COM', caseSensitive: false);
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
// Matches a letter that OCR put in front of a price alone on its row
// ("K29,50", "E1,00").
final _letterBeforePricePattern = RegExp(
  r'^[A-Za-z]\s?(?=\*?\d+[,.]\s?\d{2}$)',
);
// Matches a price whose comma OCR read as a space at the end of a quantity
// row: "X 14,50 CI 58 00".
final _priceWithoutCommaPattern = RegExp(r'(?<!\d)(\d+)\s(\d{2})\s*$');
// Matches a row that continues the product name above it: it starts with
// "(" or with a weight, such as "(800 gr. + 400 gr.)" under
// "%50 Kampanyalı Çiğ Köfte".
final _nameContinuationPattern = RegExp(
  r'^(?:\(|\d+(?:[.,]\d+)?\s?(?:GR|G|KG|ML|LT|L|CL)\b)',
  caseSensitive: false,
);
// Matches a "+" that OCR read as "t" between two weights: "800 gr. t 400".
final _plusPattern = RegExp(
  r'(?<=(?:GR|G|KG|ML|LT|L|CL)\.?)\s+[tT]\s+(?=\d)',
  caseSensitive: false,
);
String _matchText(String text) => text
    .replaceAll('i', 'İ')
    .replaceAll('ı', 'I')
    .toUpperCase()
    .replaceAll('0', 'O');

// True when [key] starts with [label], allowing at most one OCR mistake.
bool _startsWithLabel(String key, String label) =>
    key.length >= label.length &&
    isCloseLabel(key.substring(0, label.length), label, 1);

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
  final key = receiptLabelKey(_labelPart(line));
  // "TOPLAM KDV DAHİL" is the total with VAT, not the VAT.
  if (key.contains('DAHIL') && key.contains('TOPLAM')) return _LineKind.total;
  // Two wrong letters only when KD or DV is still there ("TuPrDV"), so a
  // product such as "TOPKEK" is not the VAT.
  if (key.contains('TOPKDV') ||
      isCloseLabel(key, 'KDVTOPLAM', 1) ||
      isCloseLabel(key, 'TOPLAMKDV', 1) ||
      isCloseLabel(key, 'TOPKDV', 1) ||
      (isCloseLabel(key, 'TOPKDV', 2) &&
          (key.contains('KD') || key.contains('DV')))) {
    return _LineKind.vatTotal;
  }
  if (_vatLinePattern.hasMatch(upper)) return _LineKind.plainVat;
  if (key.contains('INDIRIM') || key.contains('ISKONTO')) {
    return _LineKind.discount;
  }
  if (isCloseLabel(key, 'TOPLAM', 1) || isCloseLabel(key, 'GENELTOPLAM', 1)) {
    return _LineKind.total;
  }
  if (isCloseLabel(key, 'ARATOPLAM', 1)) return _LineKind.subtotal;
  if (isCloseLabel(key, 'NAKIT', 1) ||
      isCloseLabel(key, 'KREDI', 1) ||
      isCloseLabel(key, 'KREDIKARTI', 2) ||
      isCloseLabel(key, 'KKARTI', 1) ||
      isCloseLabel(key, 'ODENEN', 1)) {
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
  final key = receiptLabelKey(line);
  if (_readDate(line) != null) return true;
  // "SAAT KULESİ" and "TARIM KREDİ" are names: a label row is the label
  // alone or has its value (digits, ":") after it.
  final hasValue = _labelValuePattern.hasMatch(line);
  for (final label in ['FISNO', 'TARIH', 'SAAT']) {
    if (_startsWithLabel(key, label) &&
        (key.length == label.length || hasValue)) {
      return true;
    }
  }
  return false;
}

// The amount of a quantity row ("4 X 14,50" is 58,00), or null when the
// row is not a quantity row. When OCR lost the count, the price that tilted
// onto this row is used instead.
({int? amount, int? count})? _quantityRow(String line) {
  final upper = line.toUpperCase();
  final match =
      _quantityPattern.firstMatch(upper) ??
      _invoiceQuantityPattern.firstMatch(upper);
  if (match == null) return null;
  final unitPrice = parseReceiptAmount(match.group(2)!.replaceAll(' ', ''));
  final count = match.group(1);
  if (unitPrice == null) return (amount: null, count: null);
  if (count == null) {
    final rest = line.substring(match.end);
    final amount = _lineAmount(rest);
    if (amount != null) return (amount: amount, count: null);
    // "X 14,50 CI 58 00": the comma of 58,00 was read as a space. It is
    // only used when it is a whole number of unit prices.
    final noComma = _priceWithoutCommaPattern.firstMatch(rest);
    if (noComma == null) return (amount: null, count: null);
    final total =
        int.parse(noComma.group(1)!) * 100 + int.parse(noComma.group(2)!);
    return (
      amount: total > 0 && total % unitPrice == 0 ? total : null,
      count: null,
    );
  }
  // Only a whole count is a number of pieces; "0,750" is a weight.
  final pieces = int.tryParse(count);
  return (amount: _multiply(count, unitPrice), count: pieces);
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
  name = name
      .replaceAll(_vatRateEndPattern, '')
      .replaceAll(_edgeMarksPattern, '')
      .replaceAll(_spacesPattern, ' ')
      .trim();
  return cleanReceiptItemName(name);
}

// A name needs two letters; "K20" and "0013" are OCR noise, not names.
bool _hasName(String name) =>
    _letterPattern.allMatches(name.toUpperCase()).length >= 2;

ParsedReceipt parseReceiptText(String text) {
  if (text.trim().isEmpty) return const ParsedReceipt();
  final lines = text
      .split(_lineBreakPattern)
      .map(
        (line) => line
            .trim()
            .replaceAll(_starFivePattern, '5')
            .replaceFirst(_letterBeforePricePattern, ''),
      )
      .where((line) => line.isNotEmpty)
      .toList();
  if (lines.isEmpty) return const ParsedReceipt();
  final kinds = lines.map(_kindOf).toList();

  // Rows that may be the store name. The store name is above the date, the
  // receipt number and the prices. If the top of the receipt is cut off,
  // there is no store name; the user types it.
  final storeRows = <int>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final upper = _matchText(line);
    if (_endPrice(line) != null || _isReceiptHeader(line)) break;
    if (kinds[i] == _LineKind.header) continue;
    if (kinds[i] != _LineKind.other) break;
    // "Mğz Adı: ..." is a label row, not the name itself.
    if (line.contains(':') || _bankPattern.hasMatch(upper)) continue;
    final letters = _letterPattern.allMatches(upper).length;
    final digits = _digitPattern.allMatches(line).length;
    if (letters < 3 || letters <= digits) continue;
    storeRows.add(i);
  }
  // Many receipts print the owner's name ("ASLI KURTULUŞ") under the store
  // name, so the row above it is the store. This also works when another
  // paper lies above the receipt in the photo. Otherwise the first row at
  // the top is the store.
  var storeIndex = -1;
  for (final i in storeRows) {
    if (storeRows.contains(i - 1) && isOwnerName(cleanStoreName(lines[i]))) {
      storeIndex = i - 1;
      // "MİGROS" / "KADIKÖY ŞUBESİ" / owner: the branch row is not the name.
      while (receiptLabelKey(lines[storeIndex]).contains('SUBE') &&
          storeRows.contains(storeIndex - 1)) {
        storeIndex--;
      }
      break;
    }
  }
  if (storeIndex == -1 && storeRows.isNotEmpty && storeRows.first < 4) {
    storeIndex = storeRows.first;
  }
  String? storeName;
  if (storeIndex != -1) {
    // A badly read name ("Ngz Rd Hal iteas") is not shown; the user types it.
    final name = cleanStoreName(lines[storeIndex]);
    if (isReadableStoreName(name)) storeName = name;
    // "EROL USTA" and "PİDE VE GÜVEÇ SALONU" on the next row are one name.
    // The owner's name and the address are not part of it.
    final next = storeIndex + 1;
    if (storeName != null && storeRows.contains(next)) {
      final more = cleanStoreName(lines[next]);
      if (hasBusinessWord(more) &&
          !isOwnerName(more) &&
          isReadableStoreName(more) &&
          !_digitPattern.hasMatch(more)) {
        storeName = '$storeName $more';
      }
    }
  }
  // When the name could not be read, a known chain is looked for in the top
  // rows and in the web address, even when OCR read it badly ("ni01 YENI"
  // and "al01.com" are A101).
  storeName ??= findStoreChain([
    for (var i = 0; i < lines.length && i < 4; i++)
      if (_endPrice(lines[i]) == null) lines[i],
    for (final line in lines)
      if (_webAddressPattern.hasMatch(line)) line,
  ]);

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
      final next = i + 1 < lines.length ? _matchText(lines[i + 1]) : '';
      final time =
          _timePattern.firstMatch(next) ??
          _timeWithoutColonPattern.firstMatch(next);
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
        // GENEL TOPLAM and "TOPLAM KDV DAHİL" are printed after TOPLAM and
        // are what was paid.
        final amount = _labelAmount(lines, i);
        final key = receiptLabelKey(lines[i]);
        if (key.startsWith('GENEL') || key.contains('DAHIL')) {
          total = amount ?? total;
        } else {
          total ??= amount;
        }
      case _LineKind.subtotal:
        subtotal ??= _labelAmount(lines, i);
      case _LineKind.payment:
        paymentTotal ??= _labelAmount(lines, i);
      case _LineKind.discount:
        final amount = _lineAmount(lines[i]);
        if (amount == null) break;
        if (receiptLabelKey(lines[i]).startsWith('TOPLAM')) {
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

  // VAT is at most 20% of the price without VAT, so at most a sixth of the
  // total. A bigger amount is a misread row or a star read as a digit.
  int? vat;
  if (plainVat != null) vatAmounts.add(plainVat);
  for (final amount in vatAmounts) {
    if (_isVatOf(amount, total)) {
      vat = amount;
      break;
    }
    final starFixed = _withoutFirstDigit(amount);
    // An amount equal to the total is the total read on the wrong row.
    if (total != null &&
        amount < total &&
        starFixed != null &&
        _isVatOf(starFixed, total)) {
      vat = starFixed;
      break;
    }
  }
  // On a crumpled receipt the VAT amount may be read alone on the row
  // above its label ("2,22" and "TOPKDY 208,00"). That row is not an item.
  final skipRows = <int>{};
  final vatRow = kinds.indexOf(_LineKind.vatTotal);
  if (vat == null && vatRow > 0) {
    final above = lines[vatRow - 1];
    final price = _endPrice(above);
    final amount = price == null ? null : _priceAmount(price);
    if (amount != null &&
        above.substring(0, price!.start).trim().isEmpty &&
        total != null &&
        _isVatOf(amount, total)) {
      vat = amount;
      skipRows.add(vatRow - 1);
    }
  }

  final printedDiscount = totalDiscount ?? discount;
  var items = _readItems(lines, kinds, storeIndex, skipRows, total);
  // The amount above the label was a price after all: without it the
  // items do not match the total.
  if (skipRows.isNotEmpty &&
      _sumOf(items) != total &&
      _sumOf(items) - (printedDiscount ?? 0) != total) {
    vat = null;
    items = _readItems(lines, kinds, storeIndex, {}, total);
  }

  // The star before a price is sometimes read as a digit ("*87,50" as
  // "187,50"). When the card payment and the items both show the amount
  // without that digit, it is the real total. A partial card payment does
  // not change the total.
  if (total != null &&
      paymentTotal != null &&
      _withoutFirstDigit(total) == paymentTotal &&
      _sumOf(items) == paymentTotal) {
    total = paymentTotal;
    // The VAT row may have the same misread star ("17,95" for "*7,95").
    if (vat != null && !_isVatOf(vat, total)) {
      final starFixed = _withoutFirstDigit(vat);
      vat = starFixed != null && _isVatOf(starFixed, total) ? starFixed : null;
    }
  }
  final itemsDiscount = _fixItems(items, total, printedDiscount, vat);

  return ParsedReceipt(
    storeName: storeName,
    date: date,
    total: total,
    vat: vat,
    discount: itemsDiscount,
    items: [for (final item in items) _finishItem(item)],
  );
}

// Checks the name and the quantity of a read item. A name that is only OCR
// noise is left empty ("Name could not be read"); a name that may be
// misread gets a note. The quantity is kept only when the amount is a
// whole number of unit prices, so a fixed amount does not show a wrong one.
ParsedReceiptItem _finishItem(ParsedReceiptItem item) {
  final read = itemNameRead(item.name);
  final quantity = item.quantity;
  final keepQuantity =
      quantity != null && quantity > 1 && item.amount % quantity == 0;
  return ParsedReceiptItem(
    name: read == ItemNameRead.unreadable ? '' : item.name,
    amount: item.amount,
    quantity: keepQuantity ? quantity : null,
    checkName: read == ItemNameRead.check,
  );
}

// Product rows are between the last header row (date, receipt number) and
// the first summary row (TOPKDV, TOPLAM, payment).
List<ParsedReceiptItem> _readItems(
  List<String> lines,
  List<_LineKind> kinds,
  int storeIndex,
  Set<int> skipRows,
  int? total,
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
  // Header rows come before the first price. A product name with "TEL" or
  // "SAAT" in it further down does not move the start.
  var start = storeIndex + 1;
  for (var i = start; i < end; i++) {
    if (_endPrice(lines[i]) != null || _quantityRow(lines[i]) != null) break;
    if (kinds[i] == _LineKind.header) start = i + 1;
  }

  // On a tilted or crumpled receipt a name and its price may be read as two
  // rows. A name without a price waits for the next price, and a price
  // without a name waits for the next name.
  final items = <ParsedReceiptItem>[];
  String? waitingName;
  int? waitingAmount;
  var waitingFromQuantity = false;
  // The count of the quantity row the waiting amount came from.
  int? waitingCount;
  // True when the last item had its name and price on one row.
  var lastHadPrice = false;

  for (var i = start; i < end; i++) {
    if (skipRows.contains(i)) continue;
    final line = lines[i];
    final upper = _matchText(line);

    final quantity = _quantityRow(line);
    if (quantity != null) {
      waitingName = null;
      waitingAmount = quantity.amount;
      waitingFromQuantity = true;
      waitingCount = quantity.count;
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
        items.add(
          ParsedReceiptItem(
            name: name,
            amount: waitingAmount,
            quantity: waitingFromQuantity ? waitingCount : null,
          ),
        );
        waitingAmount = null;
        lastHadPrice = false;
      } else if (lastHadPrice &&
          _nameContinuationPattern.hasMatch(line) &&
          _isLastNameRow(lines, i, end, skipRows)) {
        // "(800 gr. + 400 gr.)" under "%50 Kampanyalı Çiğ Köfte 614,00".
        final last = items.removeLast();
        final more = line
            .replaceAll(_plusPattern, ' + ')
            .replaceAll(_spacesPattern, ' ')
            .trim();
        items.add(
          ParsedReceiptItem(name: '${last.name} $more', amount: last.amount),
        );
        lastHadPrice = false;
      } else {
        waitingName = name;
      }
      continue;
    }

    final amount = _priceAmount(price);
    if (amount == null || amount <= 0) continue;
    if (_hasName(name)) {
      // "4 X 14,50" above "ÜLKER ... *58,00": the price is the quantity
      // row's amount, so the item has that count.
      final fromQuantity =
          waitingFromQuantity &&
          waitingAmount != null &&
          waitingAmount == amount;
      items.add(
        ParsedReceiptItem(
          name: name,
          amount: amount,
          quantity: fromQuantity ? waitingCount : null,
        ),
      );
      waitingName = null;
      waitingAmount = null;
      lastHadPrice = true;
    } else if (waitingName != null) {
      items.add(ParsedReceiptItem(name: waitingName, amount: amount));
      waitingName = null;
      lastHadPrice = false;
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
  // A last price without a name ("*600,00" on a far photo) is kept when it
  // makes the items match the total.
  if (waitingAmount != null && total != null) {
    final sum = items.fold(0, (sum, item) => sum + item.amount);
    if (sum + waitingAmount == total) {
      items.add(ParsedReceiptItem(name: '', amount: waitingAmount));
    }
  }
  return items;
}

// True when the next row after [index] is a quantity row or no item row,
// so a name on row [index] has no price of its own below it.
bool _isLastNameRow(List<String> lines, int index, int end, Set<int> skipRows) {
  var next = index + 1;
  while (skipRows.contains(next)) {
    next++;
  }
  return next >= end || _quantityRow(lines[next]) != null;
}

int _sumOf(List<ParsedReceiptItem> items) =>
    items.fold(0, (sum, item) => sum + item.amount);

// True when [amount] can be the VAT of [total].
bool _isVatOf(int amount, int? total) =>
    amount > 0 && (total == null || amount * 6 <= total + 6);

// The amount without its first digit, for a star read as a digit:
// 18750 gives 8750. Null for amounts under 10,00.
int? _withoutFirstDigit(int amount) {
  final digits = amount.toString();
  if (digits.length < 4) return null;
  return int.parse(digits.substring(1));
}

// True when [vat] is the VAT of [total] at one of the Turkish VAT rates,
// so the total is surely read right.
bool _vatFitsTotal(int? vat, int total) {
  if (vat == null) return false;
  for (final rate in [1, 8, 10, 18, 20]) {
    final expected = (total * rate + (100 + rate) ~/ 2) ~/ (100 + rate);
    if ((expected - vat).abs() <= 1) return true;
  }
  return false;
}

// Digits that OCR often reads as each other.
const _lookAlikeDigits = ['08', '06', '09', '38', '56', '68', '17', '58'];

// True when [read] and [real] have the same number of digits and differ
// only in one or two look-alike digits: 64808 and 64000 (8 for 0).
bool _isMisreadAmount(int read, int real) {
  final a = read.toString();
  final b = real.toString();
  if (a.length != b.length || a == b) return false;
  var changes = 0;
  for (var i = 0; i < a.length; i++) {
    if (a[i] == b[i]) continue;
    changes++;
    final pair = a[i].compareTo(b[i]) < 0 ? a[i] + b[i] : b[i] + a[i];
    if (!_lookAlikeDigits.contains(pair)) return false;
  }
  return changes <= 2;
}

// Fixes item amounts with the printed total when the difference has a
// known cause. Nothing changes when the items already match the total.
// Returns the discount when the items minus the discount are the total;
// the items then keep their printed prices, as on the receipt.
int? _fixItems(
  List<ParsedReceiptItem> items,
  int? total,
  int? discount,
  int? vat,
) {
  if (total == null || items.isEmpty) return null;
  var sum = _sumOf(items);
  if (sum == total) return null;
  // 1. A discount under the items ("ARA TOPLAM 674,00", "İNDİRİM 174,99").
  if (discount != null && sum - discount == total) return discount;

  // 2. The star before a price is sometimes read as a digit: "*58,00"
  // becomes "458,00". If removing the first digit of exactly one item makes
  // the items match the total, that item is fixed.
  var fixIndex = -1;
  var fixAmount = 0;
  var found = 0;
  for (var i = 0; i < items.length; i++) {
    final digits = items[i].amount.toString();
    if (digits.length < 4) continue;
    final amount = int.parse(digits.substring(1));
    if (sum - items[i].amount + amount == total) {
      found++;
      fixIndex = i;
      fixAmount = amount;
    }
  }
  if (found > 1) return null;
  if (found == 1) {
    items[fixIndex] = ParsedReceiptItem(
      name: items[fixIndex].name,
      amount: fixAmount,
    );
    return null;
  }

  // 3. A single item that is less than 1 TL away from the total has a
  // misread kuruş part ("730,8" for 730,00).
  if (items.length == 1 && (items.first.amount - total).abs() < 100) {
    items[0] = ParsedReceiptItem(name: items.first.name, amount: total);
    return null;
  }

  // 4. One item with look-alike digits ("648,08" for 640,00), when the VAT
  // shows that the total is read right. Only small differences (at most 5%
  // of the total) are fixed; a bigger one is more likely a row that was not
  // read, such as a coupon.
  if (!_vatFitsTotal(vat, total) || (sum - total).abs() * 20 > total) {
    return null;
  }
  found = 0;
  for (var i = 0; i < items.length; i++) {
    final amount = items[i].amount - (sum - total);
    if (amount > 0 && _isMisreadAmount(items[i].amount, amount)) {
      found++;
      fixIndex = i;
      fixAmount = amount;
    }
  }
  if (found == 1) {
    items[fixIndex] = ParsedReceiptItem(
      name: items[fixIndex].name,
      amount: fixAmount,
    );
  }
  return null;
}
