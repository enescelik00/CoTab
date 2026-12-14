// One turn of a chore: whose turn it was and whether it was done.
// A row is only saved when somebody taps "Done", so a turn without a row
// is simply not done yet.
class ChoreAssignment {
  final String id;
  final String groupId;
  final String choreId;
  final String userId; // whose turn it was
  final int dueDate; // the first day of the turn, midnight, milliseconds
  final bool isDone;
  final int? doneAt;
  final int updatedAt;
  final int? deletedAt;

  ChoreAssignment({
    required this.id,
    required this.groupId,
    required this.choreId,
    required this.userId,
    required this.dueDate,
    this.isDone = false,
    this.doneAt,
    required this.updatedAt,
    this.deletedAt,
  });

  // The id is '${choreId}_$turn' (turn 0, 1, 2, ...), so both phones use
  // the same id for the same turn and "Done" is never saved twice.
  static String createId(String choreId, int turn) {
    return '${choreId}_$turn';
  }

  // Converts the assignment to a map for the SQLite `chore_assignments`
  // table. The Firestore document uses the same map. is_done is 0 or 1.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'group_id': groupId,
      'chore_id': choreId,
      'user_id': userId,
      'due_date': dueDate,
      'is_done': isDone ? 1 : 0,
      'done_at': doneAt,
      'updated_at': updatedAt,
      'deleted_at': deletedAt,
    };
  }

  // Creates an assignment from a SQLite row or a Firestore document.
  factory ChoreAssignment.fromMap(Map<String, dynamic> map) {
    return ChoreAssignment(
      id: map['id'] as String,
      groupId: map['group_id'] as String,
      choreId: map['chore_id'] as String,
      userId: map['user_id'] as String,
      dueDate: map['due_date'] as int,
      isDone: map['is_done'] == 1,
      doneAt: map['done_at'] as int?,
      updatedAt: map['updated_at'] as int,
      deletedAt: map['deleted_at'] as int?,
    );
  }
}
