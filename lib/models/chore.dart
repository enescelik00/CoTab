// A duty that goes round the members of a group, e.g. "Take out the
// trash". Every `everyDays` days it is the next person's turn, in the
// order of memberOrder, starting on startDate with the first person.
class Chore {
  final String id;
  final String groupId;
  final String name;
  final int everyDays; // 1 = every day, 7 = every week
  final List<String> memberOrder; // user ids in rotation order
  final int startDate; // midnight of the first day, milliseconds
  final int updatedAt;
  final int? deletedAt;

  Chore({
    required this.id,
    required this.groupId,
    required this.name,
    required this.everyDays,
    required this.memberOrder,
    required this.startDate,
    required this.updatedAt,
    this.deletedAt,
  });

  // Converts the chore to a map for the SQLite `chores` table.
  // The Firestore document uses the same map. SQLite has no list type, so
  // the member order is saved as user ids joined by commas.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'group_id': groupId,
      'name': name,
      'every_days': everyDays,
      'member_order': memberOrder.join(','),
      'start_date': startDate,
      'updated_at': updatedAt,
      'deleted_at': deletedAt,
    };
  }

  // Creates a chore from a SQLite row or a Firestore document.
  factory Chore.fromMap(Map<String, dynamic> map) {
    final orderText = map['member_order'] as String;
    final memberOrder = <String>[];
    for (final userId in orderText.split(',')) {
      if (userId.isNotEmpty) {
        memberOrder.add(userId);
      }
    }

    return Chore(
      id: map['id'] as String,
      groupId: map['group_id'] as String,
      name: map['name'] as String,
      everyDays: map['every_days'] as int,
      memberOrder: memberOrder,
      startDate: map['start_date'] as int,
      updatedAt: map['updated_at'] as int,
      deletedAt: map['deleted_at'] as int?,
    );
  }
}
