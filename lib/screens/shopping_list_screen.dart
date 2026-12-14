import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/expense_item.dart';
import '../models/group.dart';
import '../models/shopping_item.dart';
import '../services/shopping_service.dart';
import '../services/sync_service.dart';
import '../utils/shopping_list.dart';
import '../widgets/add_shopping_item_dialog.dart';
import '../widgets/shopping_item_tile.dart';
import 'add_expense_screen.dart';

// The shared shopping list of a group: what still has to be bought, and
// what was bought. Tap an item to tick it off (or put it back), press and
// hold to delete it. Changes of the other members show up right away.
class ShoppingListScreen extends StatefulWidget {
  final Group group;
  // Each member is a map with the keys 'user_id', 'name' and 'role'.
  final List<Map<String, Object?>> members;
  final String currentUserId;
  // Tests pass their own function that returns items. Then the screen uses
  // it instead of SQLite and Firestore (no sync, no listening). In the app
  // it is null.
  final Future<List<ShoppingItem>> Function()? itemLoader;

  const ShoppingListScreen({
    super.key,
    required this.group,
    required this.members,
    required this.currentUserId,
    this.itemLoader,
  });

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  List<ShoppingItem> _items = [];
  bool _isLoading = true;
  // Listens to Firestore while the screen is open (real-time updates).
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  @override
  void initState() {
    super.initState();
    _readItems();
    if (widget.itemLoader == null) {
      _subscription = ShoppingService.listenToGroup(
        widget.group.id,
        _readItems,
      );
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _readItems() async {
    List<ShoppingItem> items;
    if (widget.itemLoader != null) {
      items = await widget.itemLoader!();
    } else {
      items = await ShoppingService.getItems(widget.group.id);
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _items = items;
      _isLoading = false;
    });
  }

  // Pull-to-refresh: sends my changes, downloads the latest data of the
  // group and shows the list again.
  Future<void> _refresh() async {
    if (widget.itemLoader == null) {
      try {
        await SyncService.pushPending();
        await SyncService.pullGroup(widget.group.id);
      } catch (error) {
        // Probably offline. The local list is still shown.
      }
    }
    await _readItems();
  }

  // The name of a member, or "Unknown" if they are not in the group.
  String _memberName(String userId) {
    for (final member in widget.members) {
      if (member['user_id'] == userId) {
        return member['name'] as String;
      }
    }
    return AppLocalizations.of(context)!.unknownMember;
  }

  Future<void> _addItem() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const AddShoppingItemDialog(),
    );
    if (name == null) {
      return;
    }

    await ShoppingService.addItem(
      groupId: widget.group.id,
      name: name,
      userId: widget.currentUserId,
    );
    await _readItems();
  }

  Future<void> _toggleBought(ShoppingItem item) async {
    await ShoppingService.setBought(item, !item.isBought, widget.currentUserId);
    await _readItems();
  }

  Future<void> _deleteItem(ShoppingItem item) async {
    final texts = AppLocalizations.of(context)!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(texts.deleteShoppingItemTitle),
        content: Text(texts.deleteShoppingItemMessage(item.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(texts.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(texts.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    await ShoppingService.deleteItem(item);
    await _readItems();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(texts.shoppingItemDeleted)));
    }
  }

  // "Bought by Ayşe", plus "· in expenses" once it was added as an
  // expense.
  String _boughtSubtitle(AppLocalizations texts, ShoppingItem item) {
    final boughtBy = texts.shoppingBoughtBy(_memberName(item.boughtBy ?? ''));
    if (item.expenseId == null) {
      return boughtBy;
    }
    return '$boughtBy · ${texts.shoppingInExpenses}';
  }

  // Opens the expense form in the item split with the bought items that
  // are not an expense yet. The prices are typed in there. After saving,
  // the items are linked to the new expense.
  Future<void> _addBoughtAsExpense() async {
    final texts = AppLocalizations.of(context)!;
    final items = boughtItemsWithoutExpense(_items);

    final expenseItems = <ExpenseItem>[];
    for (final item in items) {
      expenseItems.add(
        ExpenseItem(
          // The ids are not used for a new expense.
          id: item.id,
          groupId: item.groupId,
          expenseId: '',
          name: item.name,
          amount: 0,
          updatedAt: item.updatedAt,
        ),
      );
    }

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddExpenseScreen(
          group: widget.group,
          members: widget.members,
          currentUserId: widget.currentUserId,
          items: expenseItems,
          onSaved: (expense) =>
              ShoppingService.linkToExpense(items, expense.id),
        ),
      ),
    );
    if (saved == true) {
      await _readItems();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(texts.shoppingExpenseSaved)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(texts.shoppingListTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: Text(texts.addShoppingItemButton),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(onRefresh: _refresh, child: _buildList(texts)),
    );
  }

  Widget _buildList(AppLocalizations texts) {
    final textTheme = Theme.of(context).textTheme;
    final toBuy = itemsToBuy(_items);
    final bought = boughtItems(_items);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // Extra space at the bottom so the button does not cover the last
      // item.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(texts.shoppingListEmpty, textAlign: TextAlign.center),
          )
        else ...[
          Text(texts.shoppingListHint, style: textTheme.bodySmall),
          const SizedBox(height: 16),
          Text(texts.shoppingToBuyTitle, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          if (toBuy.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  texts.shoppingAllBought,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final item in toBuy)
                    ShoppingItemTile(
                      item: item,
                      subtitle: texts.shoppingAddedBy(
                        _memberName(item.addedBy),
                      ),
                      onTap: () => _toggleBought(item),
                      onLongPress: () => _deleteItem(item),
                    ),
                ],
              ),
            ),
          if (bought.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    texts.shoppingBoughtTitle,
                    style: textTheme.titleMedium,
                  ),
                ),
                if (boughtItemsWithoutExpense(_items).isNotEmpty)
                  TextButton.icon(
                    onPressed: _addBoughtAsExpense,
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: Text(texts.shoppingAddAsExpense),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final item in bought)
                    ShoppingItemTile(
                      item: item,
                      subtitle: _boughtSubtitle(texts, item),
                      onTap: () => _toggleBought(item),
                      onLongPress: () => _deleteItem(item),
                    ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}
