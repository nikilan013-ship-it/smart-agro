import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/ai/call_schedule.dart';
import 'package:smart_agro/src/ai/call_watcher.dart';
import 'package:smart_agro/src/ai/jarvis.dart';
import 'package:smart_agro/src/ai/jarvis_tools.dart';
import 'package:smart_agro/src/ai/llm.dart';
import 'package:smart_agro/src/data/reading.dart';
import 'package:smart_agro/src/ui/schedule_screen.dart';

import 'ai_screens_test.dart' show FakeBackend, rulesDoc, wrap;

// 2026-11-25 10:00 local
final morning = DateTime(2026, 11, 25, 10).millisecondsSinceEpoch ~/ 1000;

JarvisData data(int now) =>
    JarvisData(now: now, latest: null, history: const [], alerts: const [], rulesDoc: rulesDoc);

void main() {
  group('schedule_call tool', () {
    test('"today 6 pm" -> today 18:00, side effect set', () {
      final tools = JarvisTools(data(morning));
      final r = tools.call('schedule_call', {'hour': 18, 'minute': 0, 'day': 'today'});
      expect(r['status'], 'scheduled');
      expect(r['time_24h'], '18:00');
      expect(r['hour_12'], 6);
      expect(r['am_pm'], 'pm');
      expect(tools.sideEffect?.callAt, localTime(morning, 18, 0));
    });
    test('tomorrow 7:30', () {
      final tools = JarvisTools(data(morning));
      tools.call('schedule_call', {'hour': 7, 'minute': 30, 'day': 'tomorrow'});
      expect(tools.sideEffect?.callAt, localTime(morning, 7, 30, dayOffset: 1));
    });
    test('a time already passed today is refused (no side effect)', () {
      final tools = JarvisTools(data(morning));
      final r = tools.call('schedule_call', {'hour': 8, 'day': 'today'});
      expect(r['status'], 'refused');
      expect(tools.sideEffect, isNull);
    });
    test('bad hour refused', () {
      final tools = JarvisTools(data(morning));
      expect(tools.call('schedule_call', {'hour': 25})['status'], 'refused');
      expect(tools.call('schedule_call', {})['status'], 'refused');
    });
    test('Jarvis reply carries the call time; numbers in the reply pass the guard', () async {
      final j = Jarvis(
        backend: FakeBackend([
          LlmTurn(
            calls: const [
              ToolCall('schedule_call', {'hour': 18, 'minute': 0, 'day': 'today'}),
            ],
          ),
          const LlmTurn(text: 'சரி, இன்று மாலை 6 மணிக்கு அழைக்கிறேன்.'),
        ]),
        snapshot: () async => data(morning),
      );
      final r = await j.ask('மூலிகை நண்பன், இன்று மாலை 6 மணிக்கு என்னை அழை');
      expect(r.online, isTrue);
      expect(r.callAt, localTime(morning, 18, 0));
    });
  });

  group('CallSchedule + watcher', () {
    test('add, change, remove, sorted', () async {
      final s = CallSchedule(persist: false);
      await s.add(300);
      await s.add(100);
      await s.add(100);
      expect(s.times, [100, 300]);
      await s.change(300, 200);
      expect(s.times, [100, 200]);
      await s.remove(100);
      expect(s.times, [200]);
    });
    test('due time rings a scheduled call once, with a report question', () async {
      final s = CallSchedule(persist: false);
      final at = localTime(morning, 18, 0);
      await s.add(at);
      var now = at - 60;
      final w = CallWatcher(
        latest: const Stream<Reading?>.empty(),
        snapshot: () async => data(now),
        now: () => now,
        firstCheck: const Duration(hours: 1),
        schedule: s,
      );
      final calls = <CallReason>[];
      w.calls.listen(calls.add);
      w.checkSchedule();
      await Future<void>.delayed(Duration.zero);
      expect(calls, isEmpty, reason: 'not yet');
      now = at + 10;
      w.checkSchedule();
      w.checkSchedule();
      await Future<void>.delayed(Duration.zero);
      expect(calls, hasLength(1));
      expect(calls.single.titleTa, contains('18:00'));
      expect(calls.single.askTa, isNotNull);
      expect(s.times, isEmpty);
      w.dispose();
    });
    test('due during a call -> rings right after the call ends', () async {
      final s = CallSchedule(persist: false);
      final at = localTime(morning, 18, 0);
      await s.add(at);
      final w = CallWatcher(
        latest: const Stream<Reading?>.empty(),
        snapshot: () async => data(at + 5),
        now: () => at + 5,
        firstCheck: const Duration(hours: 1),
        schedule: s,
      );
      final calls = <CallReason>[];
      w.calls.listen(calls.add);
      w.inCall = true;
      w.checkSchedule();
      await Future<void>.delayed(Duration.zero);
      expect(calls, isEmpty);
      w.inCall = false;
      w.checkSchedule();
      await Future<void>.delayed(Duration.zero);
      expect(calls, hasLength(1));
      w.dispose();
    });
    test('more than 2 hours late (phone was off) -> dropped, no call', () async {
      final s = CallSchedule(persist: false);
      await s.add(1000);
      expect(s.takeDue(1000 + 7201), isEmpty);
      expect(s.times, isEmpty);
    });
  });

  testWidgets('settings screen lists times; delete removes one', (t) async {
    t.view.physicalSize = const Size(800, 1800);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final s = CallSchedule(persist: false);
    final now = DateTime(2026, 11, 25, 10);
    await s.add(DateTime(2026, 11, 25, 18).millisecondsSinceEpoch ~/ 1000);
    await s.add(DateTime(2026, 11, 26, 7, 30).millisecondsSinceEpoch ~/ 1000);
    await t.pumpWidget(wrap(ScheduleScreen(schedule: s, clock: () => now)));
    expect(find.text('இன்று  18:00'), findsOneWidget);
    expect(find.text('நாளை  07:30'), findsOneWidget);
    await t.tap(find.byTooltip('நீக்கு').first);
    await t.pump();
    expect(find.text('இன்று  18:00'), findsNothing);
    expect(s.times, hasLength(1));
  });
}
