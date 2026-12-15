import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../models/note.dart';
import '../../providers/note_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/note_card.dart';
import 'note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();

    _searchController = TextEditingController(
      text: context.read<NoteProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters(NoteProvider provider) {
    _searchController.clear();
    provider.clearFilters();
  }

  Future<void> _pickCreatedDate() async {
    final provider = context.read<NoteProvider>();
    final now = DateTime.now();

    FocusScope.of(context).unfocus();

    final selected = await showDatePicker(
      context: context,
      initialDate: provider.selectedCreatedDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
    );

    if (!mounted || selected == null) return;

    provider.filterByCreatedDate(selected);
  }

  Future<void> _openEditor(BuildContext context, {Note? note}) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => NoteEditorScreen(note: note)));
  }

  Future<void> _deleteNote(BuildContext context, Note note) async {
    final provider = context.read<NoteProvider>();
    final dashboard = context.read<DashboardProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa ghi chú'),
        content: Text('Bạn có chắc muốn xóa "${note.title}" không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || note.id == null) return;

    try {
      await provider.deleteNote(note.id!);
      await dashboard.loadDashboard();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã xóa ghi chú')));
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Không thể xóa: $error')));
    }
  }

  Future<void> _togglePin(BuildContext context, Note note) async {
    try {
      await context.read<NoteProvider>().togglePin(note);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            note.isPinned ? 'Đã bỏ ghim ghi chú' : 'Đã ghim ghi chú',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi: $error')));
    }
  }

  Widget _buildNoteCard(
    BuildContext context,
    NoteProvider provider,
    Note note,
  ) {
    return NoteCard(
      note: note,
      category: provider.getCategoryById(note.categoryId),
      onTap: () => _openEditor(context, note: note),
      onPin: () => _togglePin(context, note),
      onDelete: () => _deleteNote(context, note),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NoteProvider>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_note',
        tooltip: 'Thêm ghi chú',
        onPressed: provider.isLoading || provider.errorMessage != null
            ? null
            : () => _openEditor(context),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: provider.loadNotes,
          child: ListView(
            padding: EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: TextField(
                  controller: _searchController,
                  onChanged: provider.searchNotes,
                  decoration: const InputDecoration(
                    hintText: 'Tìm kiếm ghi chú...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('Tất cả'),
                        selected: provider.selectedCategoryId == null,
                        onSelected: (_) => provider.filterByCategory(null),
                      ),
                    ),
                    ...provider.categories.map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(category.name),
                          selected: provider.selectedCategoryId == category.id,
                          onSelected: (selected) {
                            provider.filterByCategory(
                              selected ? category.id : null,
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children:
                            [
                                  const Center(child: Text('Ưu tiên: ')),

                                  FilterChip(
                                    label: const Text('Tất cả'),
                                    selected: provider.selectedPriority == null,
                                    onSelected: (_) =>
                                        provider.filterByPriority(null),
                                  ),
                                  FilterChip(
                                    label: const Text('Thấp'),
                                    selected: provider.selectedPriority == 0,
                                    onSelected: (selected) => provider
                                        .filterByPriority(selected ? 0 : null),
                                  ),
                                  FilterChip(
                                    label: const Text('Trung bình'),
                                    selected: provider.selectedPriority == 1,
                                    onSelected: (selected) => provider
                                        .filterByPriority(selected ? 1 : null),
                                  ),
                                  FilterChip(
                                    label: const Text('Cao'),
                                    selected: provider.selectedPriority == 2,
                                    onSelected: (selected) => provider
                                        .filterByPriority(selected ? 2 : null),
                                  ),
                                ]
                                .map(
                                  (widget) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: widget,
                                  ),
                                )
                                .toList(),
                      ),
                    ),

                    const SizedBox(height: 4),

                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickCreatedDate,
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                            provider.selectedCreatedDate == null
                                ? 'Chọn ngày tạo'
                                : DateFormat('dd/MM/yyyy')
                                      .format(provider.selectedCreatedDate!),
                          ),
                        ),

                        if (provider.selectedCreatedDate != null)
                          IconButton(
                            tooltip: 'Bỏ lọc ngày',
                            onPressed: () => provider.filterByCreatedDate(null),
                            icon: const Icon(Icons.close),
                          ),

                        if (provider.hasActiveFilters)
                          TextButton.icon(
                            onPressed: () => _clearFilters(provider),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Xóa bộ lọc'),
                          ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    Text(
                      '${provider.notes.length} ghi chú',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 4),
              _buildContent(context, provider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, NoteProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Không thể tải ghi chú'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: provider.loadNotes,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    if (provider.notes.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.note_alt_outlined,
                size: 40,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 4),
              Text(
                provider.hasActiveFilters
                    ? 'Không tìm thấy ghi chú phù hợp'
                    : 'Chưa có ghi chú nào',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                provider.hasActiveFilters
                    ? 'Thử thay đổi bộ lọc'
                    : 'Nhấn dấu + để tạo ghi chú',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      primary: false,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        if (provider.pinnedNotes.isNotEmpty) ...[
          const Text(
            'Ghi chú đã ghim',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...provider.pinnedNotes.map(
            (note) => _buildNoteCard(context, provider, note),
          ),
        ],
        if (provider.unpinnedNotes.isNotEmpty) ...[
          const SizedBox(height: 4),
          const Text(
            'Ghi chú khác',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...provider.unpinnedNotes.map(
            (note) => _buildNoteCard(context, provider, note),
          ),
        ],
      ],
    );
  }
}
