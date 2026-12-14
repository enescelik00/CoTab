import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/group.dart';
import '../services/chore_service.dart';
import '../widgets/chore_card.dart';

// Asks for a new chore: its name, how often it repeats and who takes part.
// The turns go in the order in which the people are ticked; everybody is
// ticked at first, in the order of the member list. The chore starts today
// with the first person. On success it closes and returns true.
class AddChoreScreen extends StatefulWidget {
  final Group group;
  // Each member is a map with the keys 'user_id', 'name' and 'role'.
  final List<Map<String, Object?>> members;

  const AddChoreScreen({super.key, required this.group, required this.members});

  @override
  State<AddChoreScreen> createState() => _AddChoreScreenState();
}

class _AddChoreScreenState extends State<AddChoreScreen> {
  // How often a chore can repeat, in days.
  static const List<int> frequencyChoices = [1, 2, 3, 7, 14];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  int _everyDays = 7;
  // The user ids in rotation order.
  final List<String> _order = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    for (final member in widget.members) {
      _order.add(member['user_id'] as String);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // Ticking adds the person at the end of the order, unticking removes
  // them.
  void _toggleMember(String userId) {
    setState(() {
      if (_order.contains(userId)) {
        _order.remove(userId);
      } else {
        _order.add(userId);
      }
    });
  }

  Future<void> _save() async {
    final texts = AppLocalizations.of(context)!;

    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_order.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(texts.choreErrorNoMembers)));
      return;
    }

    setState(() {
      _isSaving = true;
    });
    await ChoreService.addChore(
      groupId: widget.group.id,
      name: _nameController.text.trim(),
      everyDays: _everyDays,
      memberOrder: List<String>.from(_order),
    );
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(texts.addChoreTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: texts.choreNameLabel),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return texts.choreErrorName;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _everyDays,
                style: textTheme.bodyLarge,
                decoration: InputDecoration(
                  labelText: texts.choreFrequencyLabel,
                ),
                items: [
                  for (final days in frequencyChoices)
                    DropdownMenuItem(
                      value: days,
                      child: Text(ChoreCard.frequencyText(texts, days)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _everyDays = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 24),
              Text(texts.choreWhoTitle, style: textTheme.titleMedium),
              Text(
                texts.choreWhoHint,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (final member in widget.members)
                      _buildMemberRow(member, colors),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(texts.saveButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // A member with a checkbox and, when ticked, their place in the order.
  Widget _buildMemberRow(Map<String, Object?> member, ColorScheme colors) {
    final userId = member['user_id'] as String;
    final place = _order.indexOf(userId);

    return CheckboxListTile(
      value: place >= 0,
      onChanged: (_) => _toggleMember(userId),
      title: Text(member['name'] as String),
      secondary: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        child: Text(place >= 0 ? '${place + 1}' : '–'),
      ),
    );
  }
}
