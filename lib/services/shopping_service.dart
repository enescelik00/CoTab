import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/shopping_item.dart';
import 'database_helper.dart';
import 'sync_service.dart';

// Adding, ticking off and deleting items of the shared shopping list.
// Like expenses, every change is saved with SyncService.saveRow, so it
// works offline and reaches the other members when there is internet.
// listenToGroup() makes the list real-time: changes of the other members
// arrive while the shopping list screen is open.
class ShoppingService {
  static Future<void> addItem({
    required String groupId,
    required String name,
    required String userId,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Firestore can create a new id without internet.
    final item = ShoppingItem(
      id: FirebaseFirestore.instance.collection('shopping_items').doc().id,
      groupId: groupId,
      name: name,
      addedBy: userId,
      createdAt: now,
      updatedAt: now,
    );
    await SyncService.saveRow('shopping_items', item.toMap());
  }

  // Ticks an item off (bought = true) or puts it back on the list.
  static Future<void> setBought(
    ShoppingItem item,
    bool bought,
    String userId,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    final row = item.toMap();
    row['is_bought'] = bought ? 1 : 0;
    row['bought_by'] = bought ? userId : null;
    row['bought_at'] = bought ? now : null;
    row['updated_at'] = now;
    await SyncService.saveRow('shopping_items', row);
  }

  // Remembers that the bought items were added as this expense, so they
  // are not offered as an expense again.
  static Future<void> linkToExpense(
    List<ShoppingItem> items,
    String expenseId,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final item in items) {
      final row = item.toMap();
      row['expense_id'] = expenseId;
      row['updated_at'] = now;
      await SyncService.saveRow('shopping_items', row);
    }
  }

  // Soft-deletes an item.
  static Future<void> deleteItem(ShoppingItem item) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    final row = item.toMap();
    row['deleted_at'] = now;
    row['updated_at'] = now;
    await SyncService.saveRow('shopping_items', row);
  }

  // All items of a group that are not deleted, from SQLite.
  static Future<List<ShoppingItem>> getItems(String groupId) async {
    final db = await DatabaseHelper.getDatabase();
    final rows = await db.query(
      'shopping_items',
      where: 'group_id = ? AND deleted_at IS NULL',
      whereArgs: [groupId],
    );

    final items = <ShoppingItem>[];
    for (final row in rows) {
      items.add(ShoppingItem.fromMap(row));
    }
    return items;
  }

  // Listens to the shopping items of a group in Firestore. Every time
  // something changes (also when another member adds or buys an item),
  // the changed rows are saved to SQLite ("newer wins") and onChanged is
  // called, so the screen can read the list again.
  // Call cancel() on the returned subscription when the screen closes.
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>> listenToGroup(
    String groupId,
    void Function() onChanged,
  ) {
    return FirebaseFirestore.instance
        .collection('shopping_items')
        .where('group_id', isEqualTo: groupId)
        .snapshots()
        .listen(
          (snapshot) async {
            for (final change in snapshot.docChanges) {
              final data = change.doc.data();
              // We never really delete documents (soft delete), so a
              // removed document only means it left this query.
              if (change.type == DocumentChangeType.removed || data == null) {
                continue;
              }
              await SyncService.saveIfNewer('shopping_items', data);
            }
            onChanged();
          },
          onError: (Object error) {
            // Offline or no access. The list saved on the phone is still
            // shown, and pull-to-refresh tries again.
          },
        );
  }
}
