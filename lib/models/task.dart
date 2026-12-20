import 'package:hive/hive.dart';

class Task {
  Task({
    required this.id,
    required this.title,
    this.description = '',
    this.reminderAt,
    this.isCompleted = false,
    DateTime? createdAt,
    int? notificationId,
  })  : createdAt = createdAt ?? DateTime.now(),
        notificationId = notificationId ?? _generateNotificationId();

  final String id;
  final String title;
  final String description;
  final DateTime? reminderAt;
  final bool isCompleted;
  final DateTime createdAt;
  final int notificationId;

  static int _generateNotificationId() =>
      DateTime.now().microsecondsSinceEpoch % 2147483647;

  bool get hasReminder => reminderAt != null;

  bool get isOverdue =>
      !isCompleted &&
      reminderAt != null &&
      reminderAt!.isBefore(DateTime.now());

  Task copyWith({
    String? title,
    String? description,
    DateTime? reminderAt,
    bool clearReminder = false,
    bool? isCompleted,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      reminderAt: clearReminder ? null : (reminderAt ?? this.reminderAt),
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
      notificationId: notificationId,
    );
  }
}

class TaskAdapter extends TypeAdapter<Task> {
  @override
  final int typeId = 0;

  @override
  Task read(BinaryReader reader) {
    final id = reader.readString();
    final title = reader.readString();
    final description = reader.readString();
    final reminderMs = reader.readInt();
    final isCompleted = reader.readBool();
    final createdMs = reader.readInt();
    final notificationId = reader.readInt();
    return Task(
      id: id,
      title: title,
      description: description,
      reminderAt: reminderMs < 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(reminderMs),
      isCompleted: isCompleted,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs),
      notificationId: notificationId,
    );
  }

  @override
  void write(BinaryWriter writer, Task obj) {
    writer
      ..writeString(obj.id)
      ..writeString(obj.title)
      ..writeString(obj.description)
      ..writeInt(obj.reminderAt?.millisecondsSinceEpoch ?? -1)
      ..writeBool(obj.isCompleted)
      ..writeInt(obj.createdAt.millisecondsSinceEpoch)
      ..writeInt(obj.notificationId);
  }
}
