class Note {
  static const int defaultColor = 0xFFFFFFFF;
  static const int lowPriority = 0;
  static const int mediumPriority = 1;
  static const int highPriority = 2;

  final int color;
  final int priority;
  final String? imagePath;

  final int? id;
  final String title;
  final String content;
  final int? categoryId;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Note({
    this.color = defaultColor,
    this.priority = mediumPriority,
    this.imagePath,
    this.id,
    required this.title,
    required this.content,
    this.categoryId,
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'color': color,
      'priority': priority,
      'image_path': imagePath,
      'id': id,
      'title': title,
      'content': content,
      'category_id': categoryId,
      'is_pinned': isPinned ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      color: (map['color'] as int?) ?? defaultColor,
      priority: (map['priority'] as int?) ?? mediumPriority,
      imagePath: map['image_path'] as String?,
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      categoryId: map['category_id'] as int?,
      isPinned: map['is_pinned'] == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
