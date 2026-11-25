import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/ui/market_screen.dart';
import 'package:smart_agro/src/ui/pump_control.dart';

import 'ai_screens_test.dart' show FakePump, wrap;

void tall(WidgetTester t) {
  t.view.physicalSize = const Size(400 * 2, 900 * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('manual pump: pick 20 s, confirm sentence sheet -> request 20 s, board result shown', (
    t,
  ) async {
    tall(t);
    final pump = FakePump();
    final results = StreamController<String?>.broadcast();
    await t.pumpWidget(wrap(PumpControlCard(pump: pump, pumpResults: results.stream)));
    await t.tap(find.text('20 விநாடி'));
    await t.pump();
    await t.tap(find.text('தண்ணீர் விடு'));
    await t.pumpAndSettle();
    expect(find.textContaining('20 விநாடி தண்ணீர்'), findsOneWidget); // sentence sheet
    await t.tap(find.text('ஆம், இயக்கு'));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100)); // spinner: no pumpAndSettle (30 s timeout)
    }
    expect(pump.requests, [20]);
    results.add('started');
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('பலகை: தொடங்கியது'), findsOneWidget);
    await results.close();
  });

  testWidgets('manual pump: "No" sends nothing', (t) async {
    tall(t);
    final pump = FakePump();
    await t.pumpWidget(wrap(PumpControlCard(pump: pump, pumpResults: const Stream.empty())));
    await t.tap(find.text('தண்ணீர் விடு'));
    await t.pumpAndSettle();
    await t.tap(find.text('வேண்டாம்'));
    await t.pumpAndSettle();
    expect(pump.requests, isEmpty);
  });

  testWidgets('harvest plan: 3 quick taps on the heading reset it; 2 taps do not', (t) async {
    tall(t);
    await t.pumpWidget(wrap(MarketScreen(today: DateTime(2026, 11, 25))));
    final state = t.state(find.byType(MarketScreen)) as dynamic;
    state.planted = DateTime(2026, 9, 1);
    await t.pump();
    expect(state.planted, isNotNull);
    final heading = find.text('அறுவடை திட்டம்');
    await t.tap(heading);
    await t.tap(heading);
    await t.pump();
    expect(state.planted, isNotNull, reason: '2 taps: no reset');
    await t.tap(heading);
    await t.pump();
    expect(state.planted, isNull);
    expect(find.text('அறுவடை திட்டம் மீட்டமைக்கப்பட்டது'), findsOneWidget);
  });
}
