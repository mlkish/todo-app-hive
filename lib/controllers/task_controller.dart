import 'package:flutter/foundation.dart';

import '../models/task.dart';
import '../services/notification_service.dart';
import '../services/task_repository.dart';

class TaskController extends ChangeNotifier {
  TaskController(this._repo, this._notifications);

  final TaskRepository _repo;
  final NotificationService _notifications;

  List<Task> _tasks = [];
  bool notificationsBlocked = false;

  List<Task> get tasks => List.unmodifiable(_tasks);

  int get completedCount => _tasks.where((t) => t.isCompleted).length;

  void load() {
    _tasks = _repo.getAll();
    _sort();
    notifyListeners();
  }

  Future<void> restoreReminders() async {
    if (!await _notifications.areNotificationsEnabled()) return;
    for (final task in _tasks) {
      if (!task.isCompleted &&
          task.reminderAt != null &&
          task.reminderAt!.isAfter(DateTime.now())) {
        await _notifications.schedule(task, requestExact: false);
      }
    }
  }

  void _sort() {
    _tasks.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      final ar = a.reminderAt;
      final br = b.reminderAt;
      if (ar != null && br != null) return ar.compareTo(br);
      if (ar != null) return -1;
      if (br != null) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });
  }

  Future<void> _applyReminder(Task task) async {
    notificationsBlocked = false;
    if (task.reminderAt == null ||
        task.isCompleted ||
        !task.reminderAt!.isAfter(DateTime.now())) {
      await _notifications.cancel(task);
      return;
    }
    final enabled = await _notifications.areNotificationsEnabled() ||
        await _notifications.requestPermissions();
    if (!enabled) {
      notificationsBlocked = true;
      return;
    }
    notificationsBlocked = !await _notifications.schedule(task);
  }

  Future<void> add({
    required String title,
    String description = '',
    DateTime? reminderAt,
  }) {
    return _save(Task(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title.trim(),
      description: description.trim(),
      reminderAt: reminderAt,
    ));
  }

  Future<void> update(
    Task task, {
    required String title,
    String description = '',
    DateTime? reminderAt,
  }) {
    return _save(task.copyWith(
      title: title.trim(),
      description: description.trim(),
      reminderAt: reminderAt,
      clearReminder: reminderAt == null,
    ));
  }

  Future<void> toggleCompleted(Task task) =>
      _save(task.copyWith(isCompleted: !task.isCompleted));

  Future<void> delete(Task task) async {
    await _notifications.cancel(task);
    await _repo.delete(task.id);
    _tasks.removeWhere((t) => t.id == task.id);
    notifyListeners();
  }

  Future<void> _save(Task task) async {
    await _repo.put(task);
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index < 0) {
      _tasks.add(task);
    } else {
      _tasks[index] = task;
    }
    _sort();
    notifyListeners();
    await _applyReminder(task);
    notifyListeners();
  }
}
