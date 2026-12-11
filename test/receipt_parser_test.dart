import 'package:flutter_test/flutter_test.dart';
import 'package:cotab/utils/receipt_parser.dart';

void main() {
  group('parseReceiptAmount', () {
    final cases = <String, int?>{
      '*12,50': 1250,
      '12.50': 1250,
      '1.234,56': 123456,
      '1 234,56': 123456,
      '12,5': 1250,
      'TL 12,50': 1250,
      '12,50 TL': 1250,
      '%18': null,
      '': null,
      'abc': null,
      '0,99': 99,
      '*1.000,00': 100000,
    };
    for (final entry in cases.entries) {
      test(entry.key, () => expect(parseReceiptAmount(entry.key), entry.value));
    }
  });

  group('parseReceiptText', () {
    final receipts =
        <
          ({
            String text,
            String? store,
            DateTime? date,
            int? total,
            int? vat,
            List<String> names,
            List<int> amounts,
            bool balanced,
          })
        >[
          (
            text: r'''MİGROS TİCARET A.Ş.
TARİH : 05.12.2026  SAAT 14:35
EKMEK  *7,50
SÜT 1L  %1  *24,95
TOPKDV  *2,95
TOPLAM  *32,45''',
            store: 'MİGROS TİCARET A.Ş.',
            date: DateTime(2026, 12, 5, 14, 35),
            total: 3245,
            vat: 295,
            names: ['EKMEK', 'SÜT 1L'],
            amounts: [750, 2495],
            balanced: true,
          ),
          (
            text: r'''BİM
05.12.26
2 X 12,50
YUMURTA  *12,50
PEYNİR  *25,00
T0PLAM
*37,50''',
            store: 'BİM',
            date: DateTime(2026, 12, 5),
            total: 3750,
            vat: null,
            names: ['YUMURTA', 'PEYNİR'],
            amounts: [1250, 2500],
            balanced: true,
          ),
          (
            text: r'''A101 YENİ MAĞAZACILIK
TARİH: 28/11/2026
MAKARNA %01 *29,90
KAHVE *36,00
ARA TOPLAM *70,00
İNDİRİM *4,10
KDV TOPLAM *5,99
GENEL TOPLAM *65,90''',
            store: 'A101 YENİ MAĞAZACILIK',
            date: DateTime(2026, 11, 28),
            total: 6590,
            vat: 599,
            names: ['MAKARNA', 'KAHVE'],
            amounts: [2990, 3600],
            balanced: true,
          ),
          (
            text: r'''ŞOK MARKETLER
FİŞ NO 12345
DOMATES  *49,99
PİRİNÇ  *60,00
TOPLAN  *109,99
NAKİT  *120,00
PARA ÜSTÜ  *10,01
TOP KDV  *9,99''',
            store: 'ŞOK MARKETLER',
            date: null,
            total: 10999,
            vat: 999,
            names: ['DOMATES', 'PİRİNÇ'],
            amounts: [4999, 6000],
            balanced: true,
          ),
          (
            text: r'''CARREFOURSA
NO: 15 CAD
01-12-2026 14:05
ALIŞVERİŞ PAKETİ  *1.234,56
TOPLAM KDV *112,23
TOPLAM *1.234,56''',
            store: 'CARREFOURSA',
            date: DateTime(2026, 12, 1, 14, 5),
            total: 123456,
            vat: 11223,
            names: ['ALIŞVERİŞ PAKETİ'],
            amounts: [123456],
            balanced: true,
          ),
          (
            text: r'''FİLE MARKET
TARİH 17.10.2026
2 AD X 37,50
YOĞURT 2KG  *75,00
ÇAY 1KG  *75,00
TOPLAM  *150,00''',
            store: 'FİLE MARKET',
            date: DateTime(2026, 10, 17),
            total: 15000,
            vat: null,
            names: ['YOĞURT 2KG', 'ÇAY 1KG'],
            amounts: [7500, 7500],
            balanced: true,
          ),
          (
            text: r'''GÜNEŞ ECZANESİ
VKN 1234567890
03.09.2026
VİTAMİN C %10 *87,50
TOPKDV *7,95
TOPLAM *87,50''',
            store: 'GÜNEŞ ECZANESİ',
            date: DateTime(2026, 9, 3),
            total: 8750,
            vat: 795,
            names: ['VİTAMİN C'],
            amounts: [8750],
            balanced: true,
          ),
          (
            text: r'''KÖŞE RESTORAN
TARİH 15/08/2026
ÇORBA *120,00
PİLAV *120,00
K.KARTI *240,00''',
            store: 'KÖŞE RESTORAN',
            date: DateTime(2026, 8, 15),
            total: 24000,
            vat: null,
            names: ['ÇORBA', 'PİLAV'],
            amounts: [12000, 12000],
            balanced: true,
          ),
        ];

    for (var i = 0; i < receipts.length; i++) {
      test('receipt ${i + 1}', () {
        final expected = receipts[i];
        final parsed = parseReceiptText(expected.text);
        expect(parsed.storeName, expected.store);
        expect(parsed.date, expected.date);
        expect(parsed.total, expected.total);
        expect(parsed.vat, expected.vat);
        expect(parsed.items.map((item) => item.name).toList(), expected.names);
        expect(
          parsed.items.map((item) => item.amount).toList(),
          expected.amounts,
        );
        if (expected.balanced) expect(parsed.itemsTotal, parsed.total);
      });
    }

    test('fuel receipt with the top cut off', () {
      // A real receipt photo: the store name is not in the picture, the
      // quantity row has a decimal amount and a unit, and VAT is a plain
      // KDV line without TOPKDV.
      final parsed = parseReceiptText(r'''
15-01-2024  13:20
Fiş No:0028
TANKERIÖZEL NAKLİYE ARAÇLARI
VASITASIYLA YAPILAN SATIŞ
10,000 LT x 41,00
MOTORİN  %20  *410,00
KDV  *68,34
TOPLAM  *410,00
NAKİT  *410,00
''');
      expect(parsed.storeName, null);
      expect(parsed.date, DateTime(2024, 1, 15, 13, 20));
      expect(parsed.total, 41000);
      expect(parsed.vat, 6834);
      expect(parsed.items.length, 1);
      expect(parsed.items.first.name, 'MOTORİN');
      expect(parsed.items.first.amount, 41000);
    });

    test('quantity rows with units are not items', () {
      final parsed = parseReceiptText(r'''
MARKET
1,250 KG X 80,00
DOMATES  %1  *100,00
3 ADET X 5,00
KALEM  %20  *15,00
TOPLAM  *115,00
''');
      expect(parsed.items.map((item) => item.name).toList(), [
        'DOMATES',
        'KALEM',
      ]);
      expect(parsed.itemsTotal, parsed.total);
    });

    test('plain KDV lines are added up when there is no TOPKDV', () {
      final parsed = parseReceiptText(r'''
MARKET
EKMEK  %1  *10,00
DETERJAN  %20  *120,00
KDV %1  *0,10
KDV %20  *20,00
TOPLAM  *130,00
''');
      expect(parsed.vat, 2010);
    });

    test('TOPKDV wins over plain KDV lines', () {
      final parsed = parseReceiptText(r'''
MARKET
EKMEK  %1  *10,00
KDV %1  *0,10
TOPKDV  *0,10
TOPLAM  *10,00
''');
      expect(parsed.vat, 10);
    });

    test('labels misread by OCR are still found', () {
      final parsed = parseReceiptText(r'''
MARKET
FİŞ NO 0011
EKMEK  *10,00
TOPKDU  *0,10
TOFLAM  *10,00
KREDT  *10,00
''');
      expect(parsed.total, 1000);
      expect(parsed.vat, 10);
      expect(parsed.items.map((item) => item.name).toList(), ['EKMEK']);
    });

    test('a name and its price on two rows are put together', () {
      final parsed = parseReceiptText(r'''
MARKET
FİŞ NO 0011
YEMEK Z10
*900, 00
*29,50
HAVLU PAKET
TOPKDV  *84,50
TOPLAM  *929,50
''');
      expect(parsed.items.map((item) => item.name).toList(), [
        'YEMEK',
        'HAVLU PAKET',
      ]);
      expect(parsed.items.map((item) => item.amount).toList(), [90000, 2950]);
    });

    test('a price without a readable name keeps an empty name', () {
      final parsed = parseReceiptText(r'''
MARKET
FİŞ NO 0011
*119,50
*1,00
POŞET
TOPLAM  *120,50
''');
      expect(parsed.items.map((item) => item.name).toList(), ['', 'POŞET']);
      expect(parsed.itemsTotal, parsed.total);
    });

    test('a star read as a digit is fixed with the total', () {
      final parsed = parseReceiptText(r'''
MARKET
FİŞ NO 0011
ÜLKER ÇİKOLATA  458,00
HAVLU  *29,50
TOPLAM  *87,50
''');
      expect(parsed.items.map((item) => item.amount).toList(), [5800, 2950]);
    });

    test('a quantity row gives its amount to the name below it', () {
      final parsed = parseReceiptText(r'''
MARKET
FİŞ NO 0011
4X 14, 50
ÜLKER ÇİKOLATA
TOPLAM  *58,00
''');
      expect(parsed.items.single.name, 'ÜLKER ÇİKOLATA');
      expect(parsed.items.single.amount, 5800);
    });

    test('misread VAT rates are removed from names', () {
      final parsed = parseReceiptText(r'''
RESTORAN
FİŞ NO 0011
CAY  K10  225,00
PATATES TAVA  10  *290,00
YİYECEK  %10 455,00
9Adt X *25,00
TOPLAM  *970,00
''');
      expect(parsed.items.map((item) => item.name).toList(), [
        'CAY',
        'PATATES TAVA',
        'YİYECEK',
      ]);
      expect(parsed.items.map((item) => item.amount).toList(), [
        22500,
        29000,
        45500,
      ]);
    });

    test('a single item with a misread kuruş part gets the total', () {
      final parsed = parseReceiptText(r'''
RESTORAN
FİŞ NO 0011
Yiyecek  *10  *730,8
TOPLAM  *730,00
''');
      expect(parsed.items.single.name, 'Yiyecek');
      expect(parsed.items.single.amount, 73000);
    });

    test('a discount is shared out over the items', () {
      final parsed = parseReceiptText(r'''
ÇİĞ KÖFTE
Tarih/Saat  15.11.2026 16:50
Kofte  %10  614,00
Yeşillik  %10  60,00
ARA TOPLAM  674,00 TL
Satış İndirimi  174,99
TOPLAM İNDİRİM  174,99
TOPLAM KDV  45,37 TL
TOPLAM  499,01 TL 1
''');
      expect(parsed.total, 49901);
      expect(parsed.vat, 4537);
      expect(parsed.items.map((item) => item.amount).toList(), [45459, 4442]);
    });

    test('dates with OCR mistakes and the time on the next row', () {
      final cases = {
        'TARIH :30/11/20 26\nSAAT : 13:46:00': DateTime(2026, 11, 30, 13, 46),
        'Tarih/Saat 15.112026 16:50': DateTime(2026, 11, 15, 16, 50),
        '10.12.2)25 17:32': DateTime(2025, 12, 10, 17, 32),
      };
      for (final entry in cases.entries) {
        expect(parseReceiptText(entry.key).date, entry.value);
      }
    });

    test('the tax office, label rows and bank names are not the store', () {
      expect(
        parseReceiptText('VLNIB0 5NA V D.\nTARIH 13/11/2026').storeName,
        null,
      );
      expect(parseReceiptText('S422\nGaranti BBVA').storeName, null);
      expect(
        parseReceiptText('Mğz Adı: Halitpaşa\nA101 YENİ MAĞAZACILIK').storeName,
        'A101 YENİ MAĞAZACILIK',
      );
    });

    test('empty and garbage text', () {
      for (final input in ['', '  \n ', '###\n12345']) {
        final parsed = parseReceiptText(input);
        expect(parsed.storeName, null);
        expect(parsed.date, null);
        expect(parsed.total, null);
        expect(parsed.vat, null);
        expect(parsed.items.length, 0);
      }
    });
  });
}
