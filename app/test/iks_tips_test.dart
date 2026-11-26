import 'package:flutter_test/flutter_test.dart';
import 'package:smart_agro/src/data/iks_tips.dart';
import 'package:smart_agro/src/data/plants.dart';
import 'package:smart_agro/src/data/reading.dart';
import 'package:smart_agro/src/data/risk.dart';
import 'package:smart_agro/src/ui/dashboard.dart';
import 'package:smart_agro/src/ui/plant_picker.dart';

import 'ai_screens_test.dart' show wrap, tall;

RiskAlert a(String id, String level) =>
    RiskAlert(id: id, level: level, nameEn: id, nameTa: id, adviceTa: '', inspectOnly: false);

final day = DateTime(2026, 11, 27);
const ok = Reading(t: 1, tempC: 29, humidityPct: 70, soilPct: 50, raining: false);

void main() {
  test('every disease rule has a traditional tip', () {
    for (final id in [
      'downy_mildew', 'botrytis', 'leaf_spot', 'powdery_mildew', 'root_rot', 'fusarium_wilt',
      'spider_mites_thrips', 'sap_suckers', 'heat_stress', 'cold_stress', 'underwatering', 'overwatering',
    ]) {
      expect(iksTipForRule(id), isNotNull, reason: id);
    }
    expect(iksTipForRule('nope'), isNull);
  });

  test('highest live risk picks the tip', () {
    final t = iksTipFor(now: day, latest: ok, alerts: [a('underwatering', 'medium'), a('downy_mildew', 'high')]);
    expect(t.why, 'downy_mildew');
    expect(t.en, contains('neem'));
  });

  test('low alerts are ignored; rain comes next', () {
    final t = iksTipFor(
      now: day,
      latest: const Reading(t: 1, raining: true),
      alerts: [a('heat_stress', 'low')],
    );
    expect(t.why, 'rain');
  });

  test('no risk -> Tamil month tip; stale data never drives advice', () {
    expect(iksTipFor(now: day, latest: ok, alerts: const []).why, 'month:Karthigai');
    final stale = iksTipFor(now: day, latest: ok, stale: true, alerts: [a('root_rot', 'high')]);
    expect(stale.why, 'month:Karthigai');
    expect(iksTipFor(now: day).why, 'month:Karthigai');
  });

  test('tips carry no numbers (no unsourced amounts)', () {
    for (final id in ['downy_mildew', 'sap_suckers', 'root_rot', 'fusarium_wilt', 'heat_stress', 'cold_stress', 'underwatering']) {
      final t = iksTipForRule(id)!;
      expect(RegExp(r'\d').hasMatch(t.en + t.ta), isFalse, reason: id);
    }
  });

  testWidgets('Home tip card shows the tip', (t) async {
    await t.pumpWidget(wrap(IksTipCard(tip: iksTipFor(now: day, latest: ok, alerts: [a('cold_stress', 'high')]))));
    expect(find.text('இன்றைய பாரம்பரிய அறிவுரை'), findsOneWidget);
    expect(find.textContaining('மார்கழிப் பனி'), findsOneWidget);
  });

  testWidgets('herb page shows traditional use + not-medical note', (t) async {
    tall(t);
    final aloe = gardenPlants.firstWhere((p) => p.id == 'kattralai');
    await t.pumpWidget(wrap(PlantNotConnected(plant: aloe)));
    await t.scrollUntilVisible(find.textContaining('மருத்துவ ஆலோசனை அல்ல'), 200);
    expect(find.text('பாரம்பரியப் பயன் (IKS)'), findsOneWidget);
    expect(find.textContaining('மருத்துவ ஆலோசனை அல்ல'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
