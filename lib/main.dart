import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'controllers/task_controller.dart';
import 'screens/tasks_screen.dart';
import 'services/notification_service.dart';
import 'services/task_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('en_US');

  final repo = TaskRepository();
  await repo.init();
  final notifications = NotificationService.instance;
  await notifications.init();
  await notifications.requestPermissions();

  final controller = TaskController(repo, notifications)..load();
  runApp(TodoApp(controller: controller));
  await controller.restoreReminders();
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key, required this.controller});

  final TaskController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Tasks',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: TasksScreen(controller: controller),
    );
  }
}
