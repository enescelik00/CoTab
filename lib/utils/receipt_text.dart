// Small text helpers for reading receipts: comparing words that OCR read
// with a few wrong letters, cleaning product names and finding store chains.
import 'receipt_words.dart';

// Matches the words of a label.
final _wordPattern = RegExp(r'[^\s:./\-*]+');
// Matches any letter, also Turkish and lower case.
final _anyLetterPattern = RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]');
// Matches one plain capital letter.
final _plainLetterPattern = RegExp(r'^[A-Z]$');
// Matches "%50" that OCR read as "650" or "9650" at the start of a name,
// but not a weight such as "650 GR".
final _percentAtStartPattern = RegExp(
  r'^9?6(10|15|20|25|30|40|50|60|70)\s+(?!(?:GR|G|KG|ML|LT|L|CL|ADET|AD)\b)(?=\S)',
  caseSensitive: false,
);
// Matches a ":" that OCR read instead of "ı" at the end of a word.
final _colonLetterPattern = RegExp(r'([A-Za-zÇĞİÖŞÜçğıöşü]):(?=\s)');
// Splits a word into what is before, the word itself and what is after,
// e.g. "(Buyük)" into "(", "Buyük" and ")".
final _wordPartsPattern = RegExp(
  r'^([^A-Za-zÇĞİÖŞÜçğıöşü0-9]*)(.*?)([^A-Za-zÇĞİÖŞÜçğıöşü0-9]*)$',
);

// Turkish letters as plain letters, and digits and signs that OCR reads
// instead of letters (0 for O, 1 for I, 5 for S, 8 for B).
const _plainLetters = {
  'ç': 'C', 'Ç': 'C', 'ğ': 'G', 'Ğ': 'G', 'ı': 'I', 'İ': 'I', 'i': 'I',
  'ö': 'O', 'Ö': 'O', 'ş': 'S', 'Ş': 'S', 'ü': 'U', 'Ü': 'U',
  '0': 'O', '1': 'I', '5': 'S', '8': 'B', r'$': 'S',
  // Accents that OCR adds to plain letters.
  'Í': 'I', 'í': 'I', 'Ì': 'I', 'ì': 'I', 'É': 'E', 'é': 'E', 'È': 'E',
  'è': 'E', 'Á': 'A', 'á': 'A', 'À': 'A', 'à': 'A', 'Ó': 'O', 'ó': 'O',
  'Ú': 'U', 'ú': 'U', 'Ù': 'U', 'ù': 'U', 'ủ': 'U',
};

// The letters of a label without spaces, Turkish letters and digits that
// OCR reads instead of letters: "T0PL AM" and "TOPLAM" both become "TOPLAM",
// "F15 NO" becomes "FISNO". Words that are only digits are dropped.
String receiptLabelKey(String text) {
  final key = StringBuffer();
  for (final match in _wordPattern.allMatches(text)) {
    final word = match.group(0)!;
    if (!_anyLetterPattern.hasMatch(word) && !word.contains(r'$')) continue;
    for (final char in word.split('')) {
      final letter = _plainLetters[char] ?? char.toUpperCase();
      if (_plainLetterPattern.hasMatch(letter)) key.write(letter);
    }
  }
  return key.toString();
}

