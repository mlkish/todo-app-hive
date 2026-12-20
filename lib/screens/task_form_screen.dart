import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/task_controller.dart';
import '../models/task.dart';

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, required this.controller, this.task});

  final TaskController controller;
  final Task? task;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  DateTime? _reminderAt;
  bool _saving = false;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.task?.title ?? '');
    _descCtrl = TextEditingController(text: widget.task?.description ?? '');
    _reminderAt = widget.task?.reminderAt;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final initial = (_reminderAt != null && _reminderAt!.isAfter(now))
        ? _reminderAt!
        : now.add(const Duration(hours: 1));

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      helpText: 'Choose reminder date',
      cancelText: 'Cancel',
      confirmText: 'Next',
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      helpText: 'Choose reminder time',
      cancelText: 'Cancel',
      confirmText: 'Done',
    );
    if (time == null || !mounted) return;

    final picked =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!picked.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a future time')),
      );
      return;
    }
    setState(() => _reminderAt = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    var reminder = _reminderAt;
    var pastDropped = false;
    if (reminder != null &&
        !reminder.isAfter(DateTime.now()) &&
        reminder != widget.task?.reminderAt) {
      reminder = null;
      pastDropped = true;
    }

    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_isEdit) {
        await widget.controller.update(
          widget.task!,
          title: _titleCtrl.text,
          description: _descCtrl.text,
          reminderAt: reminder,
        );
      } else {
        await widget.controller.add(
          title: _titleCtrl.text,
          description: _descCtrl.text,
          reminderAt: reminder,
        );
      }
      navigator.pop();
      if (pastDropped) {
        messenger.showSnackBar(const SnackBar(
            content: Text('Saved without a reminder because the time passed')));
      } else if (widget.controller.notificationsBlocked && reminder != null) {
        messenger.showSnackBar(const SnackBar(
            content: Text(
                'Saved. Enable notifications in device settings to receive reminders.')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        messenger.showSnackBar(
            const SnackBar(content: Text('Could not save. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Task' : 'New Task')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _titleCtrl,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Task title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Title is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 4,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.alarm),
                title: Text(_reminderAt == null
                    ? 'Select date and time'
                    : DateFormat('EEE d MMM, h:mm a', 'en_US')
                        .format(_reminderAt!)),
                onTap: _pickDateTime,
                trailing: _reminderAt == null
                    ? null
                    : IconButton(
                        tooltip: 'Remove reminder',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _reminderAt = null),
                      ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Saving...' : 'Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
