// One thing on the shared shopping list of a group, e.g. "Milk 2L".
// When someone buys it, isBought becomes true and boughtBy/boughtAt are set.
class ShoppingItem {
  final String id;
  final String groupId;
  final String name;
  final String addedBy; // user id of the person who added it
  final int createdAt;
  final bool isBought;
  final String? boughtBy; // user id, only when bought
  final int? boughtAt; // only when bought
  final String? expenseId; // set when it was added as an expense
  final int updatedAt;
  final int? deletedAt;

  ShoppingItem({
    required this.id,
    required this.groupId,
    required this.name,
    required this.addedBy,
    required this.createdAt,
    this.isBought = false,
    this.boughtBy,
    this.boughtAt,
    this.expenseId,
    required this.updatedAt,
    this.deletedAt,
  });

  // Converts the item to a map for the SQLite `shopping_items` table.
  // The Firestore document uses the same map. SQLite has no bool, so
  // is_bought is 0 or 1.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'group_id': groupId,
      'name': name,
      'added_by': addedBy,
      'created_at': createdAt,
      'is_bought': isBought ? 1 : 0,
      'bought_by': boughtBy,
      'bought_at': boughtAt,
      'expense_id': expenseId,
      'updated_at': updatedAt,
      'deleted_at': deletedAt,
    };
  }

  // Creates an item from a SQLite row or a Firestore document.
  factory ShoppingItem.fromMap(Map<String, dynamic> map) {
    return ShoppingItem(
      id: map['id'] as String,
      groupId: map['group_id'] as String,
      name: map['name'] as String,
      addedBy: map['added_by'] as String,
      createdAt: map['created_at'] as int,
      isBought: map['is_bought'] == 1,
      boughtBy: map['bought_by'] as String?,
      boughtAt: map['bought_at'] as int?,
      expenseId: map['expense_id'] as String?,
      updatedAt: map['updated_at'] as int,
      deletedAt: map['deleted_at'] as int?,
    );
  }
}
