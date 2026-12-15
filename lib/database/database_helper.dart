import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../services/session_log.dart';

class DatabaseHelper {
  DatabaseHelper._() : _databaseName = databaseName;

  DatabaseHelper.forUser(String uid)
    : _databaseName = 'smart_planner_${Uri.encodeComponent(uid)}.db' {
    if (uid.isEmpty) {
      throw ArgumentError('Firebase UID cannot be empty');
    }
  }

  static final DatabaseHelper instance = DatabaseHelper._();

  final String _databaseName;

  String get currentDatabaseName => _databaseName;

  Future<Database>? _opening;

  static const String databaseName = 'smart_planner.db';
  static const int databaseVersion = 3;

  Future<Database> get database async {
    final opening = _opening ??= _initDatabase();

    try {
      return await opening;
    } catch (_) {
      if (identical(_opening, opening)) {
        _opening = null;
      }
      rethrow;
    }
  }

  Future<Database> _initDatabase() async {
    final databasePath = await sessionStep('sqlite.path', getDatabasesPath);
    final path = join(databasePath, _databaseName);
    sessionLog('sqlite directory=$databasePath target=$databaseVersion');

    return openDatabase(
      path,
      version: databaseVersion,
      onConfigure: (db) async {
        await sessionStep(
          'sqlite.foreign_keys',
          () => db.execute('PRAGMA foreign_keys = ON'),
        );
      },
      onCreate: (db, v) =>
          sessionStep('sqlite.create v$v', () => _createDatabase(db, v)),
      onUpgrade: (db, from, to) => sessionStep(
        'sqlite.migrate $from->$to',
        () => _upgradeDatabase(db, from, to),
      ),
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute("""
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        color INTEGER NOT NULL
      )
    """);

    await db.execute("""
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL DEFAULT '',
        category_id INTEGER,
        is_pinned INTEGER NOT NULL DEFAULT 0
          CHECK (is_pinned IN (0, 1)),
        color INTEGER NOT NULL DEFAULT 4294967295,
        priority INTEGER NOT NULL DEFAULT 1
          CHECK (priority BETWEEN 0 AND 2),
        image_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id)
          REFERENCES categories(id)
          ON DELETE SET NULL
      )
    """);

    await db.execute("""
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        category_id INTEGER,
        priority INTEGER NOT NULL DEFAULT 1
          CHECK (priority BETWEEN 0 AND 3),
        due_date TEXT,
        status INTEGER NOT NULL DEFAULT 0
          CHECK (status BETWEEN 0 AND 2),
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id)
          REFERENCES categories(id)
          ON DELETE SET NULL
      )
    """);

    await db.execute("""
      CREATE TABLE schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        category_id INTEGER,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        location TEXT NOT NULL DEFAULT '',
        CHECK (end_time >= start_time),
        FOREIGN KEY (category_id)
          REFERENCES categories(id)
          ON DELETE SET NULL
      )
    """);

    await db.execute("""
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id INTEGER,
        schedule_id INTEGER,
        remind_at TEXT NOT NULL,
        is_enabled INTEGER NOT NULL DEFAULT 1
          CHECK (is_enabled IN (0, 1)),
        CHECK (
          (task_id IS NOT NULL AND schedule_id IS NULL)
          OR
          (task_id IS NULL AND schedule_id IS NOT NULL)
        ),
        FOREIGN KEY (task_id)
          REFERENCES tasks(id)
          ON DELETE CASCADE,
        FOREIGN KEY (schedule_id)
          REFERENCES schedules(id)
          ON DELETE CASCADE
      )
    """);

    await db.execute('CREATE INDEX idx_notes_category ON notes(category_id)');

    await db.execute('CREATE INDEX idx_tasks_category ON tasks(category_id)');

    await db.execute('CREATE INDEX idx_tasks_due_date ON tasks(due_date)');

    await db.execute('CREATE INDEX idx_tasks_status ON tasks(status)');

    await db.execute(
      'CREATE INDEX idx_schedules_category ON schedules(category_id)',
    );

    await db.execute(
      'CREATE INDEX idx_schedules_start_time ON schedules(start_time)',
    );

    await db.execute('CREATE INDEX idx_reminders_time ON reminders(remind_at)');

    await _seedCategories(db);
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE notes ADD COLUMN color INTEGER NOT NULL DEFAULT 4294967295',
      );

      await db.execute(
        'ALTER TABLE notes ADD COLUMN priority INTEGER NOT NULL DEFAULT 1 CHECK (priority BETWEEN 0 AND 2)',
      );

      await db.execute('ALTER TABLE notes ADD COLUMN image_path TEXT');
    }

    if (oldVersion < 2) {
      final names = {
        'Hoc tap': 'Học tập',
        'Cong viec': 'Công việc',
        'Ca nhan': 'Cá nhân',
        'Gia dinh': 'Gia đình',
        'Khac': 'Khác',
      };

      for (final entry in names.entries) {
        await db.update(
          'categories',
          {'name': entry.value},
          where: 'name = ?',
          whereArgs: [entry.key],
        );
      }
    }
  }

  Future<void> _seedCategories(Database db) async {
    final categories = [
      {'name': 'Học tập', 'color': 0xFF2563EB},
      {'name': 'Công việc', 'color': 0xFFF97316},
      {'name': 'Cá nhân', 'color': 0xFF22C55E},
      {'name': 'Gia đình', 'color': 0xFFEC4899},
      {'name': 'Khác', 'color': 0xFF64748B},
    ];

    for (final category in categories) {
      await db.insert('categories', category);
    }
  }

  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    final values = Map<String, dynamic>.from(data);
    values.remove('id');

    return db.insert(table, values);
  }

  Future<List<Map<String, dynamic>>> getAll(
    String table, {
    String? orderBy,
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;

    return db.query(
      table,
      orderBy: orderBy,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<Map<String, dynamic>?> getById(String table, int id) async {
    final db = await database;

    final result = await db.query(
      table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    return result.isEmpty ? null : result.first;
  }

  Future<int> update(String table, int id, Map<String, dynamic> data) async {
    final db = await database;
    final values = Map<String, dynamic>.from(data);
    values.remove('id');

    return db.update(table, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> delete(String table, int id) async {
    final db = await database;

    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final opening = _opening;

    if (opening == null) return;

    try {
      final db = await opening;
      await db.close();
    } finally {
      if (identical(_opening, opening)) {
        _opening = null;
      }
    }
  }
}
