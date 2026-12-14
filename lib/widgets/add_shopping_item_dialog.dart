import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../utils/shopping_list.dart';

// Asks for the name of a new shopping list item. Returns the cleaned name
// with Navigator.pop, or null when Cancel was tapped.
class AddShoppingItemDialog extends StatefulWidget {
  const AddShoppingItemDialog({super.key});

  @override
  State<AddShoppingItemDialog> createState() => _AddShoppingItemDialogState();
}

class _AddShoppingItemDialogState extends State<AddShoppingItemDialog> {
  final _nameController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final name = cleanShoppingItemName(_nameController.text);
    if (name.isEmpty) {
      setState(() {
        _errorText = AppLocalizations.of(context)!.shoppingItemNameEmpty;
      });
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(texts.addShoppingItemButton),
      content: TextField(
        controller: _nameController,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          labelText: texts.shoppingItemNameLabel,
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancelButton),
        ),
        TextButton(onPressed: _save, child: Text(texts.saveButton)),
      ],
    );
  }
}
