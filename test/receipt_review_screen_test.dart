import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:cotab/main.dart';
import 'package:cotab/models/expense.dart';
import 'package:cotab/models/group.dart';
import 'package:cotab/screens/add_expense_screen.dart';
import 'package:cotab/screens/receipt_camera_screen.dart';
import 'package:cotab/screens/receipt_preview_screen.dart';
import 'package:cotab/screens/receipt_review_screen.dart';
import 'package:cotab/services/receipt_ocr_service.dart';
import 'package:cotab/services/theme_service.dart';
import 'package:cotab/utils/receipt_parser.dart';
import 'package:cotab/widgets/expense_tile.dart';
import 'package:cotab/widgets/item_split_card.dart';

// These tests never save an expense, so SQLite and Firebase are not needed.
final testGroup = Group(
  id: 'group1',
  name: 'Kadıköy Evi',
  type: 'home',
  inviteCode: 'K7M2QX',
  updatedAt: 1763200000000,
);

final testMembers = <Map<String, Object?>>[
  {'user_id': 'ali', 'name': 'Ali', 'role': 'admin'},
  {'user_id': 'ayse', 'name': 'Ayşe', 'role': 'member'},
];

// A receipt where everything was read and the items match the total.
final fullReceipt = ParsedReceipt(
  storeName: 'Migros',
  date: DateTime(2025, 3, 14),
  total: 12500,
  vat: 1000,
  items: const [
    ParsedReceiptItem(name: 'Süt 1L', amount: 4500),
    ParsedReceiptItem(name: 'Ekmek', amount: 8000),
  ],
);

