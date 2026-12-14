import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cotab/main.dart';
import 'package:cotab/models/chore.dart';
import 'package:cotab/models/chore_assignment.dart';
import 'package:cotab/models/group.dart';
import 'package:cotab/screens/add_chore_screen.dart';
import 'package:cotab/screens/chores_screen.dart';
import 'package:cotab/utils/chore_rotation.dart';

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
  {'user_id': 'can', 'name': 'Can', 'role': 'member'},
];

Chore makeChore({
  String id = 'chore1',
  String name = 'Çöp',
  int everyDays = 1,
  List<String> order = const ['ali', 'ayse', 'can'],
  DateTime? start,
}) {
  return Chore(
    id: id,
    groupId: 'group1',
    name: name,
    everyDays: everyDays,
    memberOrder: order,
    startDate: (start ?? DateTime(2026, 12, 1)).millisecondsSinceEpoch,
    updatedAt: 1,
  );
}

void main() {
  group('Chore models', () {
    test('Chore keeps all fields after toMap and fromMap', () {
      final chore = Chore(
        id: 'chore1',
        groupId: 'group1',
        name: 'Bulaşık',
        everyDays: 7,
        memberOrder: ['ali', 'ayse'],
        startDate: 1763100000000,
        updatedAt: 1763200000000,
        deletedAt: 1763300000000,
      );

      final map = chore.toMap();
      expect(map['member_order'], 'ali,ayse');

      final copy = Chore.fromMap(map);
      expect(copy.id, 'chore1');
      expect(copy.groupId, 'group1');
      expect(copy.name, 'Bulaşık');
      expect(copy.everyDays, 7);
      expect(copy.memberOrder, ['ali', 'ayse']);
      expect(copy.startDate, 1763100000000);
      expect(copy.updatedAt, 1763200000000);
      expect(copy.deletedAt, 1763300000000);
    });

    test('ChoreAssignment keeps all fields and builds its id', () {
      final assignment = ChoreAssignment(
        id: ChoreAssignment.createId('chore1', 4),
        groupId: 'group1',
        choreId: 'chore1',
        userId: 'ayse',
        dueDate: 1763100000000,
        isDone: true,
        doneAt: 1763150000000,
        updatedAt: 1763200000000,
      );

      final map = assignment.toMap();
      expect(map['id'], 'chore1_4');
      expect(map['is_done'], 1);

      final copy = ChoreAssignment.fromMap(map);
      expect(copy.choreId, 'chore1');
      expect(copy.userId, 'ayse');
      expect(copy.dueDate, 1763100000000);
      expect(copy.isDone, true);
      expect(copy.doneAt, 1763150000000);
      expect(copy.deletedAt, isNull);
    });
  });

  group('Rotation', () {
    test('a daily chore goes round the members', () {
      final chore = makeChore();

      expect(turnOnDay(chore, DateTime(2026, 12, 1)), 0);
      expect(turnOnDay(chore, DateTime(2026, 12, 1, 23, 59)), 0);
      expect(turnOnDay(chore, DateTime(2026, 12, 4)), 3);
      expect(memberOfTurn(chore, 0), 'ali');
      expect(memberOfTurn(chore, 1), 'ayse');
      expect(memberOfTurn(chore, 2), 'can');
      expect(memberOfTurn(chore, 3), 'ali');
    });

    test('a weekly chore changes person every 7 days', () {
      final chore = makeChore(everyDays: 7);

      expect(turnOnDay(chore, DateTime(2026, 12, 7)), 0);
      expect(turnOnDay(chore, DateTime(2026, 12, 8)), 1);
      expect(turnStartDate(chore, 1), DateTime(2026, 12, 8));
      expect(turnStartDate(chore, 5), DateTime(2027, 1, 5));
    });

    test('days before the start belong to the first turn', () {
      final chore = makeChore();
      expect(turnOnDay(chore, DateTime(2026, 11, 20)), 0);
    });

    test('summer time changes do not move the turns', () {
      // Clocks change in many countries at the end of March.
      final chore = makeChore(start: DateTime(2027, 3, 20));
      expect(turnOnDay(chore, DateTime(2027, 4, 2)), 13);
      expect(turnStartDate(chore, 13), DateTime(2027, 4, 2));
    });

    test('a chore without people has nobody on turn', () {
      expect(memberOfTurn(makeChore(order: []), 0), isNull);
    });
  });

  group('Reminders', () {
    test('only my turns, at 10:00, soonest first', () {
      final reminders = upcomingReminders(
        chores: [makeChore()],
        doneIds: {},
        userId: 'ayse',
        now: DateTime(2026, 12, 1, 8),
        turnsAhead: 6,
      );

      expect(reminders.map((reminder) => reminder.time), [
        DateTime(2026, 12, 2, 10),
        DateTime(2026, 12, 5, 10),
      ]);
    });

    test('today is left out after 10:00 and when it is done', () {
      final chore = makeChore();

      final afterTen = upcomingReminders(
        chores: [chore],
        doneIds: {},
        userId: 'ali',
        now: DateTime(2026, 12, 1, 11),
        turnsAhead: 3,
      );
      expect(afterTen, isEmpty);

      final beforeTen = upcomingReminders(
        chores: [chore],
        doneIds: {},
        userId: 'ali',
        now: DateTime(2026, 12, 1, 9),
        turnsAhead: 3,
      );
      expect(beforeTen.length, 1);

      final done = upcomingReminders(
        chores: [chore],
        doneIds: {'chore1_0'},
        userId: 'ali',
        now: DateTime(2026, 12, 1, 9),
        turnsAhead: 3,
      );
      expect(done, isEmpty);
    });

    test('at most maxCount reminders over all chores', () {
      final reminders = upcomingReminders(
        chores: [
          makeChore(id: 'a', order: ['ali']),
          makeChore(id: 'b', order: ['ali']),
        ],
        doneIds: {},
        userId: 'ali',
        now: DateTime(2026, 12, 1),
        maxCount: 5,
      );

      expect(reminders.length, 5);
      for (int i = 1; i < reminders.length; i++) {
        expect(reminders[i].time.isBefore(reminders[i - 1].time), isFalse);
      }
    });
  });

  group('ChoresScreen', () {
    Future<void> openScreen(
      WidgetTester tester,
      List<Chore> chores, {
      Set<String> doneIds = const {},
    }) async {
      await tester.pumpWidget(
        CoTabApp(
          home: ChoresScreen(
            group: testGroup,
            members: testMembers,
            currentUserId: 'ali',
            choreLoader: () async => chores,
            doneLoader: () async => doneIds,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('no chores shows a hint', (tester) async {
      await openScreen(tester, []);
      expect(find.textContaining('No chores yet'), findsOneWidget);
    });

    testWidgets('shows whose turn it is and who is next', (tester) async {
      // Started today with me: now it is my turn, Ayşe is next.
      final today = DateTime.now();
      await openScreen(tester, [
        makeChore(start: DateTime(today.year, today.month, today.day)),
      ]);

      expect(find.text('Çöp'), findsOneWidget);
      expect(find.text('Every day'), findsOneWidget);
      expect(find.text('Now: You'), findsOneWidget);
      expect(find.textContaining('Next: Ayşe'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('a done turn shows Undo', (tester) async {
      final today = DateTime.now();
      await openScreen(
        tester,
        [makeChore(start: DateTime(today.year, today.month, today.day))],
        doneIds: {'chore1_0'},
      );

      expect(find.text('Undo'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
    });
  });

  group('AddChoreScreen', () {
    Future<void> openForm(WidgetTester tester) async {
      await tester.pumpWidget(
        CoTabApp(
          home: AddChoreScreen(group: testGroup, members: testMembers),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('an empty name shows an error', (tester) async {
      await openForm(tester);

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a name for the chore.'), findsOneWidget);
    });

    testWidgets('everybody is ticked in order, and ticking again moves '
        'the person to the end', (tester) async {
      await openForm(tester);

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      // Untick Ali: Ayşe is 1 and Can is 2.
      await tester.tap(find.text('Ali'));
      await tester.pumpAndSettle();
      expect(find.text('–'), findsOneWidget);
      expect(find.text('3'), findsNothing);

      // Tick Ali again: now he is 3.
      await tester.tap(find.text('Ali'));
      await tester.pumpAndSettle();
      final aliRow = find.ancestor(
        of: find.text('Ali'),
        matching: find.byType(CheckboxListTile),
      );
      expect(
        find.descendant(of: aliRow, matching: find.text('3')),
        findsOneWidget,
      );
    });

    testWidgets('nobody ticked shows an error', (tester) async {
      await openForm(tester);

      await tester.enterText(find.byType(TextFormField), 'Bulaşık');
      for (final name in ['Ali', 'Ayşe', 'Can']) {
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Tick at least one person.'), findsOneWidget);
    });
  });
}
