class NoteOptions {
  NoteOptions._();

  static const List<int> colors = [
    0xFFFFFFFF,
    0xFFFEF3C7,
    0xFFDCFCE7,
    0xFFDBEAFE,
    0xFFFCE7F3,
    0xFFEDE9FE,
    0xFFFFEDD5,
  ];

  static const Map<int, String> priorities = {
    0: 'Thấp',
    1: 'Trung bình',
    2: 'Cao',
  };

  static String priorityLabel(int priority) {
    return priorities[priority] ?? 'Trung bình';
  }

  static int priorityColor(int priority) {
    switch (priority) {
      case 0:
        return 0xFF16A34A;
      case 2:
        return 0xFFDC2626;
      default:
        return 0xFFD97706;
    }
  }
}
