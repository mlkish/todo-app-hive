import 'package:hive_flutter/hive_flutter.dart';

import '../models/task.dart';

class TaskRepository {
  static const String _boxName = 'tasks_box';

  late final Box<Task> _box;

  Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(TaskAdapter());
    }
    _box = await Hive.openBox<Task>(_boxName);
  }

  List<Task> getAll() => _box.values.toList();

  Future<void> put(Task task) => _box.put(task.id, task);

  Future<void> delete(String id) => _box.delete(id);
}
