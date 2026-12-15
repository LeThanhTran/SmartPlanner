class Schedule {
  final int? id;
  final String title;
  final String description;
  final int? categoryId;
  final DateTime startTime;
  final DateTime endTime;
  final String location;

  const Schedule({
    this.id,
    required this.title,
    this.description = '',
    this.categoryId,
    required this.startTime,
    required this.endTime,
    this.location = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category_id': categoryId,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'location': location,
    };
  }

  factory Schedule.fromMap(Map<String, dynamic> map) {
    return Schedule(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String,
      categoryId: map['category_id'] as int?,
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: DateTime.parse(map['end_time'] as String),
      location: map['location'] as String,
    );
  }
}
