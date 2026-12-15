import 'package:material_ui/material_ui.dart';

import '../constants/note_options.dart';

class NotePriorityPicker extends StatelessWidget {
  final int selectedPriority;
  final ValueChanged<int> onChanged;

  const NotePriorityPicker({
    super.key,
    required this.selectedPriority,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: NoteOptions.priorities.entries.map((entry) {
        return ChoiceChip(
          label: Text(entry.value),
          selected: selectedPriority == entry.key,
          onSelected: (_) => onChanged(entry.key),
        );
      }).toList(),
    );
  }
}