// How many letters must be added, removed or changed to turn [a] into [b].
int editDistance(String a, String b) {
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

// True when [key] is [label] read with at most [mistakes] wrong letters.
// Short labels must keep their length: "TOFLAM" is TOPLAM, but "TOPLA"
// (a product name) is not.
bool isCloseLabel(String key, String label, int mistakes) {
  if (key.isEmpty) return false;
  if (label.length > 6) return editDistance(key, label) <= mistakes;
  if (key.length != label.length) return false;
  var changes = 0;
  for (var i = 0; i < key.length; i++) {
    if (key[i] != label[i]) changes++;
  }
  return changes <= mistakes;
}

// Turkish capital and small letters ("i" is "İ", "ı" is "I").
String _upper(String text) =>
    text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
String _lower(String text) =>
    text.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

// [known] written like [read]: all capitals, first capital or all small.
String _sameCase(String read, String known) {
  var capitals = 0;
  var small = 0;
  for (final char in read.split('')) {
    if (char != _lower(char)) {
      capitals++;
    } else if (char != _upper(char)) {
      small++;
    }
  }
  if (capitals >= small) return known;
  if (read[0] != _lower(read[0])) {
    return known[0] + _lower(known.substring(1));
  }
  return _lower(known);
}

// The known word closest to [word], or null when none is close enough.
// Short words must match exactly (only Turkish letters may differ). Words
// of 4 letters may miss one letter ("LKER" is ÜLKER), but a changed letter
// is not fixed, because "KOVA" is a real word and not KOLA. Words of 5-6
// letters may have one wrong letter, and words of 7+ letters two.
String? _knownWord(String word) {
  final key = receiptLabelKey(word);
  if (key.length < 2) return null;
  final mistakes = key.length < 4 ? 0 : (key.length < 7 ? 1 : 2);
  String? best;
  var bestDistance = mistakes + 1;
  var tie = false;
  for (final known in receiptCommonWords) {
    final knownKey = receiptLabelKey(known);
    if (key.length == 4 && key.length == knownKey.length && key != knownKey) {
      continue;
    }
    final distance = editDistance(key, knownKey);
    if (distance < bestDistance) {
      best = known;
      bestDistance = distance;
      tie = false;
    } else if (distance == bestDistance) {
      tie = true;
    }
  }
  if (best == null || tie) return null;
  // A known word with a Turkish ending ("PAKETİ") is already right.
  if (bestDistance > 0) {
    for (final known in receiptCommonWords) {
      if (key.startsWith(receiptLabelKey(known))) return null;
    }
  }
  return best;
}

// A 0 or 1 inside a word of letters is an O or I: "0ŞET", "PROFiTER0L".
// "1KG" and "A101" are not changed.
String _lettersForDigits(String word) {
  final letters = _anyLetterPattern.allMatches(word).length;
  final digits = RegExp(r'\d').allMatches(word).length;
  if (letters < 3 || digits != 1) return word;
  return word.replaceAll('0', 'O').replaceAll('1', 'I');
}

// One word of a product name: a 0 or 1 inside a word is an O or I
// ("0ŞET", "1ZGARA"), and a word close to a known word gets its spelling.
String _cleanWord(String word) {
  final parts = _wordPartsPattern.firstMatch(word)!;
  var core = parts.group(2)!;
  if (core.isEmpty) return word;
  core = _lettersForDigits(core);
  if (!RegExp(r'\d').hasMatch(core)) {
    final known = _knownWord(core);
    if (known != null) core = _sameCase(core, known);
  }
  return '${parts.group(1)}$core${parts.group(3)}';
}

// Fixes common OCR mistakes in a product name: "650 Kampanyal: Cig Kofte"
// becomes "%50 Kampanyalı Çiğ Köfte", "HAVLC pAKET" becomes "HAVLU PAKET".
String cleanReceiptItemName(String name) {
  var text = name.replaceFirstMapped(
    _percentAtStartPattern,
    (match) => '%${match.group(1)} ',
  );
  text = text.replaceAllMapped(_colonLetterPattern, (match) {
    final letter = match.group(1)!;
    return letter + (letter == _lower(letter) ? 'ı' : 'I');
  });
  return text.split(' ').map(_cleanWord).join(' ');
}

// The store chain written in [lines] (the top rows of the receipt or a web
// address), even when OCR read it with a wrong letter: "ni01 YENI" is A101.
// Every word of the chain must be found, one after the other.
String? findStoreChain(List<String> lines) {
  for (final line in lines) {
    final words = [
      for (final word in line.split(RegExp(r'[\s.]+')))
        if (receiptLabelKey(word).isNotEmpty) receiptLabelKey(word),
    ];
    for (final chain in receiptStoreChains) {
      final chainWords = [
        for (final word in chain.split(' ')) receiptLabelKey(word),
      ];
      for (var start = 0; start + chainWords.length <= words.length; start++) {
        var found = true;
        for (var i = 0; i < chainWords.length; i++) {
          final chainWord = chainWords[i];
          final mistakes = chainWord.length < 4
              ? 0
              : (chainWord.length < 7 ? 1 : 2);
          if (editDistance(words[start + i], chainWord) > mistakes) {
            found = false;
            break;
          }
        }
        if (found) return chain;
      }
    }
  }
  return null;
}

// Letters whose small form OCR often gives inside a word of capitals
// ("KöŞEM", "PROFiTEROL"); they do not count as small letters.
const _neutralLetters = 'iıöüçşğ';
// Matches marks that are not in store names but are in misread text.
final _oddMarksPattern = RegExp(r'[()\[\]{}<>|/\\!?]');

// True when [word] is written in capitals ("PİLAV") or with only its first
// letter as a capital ("Pilav"). "BEYoGt", "kEREM" and "iteas" are OCR noise.
bool _isWellWritten(String word) {
  var capitals = 0;
  var small = 0;
  var firstIsCapital = false;
  for (final char in word.split('')) {
    if (_neutralLetters.contains(char)) continue;
    if (char != _lower(char)) {
      if (capitals == 0 && small == 0) firstIsCapital = true;
      capitals++;
    } else if (char != _upper(char)) {
      small++;
    }
  }
  if (small == 0) return true;
  return firstIsCapital && capitals == 1;
}

// True when a store line looks like a name and not like OCR noise such as
// "Ngz Rd Hal iteas" or "Ad Ha)itret E/ Mo Kocu B28" (a crumpled receipt).
bool isReadableStoreName(String line) {
  if (_oddMarksPattern.hasMatch(line)) return false;
  // A name printed all in small letters, such as "ikea", is fine.
  final allSmall = line == _lower(line);
  for (final part in line.split(' ')) {
    final word = _lettersForDigits(
      _wordPartsPattern.firstMatch(part)!.group(2)!,
    );
    if (word.isEmpty) continue;
    final hasLetter = _anyLetterPattern.hasMatch(word);
    // "A101" is a name, "BEY0Gt" and "Kocu8" are noise.
    if (_anyLetterPattern.allMatches(word).length >= 2 &&
        RegExp(r'\d').hasMatch(word)) {
      return false;
    }
    if (hasLetter && !allSmall && !_isWellWritten(word)) return false;
  }
  return true;
}

// Matches a "|" that OCR read instead of "I" inside a word ("P|LAL").
final _barLetterPattern = RegExp(
  r'(?<=[A-Za-zÇĞİÖŞÜçğıöşü])\|(?=[A-Za-zÇĞİÖŞÜçğıöşü])',
);
// Matches a word that is a single letter, such as the "U" in "BEYOGL U".
final _singleLetterPattern = RegExp(r'^[A-Za-zÇĞİÖŞÜçğıöşü]$');

// The known word that [word] is, apart from Turkish letters and accents
// ("TESISLERI" is TESİSLERİ), or null.
String? _sameKnownWord(String word) {
  final key = receiptLabelKey(word);
  for (final known in receiptCommonWords) {
    if (receiptLabelKey(known) == key) return known;
  }
  return null;
}

bool _isKnownWord(String word) => _sameKnownWord(word) != null;

// Matches letters with accents that are not in Turkish; OCR adds them.
final _foreignAccentPattern = RegExp(r'[ÉÍÌÓÚÙÈÁÀéíìóúùèáà]');

// Matches a word of capitals without any Turkish letter.
final _asciiCapitalsPattern = RegExp(r'^[A-Z]+$');

// The store name as it is shown. OCR mistakes are fixed:
// "KöŞEM P|LAL" becomes "KÖŞEM PİLAV", "BEYOGL U PROFiTER0L" becomes
// "BEYOĞLU PROFİTEROL" and "MI VSIM BALIK SOF RAST" becomes
// "MEVSİM BALIK SOFRASI". Words that are not known stay as they were read.
String cleanStoreName(String line) {
  final words = <String>[];
  // Words with signs of an OCR mistake ("P|LAL", "BEY0Gt", "ÉTEROL", or
  // two pieces put together) may be changed to a close known word. Other
  // words are real names ("GÜVEN MARKET") and only get Turkish letters.
  final misread = <bool>[];
  for (final original in line.split(' ')) {
    if (original.isEmpty) continue;
    final part = original.replaceAll(_barLetterPattern, 'I');
    final word = _lettersForDigits(part);
    final hasMistake =
        part != original ||
        word != part ||
        _foreignAccentPattern.hasMatch(part) ||
        // OCR often loses the Turkish letters: "PILAL" for PİLAV.
        _asciiCapitalsPattern.hasMatch(part) ||
        !_isWellWritten(part);
    final capitals = word.split('').where((c) => c != _lower(c)).length;
    final small = word
        .split('')
        .where((c) => c != _upper(c) && !_neutralLetters.contains(c))
        .length;
    // A word of capitals with a small Turkish letter in it.
    final fixed = capitals >= 2 && small == 0 ? _upper(word) : word;
    // A single letter is the end of the word before it: "BEYOGL U".
    if (words.isNotEmpty &&
        _singleLetterPattern.hasMatch(fixed) &&
        receiptLabelKey(words.last).length >= 2) {
      words.last = words.last + fixed;
      misread.last = true;
    } else {
      words.add(fixed);
      misread.add(hasMistake);
    }
  }

  // Two pieces that are one known word together: "CANKUR TARAN".
  for (var i = 0; i + 1 < words.length; i++) {
    if (_isKnownWord(words[i]) || _isKnownWord(words[i + 1])) continue;
    final joined = words[i] + words[i + 1];
    if (_knownWord(joined) != null) {
      words[i] = joined;
      misread[i] = true;
      words.removeAt(i + 1);
      misread.removeAt(i + 1);
    }
  }
  for (var i = 0; i < words.length; i++) {
    if (misread[i]) {
      words[i] = _cleanWord(words[i]);
    } else {
      final known = _sameKnownWord(words[i]);
      if (known != null) words[i] = _sameCase(words[i], known);
    }
  }
  return words.join(' ');
}

// True when [line] has a word that says what kind of place it is.
bool hasBusinessWord(String line) {
  for (final word in line.split(' ')) {
    final key = receiptLabelKey(word);
    for (final business in receiptBusinessWords) {
      if (receiptLabelKey(business) == key) return true;
    }
  }
  return false;
}

// True when [line] looks like the owner's name printed under the store
// name: two or three words in capitals, starting with a first name
// ("ASLI KURTULUŞ", "ŞERİF MEHMET KARADENİZ"). "EROL USTA" is a store.
bool isOwnerName(String line) {
  final words = [
    for (final word in line.split(' '))
      if (word.isNotEmpty) word,
  ];
  if (words.length < 2 || words.length > 3) return false;
  if (line != _upper(line) || hasBusinessWord(line)) return false;
  final first = receiptLabelKey(words.first);
  for (final name in receiptFirstNames) {
    if (receiptLabelKey(name) == first) return true;
  }
  return false;
}

// How well a product name was read.
enum ItemNameRead { good, check, unreadable }

// Matches a word that is an amount with its unit ("1500G", "1,5LT", "4X10")
// or a code ("A101", "CR2032", "R61"). Other mixes of letters and digits,
// such as "3OF" or "503s", are OCR noise.
final _amountWordPattern = RegExp(
  r'^(?:\d+(?:[.,]\d+)?(?:GR|G|KG|MG|ML|LT|L|CL|AD|ADET|LI|LU|Lİ|LÜ|X\d+)?|[A-ZÇĞİÖŞÜ]{1,3}\d+)$',
  caseSensitive: false,
);

// True when [word] is as close to a known word as a fixed word would be,
// but was not fixed because two known words are equally close ("HAVLC" is
// one letter from HAVLU and from HAVUÇ). A known word with a Turkish
// ending ("PAKETİ") is right.
bool _isUnfixedKnownWord(String word) {
  final key = receiptLabelKey(word);
  if (key.length < 5) return false;
  final mistakes = key.length < 7 ? 1 : 2;
  for (final known in receiptCommonWords) {
    final knownKey = receiptLabelKey(known);
    if (key.startsWith(knownKey)) return false;
  }
  for (final known in receiptCommonWords) {
    if (editDistance(key, receiptLabelKey(known)) <= mistakes) return true;
  }
  return false;
}

// True when a word of a product name is written like a word: capitals
// ("PAKET"), small letters ("gr") or a first capital ("Köfte"). "CtK" and
// "pAKET" are OCR noise.
bool _isItemWordWritten(String word) {
  var capitals = 0;
  var small = 0;
  var lateCapital = false;
  for (final char in word.split('')) {
    if (char != _lower(char)) {
      if (capitals + small > 0) lateCapital = true;
      capitals++;
    } else if (char != _upper(char)) {
      small++;
    }
  }
  if (small == 0 || capitals == 0) return true;
  return !lateCapital;
}

// Says how well the product [name] was read (after cleanReceiptItemName):
// - unreadable: every word is OCR noise ("CtK 3OF", "HCI"); the name is
//   left empty so the user types it.
// - check: some words are noise or a known word that was not fixed
//   ("ÜLKER CtK 3OF 36", "HAVLC PAKET"); the name is kept with a note.
// - good: the name looks right.
// A short name that is not known ("TUZ" if it is not in the word list) is
// only "check", so a right name is never removed.
ItemNameRead itemNameRead(String name) {
  var words = 0;
  var noise = 0;
  var unsure = 0;
  String? onlyWord;
  for (final part in name.split(' ')) {
    if (part.isEmpty) continue;
    final word = _wordPartsPattern.firstMatch(part)!.group(2)!;
    final letters = _anyLetterPattern.allMatches(word).length;
    if (letters == 0) continue;
    words++;
    onlyWord = word;
    final hasDigit = RegExp(r'\d').hasMatch(word);
    if (!_isItemWordWritten(word) ||
        (hasDigit && !_amountWordPattern.hasMatch(word))) {
      noise++;
    } else if (!hasDigit && !_isKnownWord(word) && _isUnfixedKnownWord(word)) {
      unsure++;
    }
  }
  if (words == 0) return ItemNameRead.good;
  if (noise == words) return ItemNameRead.unreadable;
  // A name of one short word that is not known: "HCI".
  if (words == 1 &&
      receiptLabelKey(onlyWord!).length <= 3 &&
      !_isKnownWord(onlyWord) &&
      !RegExp(r'\d').hasMatch(onlyWord)) {
    return ItemNameRead.check;
  }
  if (noise > 0 || unsure > 0) return ItemNameRead.check;
  return ItemNameRead.good;
}
