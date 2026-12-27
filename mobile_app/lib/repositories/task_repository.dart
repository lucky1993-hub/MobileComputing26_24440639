
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/task.dart';
import 'package:uuid/uuid.dart';


class TaskRepository {
  final _uuid = const Uuid();

  Future<void> addTask({
    required String title,
    required String description,
    required String priority,
    required String dueDate,
  }) async {
    final db = await AppDatabase.instance.database;

    final task = Task(
      id: _uuid.v4(),
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
      updatedAt: DateTime.now().toIso8601String(),
      syncStatus: 'pending',
    );

    await db.insert(
      'tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await db.insert('sync_queue', {
      'task_id': task.id,
      'operation': 'CREATE',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Task>> getTasks() async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      'tasks',
      where: 'is_deleted = ?',
      whereArgs: [0],
      orderBy: 'updated_at DESC',
    );

    return result.map((e) => Task.fromMap(e)).toList();
  }

  Future<void> deleteTask(String id) async {
    final db = await AppDatabase.instance.database;

    await db.update(
      'tasks',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    await db.insert('sync_queue', {
      'task_id': id,
      'operation': 'DELETE',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> toggleTask(Task task) async {
    final db = await AppDatabase.instance.database;

    await db.update(
      'tasks',
      {
        'is_completed': task.isCompleted ? 0 : 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [task.id],
    );

    await db.insert('sync_queue', {
      'task_id': task.id,
      'operation': 'UPDATE',
      'created_at': DateTime.now().toIso8601String(),
    });
  }


Future<void> updateTask(Task task) async {
  final db = await AppDatabase.instance.database;

  await db.update(
    'tasks',
    task.copyWith(
      syncStatus: 'pending',
      updatedAt: DateTime.now().toIso8601String(),
    ).toMap(),
    where: 'id = ?',
    whereArgs: [task.id],
  );

  await db.insert('sync_queue', {
    'task_id': task.id,
    'operation': 'UPDATE',
    'created_at': DateTime.now().toIso8601String(),
   });
  }
}
