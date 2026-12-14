import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cotab/main.dart';
import 'package:cotab/models/group.dart';
import 'package:cotab/models/shopping_item.dart';
import 'package:cotab/screens/shopping_list_screen.dart';
import 'package:cotab/utils/shopping_list.dart';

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

ShoppingItem makeItem(
  String id,
  String name, {
  int createdAt = 1000,
  bool isBought = false,
  String? boughtBy,
  int? boughtAt,
}) {
  return ShoppingItem(
    id: id,
    groupId: 'group1',
    name: name,
    addedBy: 'ali',
    createdAt: createdAt,
    isBought: isBought,
    boughtBy: boughtBy,
    boughtAt: boughtAt,
    updatedAt: createdAt,
  );
}

// Opens the screen with fixed items, so no SQLite or Firebase is needed.
Future<void> openScreen(WidgetTester tester, List<ShoppingItem> items) async {
  await tester.pumpWidget(
    CoTabApp(
      home: ShoppingListScreen(
        group: testGroup,
        members: testMembers,
        currentUserId: 'ali',
        itemLoader: () async => items,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('ShoppingItem', () {
    test('keeps all fields after toMap and fromMap', () {
      final item = ShoppingItem(
        id: 'item1',
        groupId: 'group1',
        name: 'Süt 2L',
        addedBy: 'ali',
        createdAt: 1763100000000,
        isBought: true,
        boughtBy: 'ayse',
        boughtAt: 1763150000000,
        expenseId: 'expense1',
        updatedAt: 1763200000000,
        deletedAt: 1763300000000,
      );

      final copy = ShoppingItem.fromMap(item.toMap());

      expect(copy.id, 'item1');
      expect(copy.groupId, 'group1');
      expect(copy.name, 'Süt 2L');
      expect(copy.addedBy, 'ali');
      expect(copy.createdAt, 1763100000000);
      expect(copy.isBought, true);
      expect(copy.boughtBy, 'ayse');
      expect(copy.boughtAt, 1763150000000);
      expect(copy.expenseId, 'expense1');
      expect(copy.updatedAt, 1763200000000);
      expect(copy.deletedAt, 1763300000000);
    });

    test('toMap uses the column names of the table and 0/1 for bought', () {
      final map = makeItem('item1', 'Ekmek').toMap();

      expect(map.keys.toSet(), {
        'id',
        'group_id',
        'name',
        'added_by',
        'created_at',
        'is_bought',
        'bought_by',
        'bought_at',
        'expense_id',
        'updated_at',
        'deleted_at',
      });
      expect(map['is_bought'], 0);
      expect(map['bought_by'], isNull);
      expect(map['deleted_at'], isNull);
    });
  });

  group('shopping list rules', () {
    test('cleanShoppingItemName trims and joins spaces', () {
      expect(cleanShoppingItemName('  Süt   2L '), 'Süt 2L');
      expect(cleanShoppingItemName('   '), '');
    });

    test('items to buy are oldest first, bought items newest first', () {
      final items = [
        makeItem('b', 'Ekmek', createdAt: 2000),
        makeItem('x', 'Çay', isBought: true, boughtBy: 'ali', boughtAt: 10),
        makeItem('a', 'Süt', createdAt: 1000),
        makeItem('y', 'Peynir', isBought: true, boughtBy: 'ali', boughtAt: 20),
      ];

      expect(itemsToBuy(items).map((item) => item.id), ['a', 'b']);
      expect(boughtItems(items).map((item) => item.id), ['y', 'x']);
    });
  });

  group('ShoppingListScreen', () {
    testWidgets('an empty list shows a hint', (tester) async {
      await openScreen(tester, []);

      expect(
        find.text('The list is empty. Add what the house needs.'),
        findsOneWidget,
      );
      expect(find.text('To buy'), findsNothing);
    });

    testWidgets('shows items to buy and bought items with names', (
      tester,
    ) async {
      await openScreen(tester, [
        makeItem('a', 'Süt'),
        makeItem('b', 'Ekmek', isBought: true, boughtBy: 'ayse', boughtAt: 5),
      ]);

      expect(find.text('To buy'), findsOneWidget);
      expect(find.text('Bought'), findsOneWidget);
      expect(find.text('Süt'), findsOneWidget);
      expect(find.text('Added by Ali'), findsOneWidget);
      expect(find.text('Ekmek'), findsOneWidget);
      expect(find.text('Bought by Ayşe'), findsOneWidget);

      final bread = tester.widget<Text>(find.text('Ekmek'));
      expect(bread.style?.decoration, TextDecoration.lineThrough);
    });

    testWidgets('when everything is bought it says so', (tester) async {
      await openScreen(tester, [
        makeItem('b', 'Ekmek', isBought: true, boughtBy: 'ali', boughtAt: 5),
      ]);

      expect(find.text('Everything is bought.'), findsOneWidget);
    });

    testWidgets('adding an empty name shows an error', (tester) async {
      await openScreen(tester, []);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter what to buy.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('Add as expense is offered for bought items only', (
      tester,
    ) async {
      await openScreen(tester, [makeItem('a', 'Süt')]);
      expect(find.text('Add as expense'), findsNothing);
    });

    testWidgets('Add as expense is shown when something was bought', (
      tester,
    ) async {
      await openScreen(tester, [
        makeItem('b', 'Ekmek', isBought: true, boughtBy: 'ali', boughtAt: 5),
      ]);
      expect(find.text('Add as expense'), findsOneWidget);
    });

    testWidgets('Add as expense opens the item split with the bought items', (
      tester,
    ) async {
      await openScreen(tester, [
        makeItem('a', 'Süt'),
        makeItem('b', 'Ekmek', isBought: true, boughtBy: 'ali', boughtAt: 5),
        makeItem('c', 'Çay', isBought: true, boughtBy: 'ayse', boughtAt: 6),
      ]);

      await tester.tap(find.text('Add as expense'));
      await tester.pumpAndSettle();

      // The expense form, with one item card per bought item and empty
      // prices; the item that is still to buy is not there.
      expect(find.text('Add expense'), findsWidgets);
      expect(find.widgetWithText(TextField, 'Ekmek'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Çay'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Süt'), findsNothing);
    });

    testWidgets('an item already in expenses is not offered again', (
      tester,
    ) async {
      final item = ShoppingItem(
        id: 'b',
        groupId: 'group1',
        name: 'Ekmek',
        addedBy: 'ali',
        createdAt: 1,
        isBought: true,
        boughtBy: 'ali',
        boughtAt: 5,
        expenseId: 'expense1',
        updatedAt: 5,
      );
      await openScreen(tester, [item]);

      expect(find.text('Add as expense'), findsNothing);
      expect(find.text('Bought by Ali · in expenses'), findsOneWidget);
    });

    testWidgets('Cancel closes the add dialog', (tester) async {
      await openScreen(tester, []);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
