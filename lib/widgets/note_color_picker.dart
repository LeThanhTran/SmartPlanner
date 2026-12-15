import 'package:material_ui/material_ui.dart';

import '../constants/note_options.dart';

class NoteColorPicker extends StatelessWidget {
  final int selectedColor;
  final ValueChanged<int> onChanged;

  const NoteColorPicker({
    super.key,
    required this.selectedColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: NoteOptions.colors.map((value) {
        final selected = value == selectedColor;

        return GestureDetector(
          onTap: () => onChanged(value),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Color(value),
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? Colors.blue : Colors.grey,
                width: selected ? 3 : 1,
              ),
            ),
            child: selected
                ? const Icon(Icons.check, color: Colors.blue)
                : null,
          ),
        );
      }).toList(),
    );
  }
}
