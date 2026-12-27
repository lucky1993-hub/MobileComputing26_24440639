
import 'package:flutter/material.dart';

import '../models/task.dart';
import '../repositories/task_repository.dart';
import 'task_form_screen.dart';
import '../services/api_service.dart';
import 'dart:async';
import '../services/connectivity_service.dart';
import '../services/sync_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ConnectivityService _connectivityService = ConnectivityService();
  bool _isSyncing = false;
  final TaskRepository _repository = TaskRepository();
  final SyncService _syncService = SyncService();

  List<Task> _tasks = [];
  bool _loading = true;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _loadTasks();
    _connectivityService.startListening(onConnected: _syncAutomatically);
  }

  Future<void> _loadTasks() async {
    try {
      final tasks = await _repository.getTasks();

      if (!mounted) return;

      setState(() {
        _tasks = tasks;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to load tasks: $e')));
    }
  }

  Future<void> _openTaskForm({Task? task}) async {
    final result = await Navigator.push<Task>(
      context,
      MaterialPageRoute(builder: (_) => TaskFormScreen(task: task)),
    );

    if (result == null) return;

    try {
      if (task == null) {
        await _repository.addTask(
          title: result.title,
          description: result.description,
          priority: result.priority,
          dueDate: result.dueDate,
        );
      } else {
        await _repository.updateTask(result);
      }

      await _loadTasks();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            task == null
                ? 'Task created successfully'
                : 'Task updated successfully',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error saving task: $e')));
    }
  }

  Future<void> _toggleTask(Task task) async {
    try {
      await _repository.toggleTask(task);
      await _loadTasks();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error updating task: $e')));
    }
  }

  Future<void> _deleteTask(Task task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task?'),
        content: Text('Delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await _repository.deleteTask(task.id);
    await _loadTasks();
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final completed = _tasks.where((task) => task.isCompleted).length;

    final pending = _tasks.length - completed;

    final filteredTasks = _tasks.where((task) {
      if (_filter == 'Completed') return task.isCompleted;
      if (_filter == 'Pending') return !task.isCompleted;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Smart Task Manager',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        actions: [
          IconButton(
            onPressed: _syncNow,
            icon: const Icon(Icons.sync),
            tooltip: 'Synchronize pending tasks',
          ),

          // Check backend connection
          IconButton(
            onPressed: _checkBackend,
            icon: const Icon(Icons.cloud_outlined),
            tooltip: 'Check Backend Connection',
          ),

          // Refresh local tasks
          IconButton(
            onPressed: _loadTasks,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh tasks',
          ),
        ],
      ),

      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTasks,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Welcome back!',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Organize your day and stay productive.',
                    style: TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          'Total Tasks',
                          _tasks.length,
                          Icons.assignment,
                          Colors.indigo,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statCard(
                          'Pending',
                          pending,
                          Icons.pending_actions,
                          Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statCard(
                          'Completed',
                          completed,
                          Icons.task_alt,
                          Colors.green,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'My Tasks',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _openTaskForm(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Task'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 8,
                    children: ['All', 'Pending', 'Completed']
                        .map(
                          (filter) => ChoiceChip(
                            label: Text(filter),
                            selected: _filter == filter,
                            onSelected: (_) {
                              setState(() => _filter = filter);
                            },
                          ),
                        )
                        .toList(),
                  ),

                  const SizedBox(height: 16),

                  if (filteredTasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 50),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.task_alt,
                            size: 65,
                            color: Colors.indigo,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _tasks.isEmpty
                                ? 'No tasks yet!'
                                : 'No matching tasks',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Create a task to get started.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filteredTasks.map(_taskCard),
                ],
              ),
            ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTaskForm(),
        icon: const Icon(Icons.add),
        label: const Text('New Task'),
      ),
    );
  }

  Widget _statCard(String title, int count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(title, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  Widget _taskCard(Task task) {
    final color = _priorityColor(task.priority);

    final date = task.dueDate.isEmpty
        ? 'No deadline'
        : DateTime.parse(task.dueDate).toLocal().toString().split(' ').first;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),

        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (_) => _toggleTask(task),
        ),

        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: task.isCompleted
                ? TextDecoration.lineThrough
                : TextDecoration.none,
          ),
        ),

        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(task.description),
              ),

            const SizedBox(height: 8),

            Row(
              children: [
                Icon(Icons.flag, size: 15, color: color),
                const SizedBox(width: 4),
                Text(
                  task.priority,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.calendar_today, size: 13),
                const SizedBox(width: 4),
                Flexible(child: Text(date)),
              ],
            ),
          ],
        ),

        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              _openTaskForm(task: task);
            } else if (value == 'delete') {
              _deleteTask(task);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  Future<void> _syncNow() async {
    try {
      final result = await _syncService.syncPendingTasks();

      await _loadTasks();

      if (!mounted) return;

      final processed = result['processed'] as int;
      final failed = result['failed'] as int;

      String message;

      if (processed == 0 && failed == 0) {
        message = 'Nothing pending to synchronize.';
      } else {
        message =
            'Sync completed: $processed operations successful, '
            '$failed failed.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: failed == 0 ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Synchronization failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _checkBackend() async {
    try {
      final result = await ApiService().checkHealth();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backend connected! Database: ${result['database']}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backend connection failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  Future<void> _syncAutomatically() async {
    if (_isSyncing || !mounted) return;

    _isSyncing = true;

    try {
      final result = await _syncService.syncPendingTasks();

      if (!mounted) return;

      await _loadTasks();

      debugPrint(
        'Automatic sync: ${result['processed']} successful, '
            '${result['failed']} failed',
      );
    } catch (e) {
      debugPrint('Automatic sync failed: $e');
    } finally {
      _isSyncing = false;
    }
  }

  @override
  void dispose() {
    _connectivityService.dispose();
    super.dispose();
  }
}