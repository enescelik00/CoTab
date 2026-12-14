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
        'ÇAY',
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

    test('a discount is kept apart from the printed item prices', () {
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
      // The items keep the prices printed on the receipt.
      expect(parsed.items.map((item) => item.amount).toList(), [61400, 6000]);
      expect(parsed.discount, 17499);
      // For the item split the discount is shared out by the item prices.
      expect(shareReceiptDiscount([61400, 6000], 17499), [45459, 4442]);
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

    test('a store name read as noise is left empty', () {
      // From a crumpled A101 receipt photographed with a phone.
      for (final input in [
        'Ngz Rd Hal iteas\nTARIH 10/12/2025',
        'pd Halitee\nTARIH 10/12/2025',
        'Ad Ha)itrenE/ Me Kotu H828\nTARIH 10/12/2025',
        'ALIIE T kEREM DUFUK AN\nSEHI SILIM CO.',
      ]) {
        expect(parseReceiptText(input).storeName, null, reason: input);
      }
      // Pieces of known words are put together and spelled right.
      expect(
        parseReceiptText('BEYOGL U PROFiTER0L\nTARIH 13/11/2026').storeName,
        'BEYOĞLU PROFİTEROL',
      );
      expect(
        parseReceiptText('BEY0Gt U PROE ÉTEROL\nTARIH 13/11/2026').storeName,
        'BEYOĞLU PROFİTEROL',
      );
      expect(parseReceiptText('KöŞEM PİLAV').storeName, 'KÖŞEM PİLAV');
      expect(parseReceiptText('Kahve Durağı').storeName, 'Kahve Durağı');
    });

    test('a known chain is found when its name was misread', () {
      expect(
        parseReceiptText(
          'Ngz Rd Hal iteas\nni01 YENI\nTARIH 10/12/2025',
        ).storeName,
        'A101',
      );
      expect(
        parseReceiptText(
          'Ad Ha)itret E/\nTARIH 10/12/2025\nTOPLAM 208,00\n'
          'Tescilli Interne wW, al01. Ccn tr',
        ).storeName,
        'A101',
      );
      expect(parseReceiptText('MlGROS\nTARIH 10/12/2025').storeName, 'MİGROS');
    });

    test('misread letters in item names are fixed', () {
      final parsed = parseReceiptText(r'''
MARKET
FİŞ NO 0011
650 Kampanyal: Cig Kofte  454,59
Yeşillik (Biuyük) Yo10  44,42
HAVLC pAKET  29,50
S 503s YOGUT  119,50
FLISVERts 0SET  1,00
1ZGARA KOFTE  %10  380,00
650 GR PEYNİR  10,00
ÇAY 1KG  20,00
TOPLAM  1.059,01
''');
      expect(parsed.items.map((item) => item.name).toList(), [
        '%50 Kampanyalı Çiğ Köfte',
        'Yeşillik (Büyük)',
        // One letter from HAVLU and from HAVUÇ: not changed, but checked.
        'HAVLC PAKET',
        'S 503s YOĞURT',
        'ALIŞVERİŞ POŞET',
        'IZGARA KÖFTE',
        '650 GR PEYNİR',
        'ÇAY 1KG',
      ]);
      expect(parsed.items.map((item) => item.checkName).toList(), [
        false,
        false,
        true,
        true,
        false,
        false,
        false,
        false,
      ]);
    });

    test('item names that are only OCR noise are left empty', () {
      final parsed = parseReceiptText(r'''
MARKET
FİŞ NO 0011
ÜLKER CtK 3OF 36  58,00
CtK 3OF  29,50
HCI  119,50
TUZ  10,00
PIL AA 4X10  45,00
SAAT PİLİ CR2032  35,00
Su 0,5 lt  5,00
TOPLAM  302,00
''');
      expect(parsed.items.map((item) => item.name).toList(), [
        'ÜLKER CtK 3OF 36',
        '',
        'HCI',
        'TUZ',
        'PIL AA 4X10',
        'SAAT PİLİ CR2032',
        'Su 0,5 lt',
      ]);
      // Names that are kept but may be misread get a note; right names
      // and short names that are not in the word list are kept as read.
      expect(parsed.items.map((item) => item.checkName).toList(), [
        true,
        false,
        true,
        true,
        false,
        false,
        false,
      ]);
    });

    test('the number of pieces is kept with the item', () {
      final parsed = parseReceiptText(r'''
CANKURTARAN SOSYAL TESİSLERİ
FİŞ NO 0029
9Adt X *25,00
ÇAY  *225,00
2 AD X 145,00
PATATES TAVA  290,00
0,750 KG X 100,00
PEYNİR  75,00
MENEMEN  150,00
TOPLAM  *740,00
''');
      expect(parsed.items.map((item) => item.quantity).toList(), [
        9,
        2,
        null,
        null,
      ]);
    });

    test('product names with label words stay items', () {
      final parsed = parseReceiptText(r'''
MARKET
TARİH 10/12/2025
NUTELLA  95,00
PASTEL BOYA  40,00
KARTON BARDAK  25,00
TOPKEK  15,00
KEDİ MAMASI  60,00
SAAT PİLİ  30,00
TOPLAM  265,00
''');
      expect(parsed.items.length, 6);
      expect(parsed.total, 26500);
    });

    test('totals and VAT with the wording of other receipts', () {
      expect(
        parseReceiptText(
          'SÜT  50,00\nTOPLAM  50,00\nTOPLAM KDV DAHİL  50,00',
        ).vat,
        null,
      );
      expect(
        parseReceiptText(
          'SÜT  120,00\nTOPLAM  120,00\nİNDİRİM  20,00\nGENEL TOPLAM  100,00',
        ).total,
        10000,
      );
      final discount = parseReceiptText(
        'ELMA  60,00\nARMUT  40,00\nİSKONTO  10,00\nTOPLAM  90,00',
      );
      expect(discount.itemsTotal, 10000);
      expect(discount.discount, 1000);
      expect(
        parseReceiptText(
          'SÜT  100,00\nKDV MATRAHI  83,33\nKDV  16,67\n'
          'TOPLAM  100,00',
        ).vat,
        1667,
      );
    });

    test('a star read as a digit in the total and the VAT', () {
      final parsed = parseReceiptText(r'''
MARKET
TARİH 10/12/2025
SÜT  *87,50
TOPKDV  17,95
TOPLAM  187,50
KREDİ  *87,50
''');
      expect(parsed.total, 8750);
      expect(parsed.vat, 795);
    });

    test('a partial card payment does not change the total', () {
      final parsed = parseReceiptText(
        'SÜT  120,00\nTOPLAM  120,00\nKREDİ  20,00',
      );
      expect(parsed.total, 12000);
      expect(
        parseReceiptText(
          'SÜT  120,00\nTOPLAM  100,00\nTOPLAM KDV DAHİL  120,00',
        ).total,
        12000,
      );
    });

    test('a price above the VAT label stays an item when it is needed', () {
      final parsed = parseReceiptText(
        'MARKET\nSÜT  90,00\n10,00\nTOPKDV  100,00\nTOPLAM  100,00',
      );
      expect(parsed.vat, null);
      expect(parsed.itemsTotal, 10000);
    });

    test('real words close to a known word are not changed', () {
      final parsed = parseReceiptText('MARKET\nKOVA  20,00\nTOPLAM  20,00');
      expect(parsed.items.single.name, 'KOVA');
      expect(parseReceiptText('ikea\nTARİH 10/12/2025').storeName, 'ikea');
    });

    test('the VAT amount read alone above its label', () {
      final parsed = parseReceiptText(r'''
MARKET
TARİH 10/12/2025
SÜT  *207,00
:1,00
ALIŞVERİŞ POŞET
2,22
TOPKDY  208,00
TOFLAM  208,00
''');
      expect(parsed.vat, 222);
      expect(parsed.items.map((item) => item.amount).toList(), [20700, 100]);
    });

    test('a last price without a name is kept when it matches the total', () {
      final parsed = parseReceiptText(
        '0013\n*600,00\nTOPKDV  *54,55\n'
        'TOPLAM  *600,00',
      );
      expect(parsed.items.single.name, '');
      expect(parsed.items.single.amount, 60000);
    });

    test('times and dates with more OCR mistakes', () {
      final cases = {
        '27-11-2026  FIŞ NO 7\nSAAT:  19: 25': DateTime(2026, 11, 27, 19, 25),
        '27-11-2026  FIŞ HO 7\nSAAT 19 25': DateTime(2026, 11, 27, 19, 25),
        'TARİH l5/08/2026': DateTime(2026, 8, 15),
        'TARİH 15/O8/2026': DateTime(2026, 8, 15),
        'TARİH 28/I1/2026': DateTime(2026, 11, 28),
      };
      for (final entry in cases.entries) {
        expect(
          parseReceiptText(entry.key).date,
          entry.value,
          reason: entry.key,
        );
      }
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

  // Texts read on a phone (2026-12-12 test), with card and approval numbers
  // replaced by zeros. Only the rows that matter are kept.
  group('phone test texts', () {
    test('the store is the row above the owner name', () {
      // Another receipt and a cheese label lie above this receipt (test6).
      final stacked = parseReceiptText(r'''
GIDALŞLaiMECISI:
ExcER Sat Guda Tarvm Hayvanalik Sanayi ve
Ticaret A.$.
www.ekddpeynitSOm Mense ike: TÜRKIvE
BYOGL U PROFITEROL
ACT FOH DiRIIK A i
TAVURNA
ASLI KURTUL UŞ
KARADOLAP MH 2.ÇİĞDEM SK N:6E
TARİH: 12-11-2026
Yiyecek  *10  *730,00
TOPLAM  *730,00
''');
      expect(stacked.storeName, 'TAVURNA');

      // "TARİHİ" is a word of the name, not the date label (test18).
      final historic = parseReceiptText(r'''
TARIHI EYUP GUVEÇCISI
SERİF MEHMET KARADENİZ
MERKEZ MAH. FAHRİ KORUTURK CD
TARİH  : 06/11/ 2026
SAAT  : 19:18
YIYECEK  %10  *640,00
TOPKDV  *58,18
TOPLAM  *640,00
''');
      expect(historic.storeName, 'TARİHİ EYÜP GÜVEÇÇİSİ');
      expect(historic.date, DateTime(2026, 11, 6, 19, 18));

      // A name that starts with a first name and is the first row stays.
      expect(
        parseReceiptText('AYSEL MİCAN\nİSLAMBEY MAH.\nTOPLAM 10,00').storeName,
        'AYSEL MİCAN',
      );
    });

    test('a second row with the kind of place is part of the name', () {
      final parsed = parseReceiptText(r'''
EROL USTA
PİDE VE GÜVEÇ SALONU
Mustafa Bayram Fahri Korutürk
Cad No:8 Eyüpsul tan/Ist
FİŞ NO : 0130  TARIH: 18/11/26
GVEÇ  X18  *648,08
TOPKDV  *58,18
TOPLAM  *640,00
BANKA/KREDİ KARTI  *649,00
''');
      expect(parsed.storeName, 'EROL USTA PİDE VE GÜVEÇ SALONU');
      // 648,08 is 640,00 with 0 read as 8; the VAT shows the total is right.
      expect(parsed.items.single.name, 'GÜVEÇ');
      expect(parsed.items.single.amount, 64000);
      // The owner's name is not added to the store name.
      expect(
        parseReceiptText('BEYOĞLU PROFİTEROL\nAHMET KEREM DURUKAN').storeName,
        'BEYOĞLU PROFİTEROL',
      );
    });

    test('look-alike digits are not fixed when the total is not sure', () {
      final parsed = parseReceiptText('GÜVEÇ  *648,08\nTOPLAM  *640,00');
      expect(parsed.items.single.amount, 64808);
    });

    test('store names with misread letters and split words', () {
      final cases = {
        'KOŞEM P|LAL\nNADİRE KURT': 'KOŞEM PİLAV',
        'MI VSIM BALIK SOF RAST\nNLVIH VILMA': 'MEVSİM BALIK SOFRASI',
        'CANKUR TARAN SOSYAL TESİSLERI': 'CANKURTARAN SOSYAL TESİSLERİ',
      };
      for (final entry in cases.entries) {
        expect(
          parseReceiptText(entry.key).storeName,
          entry.value,
          reason: entry.key,
        );
      }
    });

    test('misread VAT rates are not part of the item name', () {
      final cases = {
        'ViYECEK  710  *620, 00\nTOPLAM  *620,00': 'YİYECEK',
        'DUBAI ÇİKOLATALI PAS S10  *215,00\nTOPLAM  *215,00':
            'DUBAI ÇİKOLATALI PAS',
      };
      for (final entry in cases.entries) {
        expect(
          parseReceiptText(entry.key).items.single.name,
          entry.value,
          reason: entry.key,
        );
      }
    });

    test('a crumpled receipt with prices read badly (test1, test2)', () {
      // "58 00" has lost its comma and "K29,50" has a letter in front.
      final first = parseReceiptText(r'''
TARIH 10/12/2025
X 14, 50  CI  58 00
LKER CtK 3OF 36
K29,50
HAULC PAKET
SOTES 503s YOGUT  119,50
FLISVERts 0SET::  *1,00
TOPKDU  22
TOFLAM  208,00
''');
      expect(first.items.map((item) => item.amount).toList(), [
        5800,
        2950,
        11950,
        100,
      ]);
      expect(first.itemsTotal, first.total);

      // Every price is read a row above its name; "E1,00" is 1,00.
      final second = parseReceiptText(r'''
4X 14. 50  *58,00
ULKER CtK GOF 88
29,50
HAVLC pAKET
119,50
HCI
E1,00
H20
ALIŞVERIS 0ŞET::
2,22
TOFKDU  208,00
TOFLAM
208,00
''');
      expect(second.total, 20800);
      expect(second.vat, 222);
      expect(second.itemsTotal, 20800);
      expect(second.items.last.name, 'ALIŞVERİŞ POŞET');
    });

    test('a weight row under an item is part of its name', () {
      final parsed = parseReceiptText(r'''
I Adet 614,00 TL /Adet
650 Kampanyal: Cig Kofte  %10  614,00
(800 gr. t 400 gr.)
I Adet x 60,00 TI /Adel
Yeşillik (Buyük)  %10  60,00
ARA TOPLAM  674,00 TL
TOPLAM İNDİRİM  174,99
TOPLAM  499,01 TL
''');
      expect(parsed.items.map((item) => item.name).toList(), [
        '%50 Kampanyalı Çiğ Köfte (800 gr. + 400 gr.)',
        'Yeşillik (Büyük)',
      ]);
      expect(parsed.discount, 17499);

      // A name row followed by its price is not glued to the item above.
      final split = parseReceiptText(
        'SÜT 1 LT  30,00\nEKMEK\n10,00\nTOPLAM 40,00',
      );
      expect(split.items.map((item) => item.name).toList(), [
        'SÜT 1 LT',
        'EKMEK',
      ]);
    });

    test('cases found by the Codex review stay right', () {
      // A real name close to a known word is not changed.
      expect(
        parseReceiptText('GÜVEN MARKET\nTARİH 06/11/2026').storeName,
        'GÜVEN MARKET',
      );
      // A branch row above the owner is not the store name.
      expect(
        parseReceiptText(
          'MİGROS\nKADIKÖY ŞUBESİ\nMEHMET YILMAZ\nTARİH 06/11/2026',
        ).storeName,
        'MİGROS',
      );
      // A big difference is not taken for look-alike digits (a coupon row
      // that was not read).
      expect(
        parseReceiptText(
          'ÜRÜN  68,00\nTOPKDV  10,00\nTOPLAM  60,00\nKUPON  8,00',
        ).items.single.amount,
        6800,
      );
      // A row without a price that is not a weight is not glued on.
      expect(
        parseReceiptText(
          'ÇAY  20,00\nMODEL 500 GR\nTOPLAM  20,00',
        ).items.single.name,
        'ÇAY',
      );
    });

    test('a discount is shared out by the item prices', () {
      expect(shareReceiptDiscount([10000, 5000], 1500), [9000, 4500]);
      expect(shareReceiptDiscount([10000], 0), [10000]);
      final shared = shareReceiptDiscount([333, 333, 334], 100);
      expect(shared.fold(0, (sum, amount) => sum + amount), 900);
    });
  });
}
