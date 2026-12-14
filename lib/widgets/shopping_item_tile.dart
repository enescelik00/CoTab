import 'package:flutter/material.dart';

import '../models/shopping_item.dart';

// One row of the shopping list: a checkbox, the name and a grey line
// below it ("Added by Ali" or "Bought by Ayşe"). A bought item is crossed
// out.
class ShoppingItemTile extends StatelessWidget {
  final ShoppingItem item;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const ShoppingItemTile({
    super.key,
    required this.item,
    required this.subtitle,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    TextStyle? nameStyle;
    if (item.isBought) {
      nameStyle = TextStyle(
        decoration: TextDecoration.lineThrough,
        color: colors.onSurfaceVariant,
      );
    }

    return ListTile(
      leading: Checkbox(value: item.isBought, onChanged: (_) => onTap()),
      title: Text(item.name, style: nameStyle),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: colors.onSurfaceVariant),
      ),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}
