
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/models/task.dart';

void main() {
  group('Task Model Tests', () {
    test('Task should correctly convert to and from Map', () {
      final originalTask = Task(
        id: 'task-001',
        title: 'Complete MCS4302 project',
        description: 'Develop the mobile application',
        priority: 'High',
        dueDate: '2026-12-25',
        isCompleted: false,
        updatedAt: DateTime.now().toIso8601String(),
        syncStatus: 'pending',
      );

      final taskMap = originalTask.toMap();
      final restoredTask = Task.fromMap(taskMap);

      expect(restoredTask.id, originalTask.id);
      expect(restoredTask.title, originalTask.title);
      expect(restoredTask.description, originalTask.description);
      expect(restoredTask.priority, originalTask.priority);
      expect(restoredTask.isCompleted, false);
      expect(restoredTask.syncStatus, 'pending');
    });
  });
}
