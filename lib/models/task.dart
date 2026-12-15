class Task {
  final int? id;
  final String title;
  final String description;
  final int? categoryId;
  final int priority;
  final DateTime? dueDate;
  final int status;
  final DateTime createdAt;

  const Task({
    this.id,
    required this.title,
    this.description = '',
    this.categoryId,
    this.priority = 1,
    this.dueDate,
    this.status = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category_id': categoryId,
      'priority': priority,
      'due_date': dueDate?.toIso8601String(),
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String,
      categoryId: map['category_id'] as int?,
      priority: map['priority'] as int,
      dueDate: map['due_date'] == null
          ? null
          : DateTime.parse(map['due_date'] as String),
      status: map['status'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
