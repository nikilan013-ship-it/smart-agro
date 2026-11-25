import 'package:material_ui/material_ui.dart';

import '../ai/call_schedule.dart';
import '../strings.dart';
import 'theme.dart';

/// Settings: times when Jarvis should call. Add, change or delete any time.
/// Jarvis also adds times here when the owner says "call me today at 6 pm".
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key, required this.schedule, this.clock});
  final CallSchedule schedule;
  final DateTime Function()? clock; // tests

  DateTime get _now => clock?.call() ?? DateTime.now();

  Future<int?> _pick(BuildContext context, DateTime initial) async {
    final now = _now;
    final day = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (day == null || !context.mounted) return null;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (time == null || !context.mounted) return null;
    final t = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (!t.isAfter(_now)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context).schedPast)));
      return null;
    }
    return t.millisecondsSinceEpoch ~/ 1000;
  }

  String _label(BuildContext context, int t) {
    final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
    final n = _now;
    final today = DateTime(n.year, n.month, n.day);
    final day = DateTime(d.year, d.month, d.day).difference(today).inDays;
    final ta = S.of(context).ta;
    final dayText = switch (day) {
      0 => ta ? 'இன்று' : 'Today',
      1 => ta ? 'நாளை' : 'Tomorrow',
      _ => '${d.day}/${d.month}',
    };
    return '$dayText  ${hhmm(t)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.schedTitle)),
      body: ListenableBuilder(
        listenable: schedule,
        builder: (context, _) {
          final times = schedule.times;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton.icon(
                onPressed: () async {
                  final t = await _pick(context, _now.add(const Duration(hours: 1)));
                  if (t != null) await schedule.add(t);
                },
                icon: const Icon(Icons.add_alarm_outlined),
                label: Text(s.schedAdd),
              ),
              const SizedBox(height: 8),
              Text(s.schedNote, style: TextStyle(color: c.muted, fontSize: 12)),
              const SizedBox(height: 16),
              if (times.isEmpty)
                Text(s.schedEmpty, style: TextStyle(color: c.muted))
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final t in times)
                        ListTile(
                          leading: const Icon(Icons.call_outlined),
                          title: Text(
                            _label(context, t),
                            style: const TextStyle(
                              fontFeatures: [FontFeature.tabularFigures()],
                              fontSize: 18,
                            ),
                          ),
                          onTap: () async {
                            final n = await _pick(context, DateTime.fromMillisecondsSinceEpoch(t * 1000));
                            if (n != null) await schedule.change(t, n);
                          },
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: s.schedChange,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () async {
                                  final n = await _pick(
                                    context,
                                    DateTime.fromMillisecondsSinceEpoch(t * 1000),
                                  );
                                  if (n != null) await schedule.change(t, n);
                                },
                              ),
                              IconButton(
                                tooltip: s.schedDelete,
                                icon: Icon(Icons.delete_outline, color: c.bad),
                                onPressed: () => schedule.remove(t),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