// Opens the receipt check screen. withGroup: false opens it like a test
// of the receipt screens without a group (no "Continue to split").
Future<void> openReview(
  WidgetTester tester,
  ParsedReceipt receipt, {
  bool withGroup = true,
  List<OcrLine>? ocrLines,
  bool showTestReport = false,
}) async {
  // A tall screen, so the whole form fits and every button can be tapped.
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    CoTabApp(
      home: ReceiptReviewScreen(
        receipt: receipt,
        photoPath: 'missing-receipt.jpg',
        group: withGroup ? testGroup : null,
        members: withGroup ? testMembers : const [],
        currentUserId: withGroup ? 'ali' : null,
        ocrLines: ocrLines,
        showTestReport: showTestReport,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// The color of the "Items: ... · Receipt total: ..." line.
Color? checkLineColor(WidgetTester tester) {
  final text = tester.widget<Text>(find.textContaining('Receipt total:'));
  return text.style?.color;
}

ColorScheme colorsOf(WidgetTester tester) {
  return Theme.of(tester.element(find.byType(ReceiptReviewScreen))).colorScheme;
}

// A date as the date field shows it.
String shownDate(WidgetTester tester, DateTime date) {
  final element = tester.element(find.byType(Scaffold).last);
  return MaterialLocalizations.of(element).formatShortDate(date);
}

Future<void> tapContinue(WidgetTester tester) async {
  await tester.tap(find.text('Continue to split'));
  await tester.pumpAndSettle();
}

// A start screen like the group screen: its 'Start' button opens
// firstScreen and onResult gets what that screen returned.
Future<void> openFromStartScreen(
  WidgetTester tester,
  Widget firstScreen,
  void Function(bool?) onResult,
) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    CoTabApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (context) => firstScreen),
              );
              onResult(result);
            },
            child: const Text('Start'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Start'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Fields start with what was read from the receipt', (
    tester,
  ) async {
    await openReview(tester, fullReceipt);

    expect(find.text('Check receipt'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Migros'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '125,00'), findsOneWidget);
    expect(find.text(shownDate(tester, DateTime(2025, 3, 14))), findsOne);
    expect(find.text('VAT: 10,00 ₺'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Süt 1L'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '45,00'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Ekmek'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '80,00'), findsOneWidget);

    expect(find.text('Items: 125,00 ₺ · Receipt total: 125,00 ₺'), findsOne);
    expect(find.text('The items match the receipt total.'), findsOneWidget);
    expect(checkLineColor(tester), colorsOf(tester).primary);
    expect(find.textContaining('total could not be read'), findsNothing);
    expect(find.textContaining('store name could not be read'), findsNothing);
    // The date is more than 30 days ago, so its year should be checked.
    expect(
      find.text('This date is more than 30 days ago. Check the year.'),
      findsOne,
    );
  });

  testWidgets('A recent date and right names have no notes', (tester) async {
    final now = DateTime.now();
    await openReview(
      tester,
      ParsedReceipt(
        storeName: 'Migros',
        date: DateTime(now.year, now.month, now.day),
        total: 4500,
        items: const [ParsedReceiptItem(name: 'Süt 1L', amount: 4500)],
      ),
    );

    expect(find.textContaining('Check the'), findsNothing);
    expect(find.textContaining('check it'), findsNothing);
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
  });

  testWidgets('A name that may be misread has a note until it is changed', (
    tester,
  ) async {
    final now = DateTime.now();
    await openReview(
      tester,
      ParsedReceipt(
        storeName: 'A101',
        date: DateTime(now.year, now.month, now.day),
        total: 2950,
        items: const [
          ParsedReceiptItem(name: 'HAVLC PAKET', amount: 2950, checkName: true),
        ],
      ),
    );

    expect(find.text('May be misread, check it'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'HAVLC PAKET'),
      'HAVUÇ PAKET',
    );
    await tester.pumpAndSettle();
    expect(find.text('May be misread, check it'), findsNothing);
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
  });

  testWidgets('The number of pieces is shown and goes to the split', (
    tester,
  ) async {
    await openReview(
      tester,
      ParsedReceipt(
        storeName: 'Cankurtaran',
        date: DateTime(2025, 3, 14),
        total: 25000,
        items: const [
          ParsedReceiptItem(name: 'ÇAY', amount: 22500, quantity: 9),
          ParsedReceiptItem(name: 'SU', amount: 2500),
        ],
      ),
    );

    expect(find.text('9 × 25,00 ₺'), findsOneWidget);

    await tapContinue(tester);
    final form = tester.widget<AddExpenseScreen>(find.byType(AddExpenseScreen));
    expect(form.items.map((item) => item.name).toList(), ['ÇAY (9 pcs)', 'SU']);
  });

  testWidgets('Fields that were not read say why they are empty', (
    tester,
  ) async {
    await openReview(
      tester,
      const ParsedReceipt(
        total: 60000,
        items: [ParsedReceiptItem(name: '', amount: 60000)],
      ),
    );

    // A box at the top says what to do, and the notes are red.
    expect(find.textContaining('Check the fields with a red note'), findsOne);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.textContaining('store name could not be read'), findsOne);
    expect(find.textContaining('date could not be read'), findsOneWidget);
    expect(find.text('Name could not be read'), findsOneWidget);
    final note = tester.widget<Text>(find.text('Name could not be read'));
    expect(note.style?.color, colorsOf(tester).error);

    // Typing the name takes its note away.
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'Tatlı');
    await tester.pumpAndSettle();
    expect(find.text('Name could not be read'), findsNothing);

    // After choosing a date, the date hint goes away.
    await tester.tap(find.text(shownDate(tester, DateTime.now())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('date could not be read'), findsNothing);
  });

  testWidgets('A missing date starts as today', (tester) async {
    await openReview(tester, const ParsedReceipt(storeName: 'BİM'));

    expect(find.text(shownDate(tester, DateTime.now())), findsOneWidget);
  });

  testWidgets('Changing an item updates the check', (tester) async {
    await openReview(tester, fullReceipt);

    await tester.enterText(find.widgetWithText(TextFormField, '80,00'), '70');
    await tester.pumpAndSettle();

    expect(find.text('Items: 115,00 ₺ · Receipt total: 125,00 ₺'), findsOne);
    expect(find.textContaining('do not add up'), findsOneWidget);
    expect(checkLineColor(tester), colorsOf(tester).error);

    // Fixing the total makes it match again.
    await tester.enterText(find.widgetWithText(TextFormField, '125,00'), '115');
    await tester.pumpAndSettle();

    expect(find.text('Items: 115,00 ₺ · Receipt total: 115,00 ₺'), findsOne);
    expect(checkLineColor(tester), colorsOf(tester).primary);
  });

  testWidgets('Items can be removed and added', (tester) async {
    await openReview(tester, fullReceipt);

    await tester.tap(find.byTooltip('Remove item').first);
    await tester.pumpAndSettle();

    expect(find.text('Süt 1L'), findsNothing);
    expect(find.text('Ekmek'), findsOneWidget);
    expect(find.text('Items: 80,00 ₺ · Receipt total: 125,00 ₺'), findsOne);

    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove item'), findsNWidgets(2));

    // The new item is the last name and amount field.
    await tester.enterText(find.byType(TextFormField).at(4), 'Peynir');
    await tester.enterText(find.byType(TextFormField).at(5), '45');
    await tester.pumpAndSettle();

    expect(find.text('Items: 125,00 ₺ · Receipt total: 125,00 ₺'), findsOne);

    // Removing every item leaves the "no items" hint and hides the check.
    await tester.tap(find.byTooltip('Remove item').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove item').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('No items were found'), findsOneWidget);
    expect(find.textContaining('Receipt total:'), findsNothing);
  });

  testWidgets('Continue checks the total and the items', (tester) async {
    await openReview(tester, fullReceipt);

    await tester.enterText(find.widgetWithText(TextFormField, '125,00'), '');
    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();
    await tapContinue(tester);

    expect(
      find.text('Please enter a valid amount, e.g. 250,50.'),
      findsOneWidget,
    );
    expect(find.text('Enter a name.'), findsOneWidget);
    expect(find.text('Enter a valid amount.'), findsOneWidget);
    expect(find.byType(AddExpenseScreen), findsNothing);
  });

  testWidgets('An empty receipt asks to enter the details', (tester) async {
    await openReview(tester, const ParsedReceipt());

    expect(find.textContaining('total could not be read'), findsOneWidget);
    expect(find.textContaining('No items were found'), findsOneWidget);
    expect(find.textContaining('VAT'), findsNothing);
    expect(find.textContaining('Receipt total:'), findsNothing);
  });

  testWidgets('Continue opens the item split with the receipt items', (
    tester,
  ) async {
    await openReview(tester, fullReceipt);
    await tapContinue(tester);

    expect(find.byType(AddExpenseScreen), findsOneWidget);
    expect(find.byType(ItemSplitCard), findsNWidgets(2));

    final form = tester.widget<AddExpenseScreen>(find.byType(AddExpenseScreen));
    expect(form.initialTitle, 'Migros');
    expect(form.initialAmount, 12500);
    expect(form.initialDate, DateTime(2025, 3, 14));
    expect(form.receiptPath, 'missing-receipt.jpg');
    expect(form.items[0].name, 'Süt 1L');
    expect(form.items[0].amount, 4500);
    expect(form.items[1].name, 'Ekmek');
    expect(form.items[1].amount, 8000);

    // The expense form is filled in.
    expect(find.widgetWithText(TextFormField, 'Migros'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '125,00'), findsOneWidget);
    // The expense form shows the date without the year.
    final formElement = tester.element(find.byType(Scaffold).last);
    final formDate = MaterialLocalizations.of(
      formElement,
    ).formatMediumDate(DateTime(2025, 3, 14));
    expect(find.text(formDate), findsOne);
    expect(find.text('Total: 125,00 ₺ of 125,00 ₺'), findsOneWidget);
  });

  testWidgets('The test report button is only in a test APK', (tester) async {
    await openReview(
      tester,
      fullReceipt,
      ocrLines: [OcrLine.fromBox('MIGROS', const Rect.fromLTWH(0, 0, 100, 20))],
    );
    expect(find.text('Copy test report'), findsNothing);
  });

  testWidgets('The test report has the lines and the checked values', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final now = DateTime.now();
    await openReview(
      tester,
      ParsedReceipt(
        date: DateTime(now.year, now.month, now.day),
        total: 2950,
        items: const [
          ParsedReceiptItem(name: 'HAVLC PAKET', amount: 2950, checkName: true),
        ],
      ),
      ocrLines: [
        OcrLine.fromBox(
          'HAVLC PAKET  29,50',
          const Rect.fromLTWH(0, 0, 200, 20),
        ),
        OcrLine.fromBox(
          '52352900****9753 228249',
          const Rect.fromLTWH(0, 30, 200, 20),
        ),
      ],
      showTestReport: true,
    );

    // The tester fixes the name; the store stays empty.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'HAVLC PAKET'),
      'HAVUÇ PAKET',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy test report'));
    await tester.pumpAndSettle();

    // The empty store is saved as unknown, not as a right answer.
    expect(find.textContaining('saved as unknown'), findsOneWidget);
    await tester.tap(find.text('Checked, copy'));
    await tester.pumpAndSettle();

    expect(find.text('Test report copied.'), findsOneWidget);
    final report = jsonDecode(copied!) as Map<String, Object?>;
    expect(report['unknown'], ['vat', 'store']);
    expect(report['changed'], ['items']);
    final checked = report['checked'] as Map;
    expect(checked['total'], 2950);
    expect(checked['items'], [
      {'name': 'HAVUÇ PAKET', 'amount': 2950},
    ]);
    // Card and approval numbers are replaced with zeros.
    final lines = report['lines'] as List;
    expect((lines[1] as Map)['text'], '00000000****0000 000000');
  });

  testWidgets('Cancel does not copy the test report', (tester) async {
    await openReview(
      tester,
      fullReceipt,
      ocrLines: [OcrLine.fromBox('MIGROS', const Rect.fromLTWH(0, 0, 100, 20))],
      showTestReport: true,
    );
    await tester.tap(find.text('Copy test report'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Test report copied.'), findsNothing);
  });

  testWidgets('A discount is shown apart and shared out for the split', (
    tester,
  ) async {
    await openReview(
      tester,
      ParsedReceipt(
        storeName: 'Komagene',
        date: DateTime(2026, 11, 15),
        total: 49901,
        discount: 17499,
        items: const [
          ParsedReceiptItem(name: 'Çiğ Köfte', amount: 61400),
          ParsedReceiptItem(name: 'Yeşillik', amount: 6000),
        ],
      ),
    );

    // The items keep the prices printed on the receipt.
    expect(find.widgetWithText(TextFormField, '614,00'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '174,99'), findsOneWidget);
    expect(
      find.text(
        'Items: 674,00 ₺ − discount: 174,99 ₺ = 499,01 ₺ · '
        'Receipt total: 499,01 ₺',
      ),
      findsOneWidget,
    );
    expect(checkLineColor(tester), colorsOf(tester).primary);

    await tapContinue(tester);
    final form = tester.widget<AddExpenseScreen>(find.byType(AddExpenseScreen));
    expect(form.items.map((item) => item.amount).toList(), [45459, 4442]);
  });

  testWidgets('Without items the discount does not stop the equal split', (
    tester,
  ) async {
    await openReview(
      tester,
      const ParsedReceipt(
        storeName: 'Komagene',
        total: 49901,
        discount: 17499,
        items: [ParsedReceiptItem(name: 'Çiğ Köfte', amount: 67400)],
      ),
    );
    await tester.tap(find.byTooltip('Remove item'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '174,99'), findsNothing);

    await tapContinue(tester);
    expect(find.byType(AddExpenseScreen), findsOneWidget);
  });

  testWidgets('Continue without items opens the equal split', (tester) async {
    await openReview(
      tester,
      const ParsedReceipt(storeName: 'Şok', total: 5000),
    );
    await tapContinue(tester);

    expect(find.byType(AddExpenseScreen), findsOneWidget);
    expect(find.byType(ItemSplitCard), findsNothing);
    expect(find.byType(CheckboxListTile), findsNWidgets(2));
    expect(find.widgetWithText(TextFormField, 'Şok'), findsOneWidget);
    expect(find.text('25,00 ₺'), findsNWidgets(2));
  });

  testWidgets('Without group data there is no continue button', (tester) async {
    await openReview(tester, fullReceipt, withGroup: false);

    expect(find.text('Check receipt'), findsOneWidget);
    expect(find.text('Continue to split'), findsNothing);
  });

  testWidgets('The check screen works in dark mode', (tester) async {
    ThemeService.themeMode.value = ThemeMode.dark;
    addTearDown(() => ThemeService.themeMode.value = ThemeMode.system);

    await openReview(tester, fullReceipt);
    await tester.enterText(find.widgetWithText(TextFormField, '80,00'), '70');
    await tester.pumpAndSettle();

    final colors = colorsOf(tester);
    expect(colors.brightness, Brightness.dark);
    expect(checkLineColor(tester), colors.error);
    expect(tester.takeException(), isNull);
  });

  testWidgets('The check screen is in Turkish', (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('tr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await openReview(tester, fullReceipt);

    expect(find.text('Fişi kontrol et'), findsOneWidget);
    expect(find.text('Ürünler'), findsOneWidget);
    expect(find.text('Ürün ekle'), findsOneWidget);
    expect(find.text('Bölüştürmeye geç'), findsOneWidget);
    expect(
      find.text('Ürünlerin toplamı fiş toplamıyla eşleşiyor.'),
      findsOneWidget,
    );
  });

  testWidgets('Reading the text opens the check screen', (tester) async {
    await tester.pumpWidget(
      CoTabApp(
        home: ReceiptPreviewScreen(
          photo: XFile('missing-receipt.jpg'),
          readText: (_) async => 'MIGROS\nSÜT 1L  45,00\nTOPLAM  45,00',
        ),
      ),
    );

    await tester.tap(find.text('Read text'));
    await tester.pumpAndSettle();

    expect(find.byType(ReceiptReviewScreen), findsOneWidget);
    expect(find.text('Check receipt'), findsOneWidget);

    // Back on the photo screen, the raw text is kept, folded.
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Recognized text'), findsOneWidget);
    await tester.tap(find.text('Recognized text'));
    await tester.pumpAndSettle();
    expect(find.textContaining('TOPLAM  45,00'), findsOneWidget);

    // The main button opens the check screen again without reading again.
    await tester.tap(find.widgetWithText(FilledButton, 'Check receipt'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceiptReviewScreen), findsOneWidget);
  });

  testWidgets('The photo screen passes the OCR lines on', (tester) async {
    final lines = [
      OcrLine.fromBox('MIGROS', const Rect.fromLTWH(0, 0, 100, 20)),
      OcrLine.fromBox('TOPLAM', const Rect.fromLTWH(0, 40, 100, 20)),
      OcrLine.fromBox('45,00', const Rect.fromLTWH(150, 40, 60, 20)),
    ];
    await tester.pumpWidget(
      CoTabApp(
        home: ReceiptPreviewScreen(
          photo: XFile('missing-receipt.jpg'),
          readLines: (_) async => lines,
        ),
      ),
    );
    await tester.tap(find.text('Read text'));
    await tester.pumpAndSettle();

    final review = tester.widget<ReceiptReviewScreen>(
      find.byType(ReceiptReviewScreen),
    );
    expect(review.ocrLines, lines);
    expect(review.receipt.total, 4500);
  });

  testWidgets('Without a total, the check screen offers to take it again', (
    tester,
  ) async {
    await tester.pumpWidget(
      CoTabApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                const Text('Camera screen'),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ReceiptPreviewScreen(
                        photo: XFile('missing-receipt.jpg'),
                        readText: (_) async => 'Ngz Rd Hal iteas\nKAL 12,00',
                      ),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read text'));
    await tester.pumpAndSettle();

    expect(find.byType(ReceiptReviewScreen), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Retake photo'));
    await tester.pumpAndSettle();

    // Both the check screen and the photo screen are closed.
    expect(find.byType(ReceiptReviewScreen), findsNothing);
    expect(find.byType(ReceiptPreviewScreen), findsNothing);
    expect(find.text('Camera screen'), findsOneWidget);
  });

  testWidgets('With a total there is no retake button', (tester) async {
    await openReview(tester, fullReceipt);
    expect(find.text('Retake photo'), findsNothing);
  });

  testWidgets('After saving, the photo and check screens close', (
    tester,
  ) async {
    bool? result;
    await openFromStartScreen(
      tester,
      ReceiptPreviewScreen(
        photo: XFile('missing-receipt.jpg'),
        readText: (_) async => 'MIGROS\nSÜT 1L  45,00\nTOPLAM  45,00',
        group: testGroup,
        members: testMembers,
        currentUserId: 'ali',
      ),
      (value) => result = value,
    );

    await tester.tap(find.text('Read text'));
    await tester.pumpAndSettle();
    // The total is typed again, so this test does not depend on the parser.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Total (₺)'),
      '45',
    );
    await tapContinue(tester);
    expect(find.byType(AddExpenseScreen), findsOneWidget);

    // Saving needs Firebase, so the form is closed with true here, like
    // after a successful save.
    Navigator.pop(tester.element(find.byType(AddExpenseScreen)), true);
    await tester.pumpAndSettle();

    expect(find.byType(ReceiptReviewScreen), findsNothing);
    expect(find.byType(ReceiptPreviewScreen), findsNothing);
    expect(find.text('Start'), findsOneWidget);
    expect(result, true);
  });

  testWidgets('After saving, the scan screen closes too', (tester) async {
    bool? result;
    await openFromStartScreen(
      tester,
      ReceiptCameraScreen(
        pickImage: (_) async => XFile('missing-receipt.jpg'),
        group: testGroup,
        members: testMembers,
        currentUserId: 'ali',
      ),
      (value) => result = value,
    );

    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    // The photo screen returns true when the expense was saved.
    Navigator.pop(tester.element(find.byType(ReceiptPreviewScreen)), true);
    await tester.pumpAndSettle();

    expect(find.byType(ReceiptCameraScreen), findsNothing);
    expect(find.text('Start'), findsOneWidget);
    expect(result, true);
  });

  testWidgets('An expense with a receipt shows a receipt icon', (tester) async {
    Expense makeExpense(String? receiptPath) {
      return Expense(
        id: 'e1',
        groupId: 'group1',
        title: 'Migros',
        amount: 12500,
        paidBy: 'ali',
        category: 'food',
        expenseDate: DateTime(2025, 3, 14).millisecondsSinceEpoch,
        splitType: 'items',
        receiptPath: receiptPath,
        updatedAt: 1763200000000,
      );
    }

    await tester.pumpWidget(
      CoTabApp(
        home: Scaffold(
          body: Column(
            children: [
              ExpenseTile(
                expense: makeExpense('receipt.jpg'),
                payerName: 'Ali',
                onTap: () {},
                onLongPress: () {},
              ),
              ExpenseTile(
                expense: makeExpense(null),
                payerName: 'Ali',
                onTap: () {},
                onLongPress: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
  });
}
