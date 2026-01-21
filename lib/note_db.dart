import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NoteDb {
  NoteDb._();
  static final NoteDb instance = NoteDb._();

  static const _dbName = 'notes.db';
  static const _dbVersion = 1;
  static const table = 'notes';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(path, version: _dbVersion, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        deadline TEXT,
        userId TEXT
      )
    ''');
  }

  // CRUD operations
  Future<int> insert(Map<String, dynamic> row) async {
    final db = await database;
    return await db.insert(table, row);
  }

  Future<List<Map<String, dynamic>>> queryAll() async {
    final db = await database;
    final user = FirebaseAuth.instance.currentUser;
    return await db.query(
      table,
      where: 'userId = ?',
      whereArgs: [user?.uid ?? ''],
      orderBy: 'createdAt DESC',
    );
  }

  Future<int> update(Map<String, dynamic> row) async {
    final db = await database;
    final id = row['id'] as int;
    final user = FirebaseAuth.instance.currentUser;

    // Hapus 'id' dari row karena SQLite tidak perlu update kolom id
    final updateRow = Map<String, dynamic>.from(row);
    updateRow.remove('id');

    return await db.update(
      table,
      updateRow,
      where: 'id = ? AND userId = ?',
      whereArgs: [id, user?.uid ?? ''],
    );
  }

  Future<int> delete(int id) async {
    final db = await database;
    final user = FirebaseAuth.instance.currentUser;
    return await db.delete(
      table,
      where: 'id = ? AND userId = ?',
      whereArgs: [id, user?.uid ?? ''],
    );
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
