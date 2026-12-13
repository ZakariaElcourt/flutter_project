import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../widgets/studio_surface.dart';
import '../services/study_reminder_service.dart';

class StudyRemindersScreen extends StatefulWidget {
  const StudyRemindersScreen({super.key, required this.notificationsEnabled});

  final bool notificationsEnabled;

  @override
  State<StudyRemindersScreen> createState() => _StudyRemindersScreenState();
}

class _StudyRemindersScreenState extends State<StudyRemindersScreen> {
  final _service = StudyReminderService.instance;
  late Future<List<StudyReminder>> _reminders;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reminders = _service.pending();
  }

  Future<void> _add() async {
    final labels = context.l10n;
    final today = DateUtils.dateOnly(DateTime.now());
    setState(() => _busy = true);
    try {
      final day = await showDatePicker(
        context: context,
        firstDate: today,
        lastDate: DateTime(today.year + 1, today.month, today.day),
        initialDate: today,
      );
      if (day == null || !mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
          DateTime.now().add(const Duration(hours: 1)),
        ),
      );
      if (time == null || !mounted) return;
      final dateTime = DateTime(
        day.year,
        day.month,
        day.day,
        time.hour,
        time.minute,
      );
      final result = await _service.schedule(
        date: dateTime,
        title: labels.remindersTitle,
        body: labels.remindersNotification,
      );
      if (!mounted) return;
      switch (result) {
        case ReminderResult.scheduled:
          _refreshReminders();
        case ReminderResult.permissionDenied:
          _message(labels.remindersPermission);
        case ReminderResult.datePassed:
          _message(labels.remindersFutureDate);
        case ReminderResult.cancelled:
          break;
      }
    } catch (_) {
      if (mounted) _message(labels.remindersError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(int id) async {
    setState(() => _busy = true);
    try {
      await _service.cancel(id);
      if (mounted) _refreshReminders();
    } catch (_) {
      if (mounted) _message(context.l10n.remindersError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refreshReminders() {
    final reminders = _service.pending();
    setState(() {
      _reminders = reminders;
    });
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final labels = context.l10n;
    final dates = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(labels.remindersTitle)),
      body: FutureBuilder<List<StudyReminder>>(
        future: _reminders,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: _refreshReminders,
                child: Text(labels.commonRetry),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
            children: [
              if (!widget.notificationsEnabled || entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 40,
                    horizontal: 16,
                  ),
                  child: Column(
                    children: [
                      StudioIcon(
                        widget.notificationsEnabled
                            ? Icons.alarm_add_rounded
                            : Icons.notifications_off_outlined,
                        size: 62,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        widget.notificationsEnabled
                            ? labels.remindersEmpty
                            : labels.remindersDisabled,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsetsDirectional.only(
                        start: 14,
                        end: 6,
                        top: 6,
                        bottom: 6,
                      ),
                      leading: const StudioIcon(Icons.notifications_outlined),
                      title: Text(
                        labels.dateRangeReminder(
                          dates.formatMediumDate(entry.date),
                          dates.formatTimeOfDay(
                            TimeOfDay.fromDateTime(entry.date),
                          ),
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: labels.remindersCancel,
                        onPressed: _busy ? null : () => _cancel(entry.id),
                        icon: const Icon(Icons.notifications_off_outlined),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'study-reminders-fab',
        onPressed: _busy || !widget.notificationsEnabled ? null : _add,
        icon: const Icon(Icons.add_alarm),
        label: Text(labels.remindersAdd),
      ),
    );
  }
}
