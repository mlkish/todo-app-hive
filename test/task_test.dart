import 'package:flutter_test/flutter_test.dart';
import 'package:todo_app/models/task.dart';

void main() {
  test('copy preserves identity and can clear a reminder', () {
    final task = Task(id: '1', title: 'Task', reminderAt: DateTime(2030));
    final updated = task.copyWith(isCompleted: true, clearReminder: true);
    expect(updated.id, task.id);
    expect(updated.notificationId, task.notificationId);
    expect(updated.isCompleted, isTrue);
    expect(updated.reminderAt, isNull);
  });
}
