import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Owner-chosen times when Jarvis should call ("call me today at 6 pm").
/// Kept on the phone (shared_preferences) so they survive closing the app.
/// Times are UNIX seconds; past ones are dropped when due.
class CallSchedule extends ChangeNotifier {
  CallSchedule({this.persist = true});

  /// The one the app uses (tests make their own with persist: false).
  static final instance = CallSchedule();
  static const _key = 'jarvis_call_times';

  final bool persist;
  final List<int> _times = [];

  List<int> get times => List.unmodifiable(_times);

  Future<void> load() async {
    if (!persist) return;
    try {
      final p = await SharedPreferences.getInstance();
      _times
        ..clear()
        ..addAll((p.getStringList(_key) ?? const []).map(int.tryParse).whereType<int>())
        ..sort();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    notifyListeners();
    if (!persist) return;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_key, [for (final t in _times) '$t']);
    } catch (_) {}
  }

  Future<void> add(int t) async {
    if (_times.contains(t)) return;
    _times
      ..add(t)
      ..sort();
    await _save();
  }

  Future<void> change(int oldT, int newT) async {
    _times.remove(oldT);
    if (!_times.contains(newT)) _times.add(newT);
    _times.sort();
    await _save();
  }

  Future<void> remove(int t) async {
    _times.remove(t);
    await _save();
  }

  /// Times that are due now (removed from the list). A time more than
  /// 2 hours late (phone was off) is dropped silently, not called.
  List<int> takeDue(int now) {
    final due = [
      for (final t in _times)
        if (t <= now) t,
    ];
    if (due.isEmpty) return const [];
    _times.removeWhere((t) => t <= now);
    _save();
    return [
      for (final t in due)
        if (now - t <= 7200) t,
    ];
  }
}

/// Unix seconds for [hour]:[minute] local time, [dayOffset] days from [now].
int localTime(int now, int hour, int minute, {int dayOffset = 0}) {
  final d = DateTime.fromMillisecondsSinceEpoch(now * 1000);
  return DateTime(d.year, d.month, d.day + dayOffset, hour, minute).millisecondsSinceEpoch ~/ 1000;
}

String hhmm(int t) {
  final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
