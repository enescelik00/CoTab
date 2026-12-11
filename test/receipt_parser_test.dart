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
