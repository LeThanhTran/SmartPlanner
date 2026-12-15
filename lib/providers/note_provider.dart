import 'package:firebase_auth/firebase_auth.dart';

import '../services/note_image_service.dart';

import 'session_change_notifier.dart';

import '../database/database_helper.dart';
import '../models/note.dart';
import '../models/category.dart';

class NoteProvider extends SessionChangeNotifier {
  final DatabaseHelper _db;

  NoteProvider({DatabaseHelper? database})
    : _db = database ?? DatabaseHelper.instance;

  List<Note> _notes = [];
  List<Category> _categories = [];

  String _searchQuery = '';
  int? _selectedCategoryId;
  int? _selectedPriority;
  DateTime? _selectedCreatedDate;

  int? get selectedPriority => _selectedPriority;

  DateTime? get selectedCreatedDate => _selectedCreatedDate;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _selectedPriority != null ||
      _selectedCreatedDate != null;

  bool isLoading = false;
  String? errorMessage;

  List<Category> get categories => List.unmodifiable(_categories);

  String get searchQuery => _searchQuery;

  int? get selectedCategoryId => _selectedCategoryId;

  List<Note> get notes {
    final query = _searchQuery.trim().toLowerCase();

    return _notes.where((note) {
      final matchesSearch =
          note.title.toLowerCase().contains(query) ||
          note.content.toLowerCase().contains(query);

      final matchesCategory =
          _selectedCategoryId == null || note.categoryId == _selectedCategoryId;

      final matchesPriority =
          _selectedPriority == null || note.priority == _selectedPriority;

      final createdDate = note.createdAt.toLocal();
      final selectedDate = _selectedCreatedDate;

      final matchesCreatedDate =
          selectedDate == null ||
          (createdDate.year == selectedDate.year &&
              createdDate.month == selectedDate.month &&
              createdDate.day == selectedDate.day);

      return matchesSearch &&
          matchesCategory &&
          matchesPriority &&
          matchesCreatedDate;
    }).toList();
  }

  List<Note> get pinnedNotes => notes.where((note) => note.isPinned).toList();

  List<Note> get unpinnedNotes =>
      notes.where((note) => !note.isPinned).toList();

  Future<void> loadNotes() async {
    if (isLoading || isDisposed) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final rows = await _db.getAll(
        'notes',
        orderBy: 'is_pinned DESC, updated_at DESC',
      );

      final categoryRows = await _db.getAll('categories', orderBy: 'id ASC');

      if (isDisposed) return;

      _notes = rows.map(Note.fromMap).toList();

      _categories = categoryRows.map(Category.fromMap).toList();
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void searchNotes(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void filterByCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void filterByPriority(int? priority) {
    _selectedPriority = priority;
    notifyListeners();
  }

  void filterByCreatedDate(DateTime? date) {
    _selectedCreatedDate = date;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedPriority = null;
    _selectedCreatedDate = null;
    notifyListeners();
  }

  Future<void> addNote(Note note) async {
    await _db.insert('notes', note.toMap());
    await loadNotes();
  }

  Future<void> _cleanupImage(String? path, String? uid) async {
    if (path == null || uid == null) return;

    try {
      if (FirebaseAuth.instance.currentUser?.uid != uid) return;

      final rows = await _db.getAll('notes');

      final referencedPaths = rows
          .map((row) => row['image_path'])
          .whereType<String>()
          .toSet();

      await NoteImageService.instance.deleteUnusedImage(
        path,
        uid: uid,
        referencedPaths: referencedPaths,
      );
    } catch (error) {
      // Cleanup failure must not undo a saved note.
      return;
    }
  }

  Future<void> updateNote(Note note) async {
    if (note.id == null) {
      throw ArgumentError('Note ID is required');
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    final oldRow = await _db.getById('notes', note.id!);
    final oldImagePath = oldRow?['image_path'] as String?;

    final values = note.toMap();
    values['updated_at'] = DateTime.now().toIso8601String();

    await _db.update('notes', note.id!, values);

    if (oldImagePath != note.imagePath) {
      await _cleanupImage(oldImagePath, uid);
    }

    await loadNotes();
  }

  Future<void> deleteNote(int id) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final oldRow = await _db.getById('notes', id);
    final oldImagePath = oldRow?['image_path'] as String?;

    await _db.delete('notes', id);

    await _cleanupImage(oldImagePath, uid);

    await loadNotes();
  }

  Future<void> togglePin(Note note) async {
    if (note.id == null) {
      throw ArgumentError('Note ID is required');
    }

    await _db.update('notes', note.id!, {
      'is_pinned': note.isPinned ? 0 : 1,
      'updated_at': DateTime.now().toIso8601String(),
    });

    await loadNotes();
  }

  Category? getCategoryById(int? id) {
    if (id == null) return null;

    for (final category in _categories) {
      if (category.id == id) {
        return category;
      }
    }

    return null;
  }
}
