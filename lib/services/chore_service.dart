import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../models/chore.dart';
import '../models/chore_assignment.dart';
import '../utils/chore_rotation.dart';
import 'auth_service.dart';
import 'database_helper.dart';
import 'notification_service.dart';
import 'sync_service.dart';

// Adding and deleting chores, ticking off turns, and planning the
// reminders. Everything is saved with SyncService.saveRow, so it works
// offline and reaches the other members when there is internet.
class ChoreService {
  // Saves a new chore that starts today with the first person of
  // memberOrder.
  static Future<void> addChore({
    required String groupId,
    required String name,
    required int everyDays,
    required List<String> memberOrder,
  }) async {
    final now = DateTime.now();

    // Firestore can create a new id without internet.
    final chore = Chore(
      id: FirebaseFirestore.instance.collection('chores').doc().id,
      groupId: groupId,
      name: name,
      everyDays: everyDays,
      memberOrder: memberOrder,
      startDate: startOfDay(now).millisecondsSinceEpoch,
      updatedAt: now.millisecondsSinceEpoch,
    );
    await SyncService.saveRow('chores', chore.toMap());
  }

  // Soft-deletes a chore. Its done turns stay; they are not shown any
  // more because they belong to a deleted chore.
  static Future<void> deleteChore(Chore chore) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    final row = chore.toMap();
    row['deleted_at'] = now;
    row['updated_at'] = now;
    await SyncService.saveRow('chores', row);
  }

  // Marks one turn as done, or as not done again.
  static Future<void> setTurnDone(Chore chore, int turn, bool done) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    final assignment = ChoreAssignment(
      id: ChoreAssignment.createId(chore.id, turn),
      groupId: chore.groupId,
      choreId: chore.id,
      userId: memberOfTurn(chore, turn) ?? '',
      dueDate: turnStartDate(chore, turn).millisecondsSinceEpoch,
      isDone: done,
      doneAt: done ? now : null,
      updatedAt: now,
    );
    await SyncService.saveRow('chore_assignments', assignment.toMap());
  }

  // The chores of a group (or, without groupId, of all my groups: the
  // phone only has the groups I am in), from SQLite.
  static Future<List<Chore>> getChores({String? groupId}) async {
    final db = await DatabaseHelper.getDatabase();
    final List<Map<String, Object?>> rows;
    if (groupId == null) {
      rows = await db.query(
        'chores',
        where: 'deleted_at IS NULL',
        orderBy: 'name',
      );
    } else {
      rows = await db.query(
        'chores',
        where: 'group_id = ? AND deleted_at IS NULL',
        whereArgs: [groupId],
        orderBy: 'name',
      );
    }

    final chores = <Chore>[];
    for (final row in rows) {
      chores.add(Chore.fromMap(row));
    }
    return chores;
  }

  // The ids of the turns that are done (see ChoreAssignment.createId).
  static Future<Set<String>> getDoneTurnIds({String? groupId}) async {
    final db = await DatabaseHelper.getDatabase();
    final List<Map<String, Object?>> rows;
    if (groupId == null) {
      rows = await db.query(
        'chore_assignments',
        columns: ['id'],
        where: 'is_done = 1 AND deleted_at IS NULL',
      );
    } else {
      rows = await db.query(
        'chore_assignments',
        columns: ['id'],
        where: 'group_id = ? AND is_done = 1 AND deleted_at IS NULL',
        whereArgs: [groupId],
      );
    }

    final ids = <String>{};
    for (final row in rows) {
      ids.add(row['id'] as String);
    }
    return ids;
  }

  // Plans the reminders of the signed-in user for the chores of all their
  // groups. Takes a BuildContext only to read the translated texts.
  static Future<void> refreshReminders(BuildContext context) async {
    final userId = AuthService.currentUserId;
    if (userId == null) {
      return;
    }
    final texts = AppLocalizations.of(context)!;

    final chores = await getChores();
    final doneIds = await getDoneTurnIds();
    final reminders = upcomingReminders(
      chores: chores,
      doneIds: doneIds,
      userId: userId,
      now: DateTime.now(),
    );

    await NotificationService.scheduleChoreReminders(
      reminders: reminders,
      channelName: texts.choreReminderChannel,
      title: (reminder) => texts.choreReminderTitle,
      body: (reminder) => texts.choreReminderBody(reminder.chore.name),
    );
  }
}
