import '../models/shopping_item.dart';

// Small rules of the shopping list. They do not touch SQLite or Firebase,
// so they can be tested with plain unit tests.

// Removes spaces at the start and end and turns several spaces into one,
// so "  Milk   2L " is saved as "Milk 2L".
String cleanShoppingItemName(String name) {
  return name.trim().replaceAll(RegExp(r'\s+'), ' ');
}

// The items that still have to be bought, oldest first, so the list does
// not jump around when someone adds a new item.
List<ShoppingItem> itemsToBuy(List<ShoppingItem> items) {
  final result = <ShoppingItem>[];
  for (final item in items) {
    if (!item.isBought) {
      result.add(item);
    }
  }
  result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return result;
}

// The bought items, the last bought first.
List<ShoppingItem> boughtItems(List<ShoppingItem> items) {
  final result = <ShoppingItem>[];
  for (final item in items) {
    if (item.isBought) {
      result.add(item);
    }
  }
  result.sort((a, b) => (b.boughtAt ?? 0).compareTo(a.boughtAt ?? 0));
  return result;
}

// The bought items that are not an expense yet; "Add as expense" turns
// them into one expense.
List<ShoppingItem> boughtItemsWithoutExpense(List<ShoppingItem> items) {
  final result = <ShoppingItem>[];
  for (final item in boughtItems(items)) {
    if (item.expenseId == null) {
      result.add(item);
    }
  }
  return result;
}
