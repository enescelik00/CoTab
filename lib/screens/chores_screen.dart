import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/chore.dart';
import '../models/chore_assignment.dart';
import '../models/group.dart';
import '../services/chore_service.dart';
import '../services/notification_service.dart';
import '../services/sync_service.dart';
import '../utils/chore_rotation.dart';
import '../widgets/chore_card.dart';
import 'add_chore_screen.dart';

// The chore schedule of a group: every chore with whose turn it is now
// and who is next. "Done" ticks off the current turn; press and hold a
// chore to delete it. The reminders are planned again after every change.
class ChoresScreen extends StatefulWidget {
  final Group group;
  // Each member is a map with the keys 'user_id', 'name' and 'role'.
  final List<Map<String, Object?>> members;
  final String currentUserId;
  // Tests pass their own chores and done turns. Then the screen does not
  // use SQLite, Firestore or notifications. In the app they are null.
  final Future<List<Chore>> Function()? choreLoader;
  final Future<Set<String>> Function()? doneLoader;

  const ChoresScreen({
    super.key,
    required this.group,
    required this.members,
    required this.currentUserId,
    this.choreLoader,
    this.doneLoader,
  });

  @override
  State<ChoresScreen> createState() => _ChoresScreenState();
}

class _ChoresScreenState extends State<ChoresScreen> {
  List<Chore> _chores = [];
  Set<String> _doneIds = {};
  bool _isLoading = true;

  bool get _isTest => widget.choreLoader != null;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _readChores();
    if (!_isTest) {
      await NotificationService.askPermission();
      await _refresh();
    }
  }

  // Also used by pull-to-refresh: sends my changes, downloads the latest
  // data of the group, shows it and plans the reminders again.
  Future<void> _refresh() async {
    if (!_isTest) {
      try {
        await SyncService.pushPending();
        await SyncService.pullGroup(widget.group.id);
      } catch (error) {
        // Probably offline. The local data is still shown.
      }
    }
    await _readChores();
    await _refreshReminders();
  }

  Future<void> _readChores() async {
    List<Chore> chores;
    Set<String> doneIds;
    if (_isTest) {
      chores = await widget.choreLoader!();
      doneIds = widget.doneLoader == null ? {} : await widget.doneLoader!();
    } else {
      chores = await ChoreService.getChores(groupId: widget.group.id);
      doneIds = await ChoreService.getDoneTurnIds(groupId: widget.group.id);
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _chores = chores;
      _doneIds = doneIds;
      _isLoading = false;
    });
  }

  Future<void> _refreshReminders() async {
    if (_isTest || !mounted) {
      return;
    }
    await ChoreService.refreshReminders(context);
  }

  // The name of a member, "You" for me, or "Unknown" if they left.
  String _memberName(String userId) {
    final texts = AppLocalizations.of(context)!;
    if (userId == widget.currentUserId) {
      return texts.choreYou;
    }
    for (final member in widget.members) {
      if (member['user_id'] == userId) {
        return member['name'] as String;
      }
    }
    return texts.unknownMember;
  }

  bool _isCurrentTurnDone(Chore chore) {
    final turn = turnOnDay(chore, DateTime.now());
    return _doneIds.contains(ChoreAssignment.createId(chore.id, turn));
  }

  Future<void> _openAddChore() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AddChoreScreen(group: widget.group, members: widget.members),
      ),
    );
    if (added == true) {
      await _readChores();
      await _refreshReminders();
    }
  }

  Future<void> _toggleDone(Chore chore) async {
    final texts = AppLocalizations.of(context)!;
    final turn = turnOnDay(chore, DateTime.now());
    final done = !_isCurrentTurnDone(chore);

    await ChoreService.setTurnDone(chore, turn, done);
    await _readChores();
    await _refreshReminders();
    if (mounted && done) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(texts.choreMarkedDone)));
    }
  }

  Future<void> _deleteChore(Chore chore) async {
    final texts = AppLocalizations.of(context)!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(texts.deleteChoreTitle),
        content: Text(texts.deleteChoreMessage(chore.name)),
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

    await ChoreService.deleteChore(chore);
    await _readChores();
    await _refreshReminders();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(texts.choresTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddChore,
        icon: const Icon(Icons.add),
        label: Text(texts.addChoreTitle),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(onRefresh: _refresh, child: _buildList(texts)),
    );
  }

  Widget _buildList(AppLocalizations texts) {
    final textTheme = Theme.of(context).textTheme;
    final today = DateTime.now();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // Extra space at the bottom so the button does not cover the last
      // chore.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        if (_chores.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(texts.choresEmpty, textAlign: TextAlign.center),
          )
        else ...[
          Text(texts.choresHint, style: textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final chore in _chores)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoreCard(
                chore: chore,
                today: today,
                isCurrentTurnDone: _isCurrentTurnDone(chore),
                nameOf: _memberName,
                onToggleDone: () => _toggleDone(chore),
                onLongPress: () => _deleteChore(chore),
              ),
            ),
        ],
      ],
    );
  }
}
