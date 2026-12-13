import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/watermark_job.dart';

class WatermarkRepository {
  static Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'watermarkforge.db'),
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE jobs (
          id           TEXT PRIMARY KEY,
          originalPath TEXT NOT NULL,
          outputPath   TEXT,
          fileType     INTEGER NOT NULL,
          createdAt    INTEGER NOT NULL,
          text         TEXT NOT NULL,
          fontSize     REAL NOT NULL,
          colorValue   INTEGER NOT NULL,
          opacity      REAL NOT NULL,
          rotation     REAL NOT NULL,
          position     INTEGER NOT NULL,
          tiled        INTEGER NOT NULL
        )
      '''),
    );
  }

  Future<List<WatermarkJob>> getAll() async {
    final rows = await (await db).query('jobs', orderBy: 'createdAt DESC');
    return rows.map(WatermarkJob.fromMap).toList();
  }

  Future<void> insert(WatermarkJob job) async {
    await (await db).insert('jobs', job.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> update(WatermarkJob job) async {
    await (await db).update('jobs', job.toMap(),
        where: 'id = ?', whereArgs: [job.id]);
  }

  Future<void> delete(String id) async {
    await (await db).delete('jobs', where: 'id = ?', whereArgs: [id]);
  }
}
