
class Task {
  final String id;
  final String title;
  final String description;
  final String priority;
  final String dueDate;
  final bool isCompleted;
  final String updatedAt;
  final String syncStatus;
  final bool isDeleted;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.dueDate,
    this.isCompleted = false,
    required this.updatedAt,
    this.syncStatus = 'pending',
    this.isDeleted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'priority': priority,
      'due_date': dueDate,
      'is_completed': isCompleted ? 1 : 0,
      'updated_at': updatedAt,
      'sync_status': syncStatus,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      priority: map['priority'],
      dueDate: map['due_date'],
      isCompleted: map['is_completed'] == 1,
      updatedAt: map['updated_at'],
      syncStatus: map['sync_status'],
      isDeleted: map['is_deleted'] == 1,
    );
  }

  Task copyWith({
    String? title,
    String? description,
    String? priority,
    String? dueDate,
    bool? isCompleted,
    String? syncStatus,
    bool? isDeleted,
    String? updatedAt,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
