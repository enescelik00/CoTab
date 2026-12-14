import '../models/chore.dart';
import '../models/chore_assignment.dart';

// The rotation rules of the chore schedule. They do not touch SQLite or
// Firebase, so they can be tested with plain unit tests.
//
// A chore is split into turns. Turn 0 starts on the start date, turn 1
// everyDays days later, and so on. Turn k belongs to memberOrder[k % n],
// so with Ali, Ayşe and Can it goes Ali, Ayşe, Can, Ali, ...

// The hour of the day when a chore reminder is shown.
const int choreReminderHour = 10;

// The number of the day, counted from 1 January 1970. Calendar days are
// counted in UTC, so summer time changes never make a day 23 or 25 hours.
int dayNumber(DateTime date) {
  final utcDay = DateTime.utc(date.year, date.month, date.day);
  return utcDay.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
}

// Midnight of the given day (local time).
DateTime startOfDay(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}

// The turn that is running on the given day. Before the start date it is
// turn 0.
int turnOnDay(Chore chore, DateTime day) {
  final start = DateTime.fromMillisecondsSinceEpoch(chore.startDate);
  final days = dayNumber(day) - dayNumber(start);
  if (days < 0) {
    return 0;
  }
  return days ~/ chore.everyDays;
}

// The first day of a turn (midnight, local time).
DateTime turnStartDate(Chore chore, int turn) {
  final start = DateTime.fromMillisecondsSinceEpoch(chore.startDate);
  return DateTime(start.year, start.month, start.day + turn * chore.everyDays);
}

// Whose turn it is: the user id, or null if nobody is in the rotation.
String? memberOfTurn(Chore chore, int turn) {
  if (chore.memberOrder.isEmpty) {
    return null;
  }
  return chore.memberOrder[turn % chore.memberOrder.length];
}

// One reminder to show: which chore and when.
class ChoreReminder {
  final Chore chore;
  final int turn;
  final DateTime time;

  ChoreReminder({required this.chore, required this.turn, required this.time});
}

// The next reminders for userId: one at choreReminderHour on the first day
// of every turn of theirs, for the next turnsAhead turns of every chore.
// Turns that are already done (doneIds holds the ChoreAssignment ids) and
// times that have already passed are left out. The soonest come first, at
// most maxCount of them.
List<ChoreReminder> upcomingReminders({
  required List<Chore> chores,
  required Set<String> doneIds,
  required String userId,
  required DateTime now,
  int turnsAhead = 10,
  int maxCount = 30,
}) {
  final reminders = <ChoreReminder>[];

  for (final chore in chores) {
    final firstTurn = turnOnDay(chore, now);
    for (int turn = firstTurn; turn < firstTurn + turnsAhead; turn++) {
      if (memberOfTurn(chore, turn) != userId) {
        continue;
      }
      if (doneIds.contains(ChoreAssignment.createId(chore.id, turn))) {
        continue;
      }
      final day = turnStartDate(chore, turn);
      final time = DateTime(day.year, day.month, day.day, choreReminderHour);
      if (time.isAfter(now)) {
        reminders.add(ChoreReminder(chore: chore, turn: turn, time: time));
      }
    }
  }

  reminders.sort((a, b) => a.time.compareTo(b.time));
  if (reminders.length > maxCount) {
    return reminders.sublist(0, maxCount);
  }
  return reminders;
}
