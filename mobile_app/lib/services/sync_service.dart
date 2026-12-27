import '../database/app_database.dart';
import '../models/task.dart';
import 'api_service.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';

class SyncService {
  final ApiService _apiService;

  SyncService({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  Future<Map<String, dynamic>> syncPendingTasks() async {
    final syncTimer = Stopwatch()..start();
    // Check whether the backend is reachable.
    await _apiService.checkHealth();

    final db = await AppDatabase.instance.database;

    final errors = <String>[];
    int processed = 0;

// Resolve remote changes BEFORE uploading pending local changes.
    try {
      await syncRemoteTasks();
    } catch (e) {
      errors.add('Remote conflict check failed: $e');
    }

    // Read pending operations in the order they were created.
    final queueItems = await db.query(
      'sync_queue',
      orderBy: 'id ASC',
    );

    final blockedTaskIds = <String>{};

    for (final item in queueItems) {
      final taskId = item['task_id'] as String;
      final queueId = item['id'];
      final operation =
      (item['operation'] as String).toUpperCase();

      // Do not process later operations for a task
      // if an earlier operation failed.
      if (blockedTaskIds.contains(taskId)) {
        continue;
      }

      try {
        final taskRows = await db.query(
          'tasks',
          where: 'id = ?',
          whereArgs: [taskId],
          limit: 1,
        );

        // Remove orphaned queue entries.
        if (taskRows.isEmpty) {
          await db.delete(
            'sync_queue',
            where: 'id = ?',
            whereArgs: [queueId],
          );
          continue;
        }

        final task = Task.fromMap(
          Map<String, dynamic>.from(taskRows.first),
        );

        final payload = _toApiPayload(task);

        if (operation == 'CREATE') {
          await _apiService.createTask(payload);
        } else if (operation == 'UPDATE') {
          payload.remove('id');
          payload.remove('updated_at');

          await _apiService.updateTask(taskId, payload);
        } else if (operation == 'DELETE') {
          await _apiService.deleteTask(taskId);
        } else {
          throw Exception('Unknown operation: $operation');
        }

        // Remove the successfully processed queue entry.
        await db.delete(
          'sync_queue',
          where: 'id = ?',
          whereArgs: [queueId],
        );

        // Mark the task as synced only when no operations remain.
        final remaining = await db.query(
          'sync_queue',
          columns: ['id'],
          where: 'task_id = ?',
          whereArgs: [taskId],
          limit: 1,
        );

        if (remaining.isEmpty) {
          await db.update(
            'tasks',
            {'sync_status': 'synced'},
            where: 'id = ?',
            whereArgs: [taskId],
          );
        }

        processed++;
      } catch (e) {
        final retryCount =
            ((item['retry_count'] as int?) ?? 0) + 1;

        await db.update(
          'sync_queue',
          {'retry_count': retryCount},
          where: 'id = ?',
          whereArgs: [queueId],
        );

        blockedTaskIds.add(taskId);
        errors.add('$taskId ($operation): $e');
      }
    }

    int downloaded = 0;

    try {
      downloaded = await syncRemoteTasks();
    } catch (e) {
      errors.add('Remote download failed: $e');
    }

    syncTimer.stop();

    final durationSeconds =
        syncTimer.elapsedMicroseconds / 1000000.0;

    debugPrint(
      'SYNC_DURATION_SECONDS: ${durationSeconds.toStringAsFixed(3)}',
    );

    return {
      'processed': processed,
      'downloaded': downloaded,
      'failed': errors.length,
      'errors': errors,
      'duration_seconds': durationSeconds,
    };
  }

  Future<int> syncRemoteTasks() async {
    await _apiService.checkHealth();

    final remoteTasks = await _apiService.getTasks();
    final db = await AppDatabase.instance.database;

    int downloaded = 0;

    for (final remote in remoteTasks) {
      final task = Map<String, dynamic>.from(remote as Map);
      final taskId = task['id'].toString();

      final existing = await db.query(
        'tasks',
        where: 'id = ?',
        whereArgs: [taskId],
        limit: 1,
      );

      final pending = await db.query(
        'sync_queue',
        where: 'task_id = ?',
        whereArgs: [taskId],
      );

      final hasPendingDelete = pending.any(
            (item) =>
        (item['operation'] as String).toUpperCase() == 'DELETE',
      );

      // Never cancel a locally requested deletion.
      if (hasPendingDelete) continue;

      final remoteTime = DateTime.tryParse(
        task['updated_at']?.toString() ?? '',
      );

      if (remoteTime == null) continue;

      if (existing.isNotEmpty) {
        final local = existing.first;

        final localTime = DateTime.tryParse(
          local['updated_at']?.toString() ?? '',
        );

        if (localTime == null) continue;

        final hasPendingChanges = pending.isNotEmpty;

        // Local wins when timestamps are equal.
        if (hasPendingChanges &&
            !remoteTime.isAfter(localTime)) {
          continue;
        }

        // Keep newer local data when no pending changes exist.
        if (!hasPendingChanges &&
            !remoteTime.isAfter(localTime)) {
          continue;
        }

        // Remote is newer: discard superseded pending operations.
        if (hasPendingChanges) {
          await db.delete(
            'sync_queue',
            where: 'task_id = ?',
            whereArgs: [taskId],
          );
        }
      }

      final localTask = {
        'id': taskId,
        'title': task['title'] ?? '',
        'description': task['description'] ?? '',
        'priority': task['priority'] ?? 'Medium',
        'due_date': task['due_date'] ?? '',
        'is_completed': task['is_completed'] == true ? 1 : 0,
        'updated_at': task['updated_at'],
        'sync_status': 'synced',
        'is_deleted': task['is_deleted'] == true ? 1 : 0,
      };

      await db.insert(
        'tasks',
        localTask,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      downloaded++;
    }

    return downloaded;
  }

  Map<String, dynamic> _toApiPayload(Task task) {
    return {
      'id': task.id,
      'title': task.title,
      'description': task.description,
      'priority': task.priority,
      'due_date': task.dueDate,
      'is_completed': task.isCompleted,
      'updated_at': task.updatedAt,
      'is_deleted': task.isDeleted,
    };
  }
}