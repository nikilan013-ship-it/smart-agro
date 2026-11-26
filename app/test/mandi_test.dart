import 'package:flutter_test/flutter_test.dart';
import 'package:smart_agro/src/data/mandi.dart';
import 'package:smart_agro/src/ui/market_screen.dart';

import 'ai_screens_test.dart' show wrap, tall;

final now = DateTime(2026, 11, 27, 9);
final at = DateTime(2026, 11, 27, 7).millisecondsSinceEpoch;

Map<String, Object?> doc({Object? rows, Object? atMs}) => {
  'at': atMs ?? at,
  'source': 'Agmarknet via data.gov.in',
  'rows': rows ??
      [
        {'commodity': 'Mint(Pudina)', 'market': 'Koyambedu', 'district': 'Chennai', 'modal': 2500, 'min': 2000, 'max': 3000, 'date': '27/11/2026'},
        {'commodity': 'Coriander(Leaves)', 'market': 'Madurai', 'modal': 4000, 'date': '27/11/2026'},
      ],
};

void main() {
  test('parse: good rows kept, bad rows dropped, nothing invented', () {
    final m = parseMandi(doc(rows: [
      {'commodity': 'Mint(Pudina)', 'market': 'Koyambedu', 'modal': 2500, 'date': '27/11/2026'},
      {'commodity': '', 'market': 'X', 'modal': 10, 'date': 'd'},
      {'commodity': 'A', 'market': 'X', 'modal': 'abc', 'date': 'd'},
      {'commodity': 'B', 'market': 'X', 'modal': -1, 'date': 'd'},
      'junk',
    ]))!;
    expect(m.rows.length, 1);
    expect(m.rows.first.perKg, 25);
    expect(parseMandi(null), isNull);
    expect(parseMandi({'at': 0, 'rows': []}), isNull);
    expect(parseMandi(doc(rows: const [])), isNull);
  });

  test('Firebase may return rows as a map; old prices are flagged', () {
    final m = parseMandi(doc(rows: {'0': {'commodity': 'Tomato', 'market': 'Salem', 'modal': 1200, 'date': '20/11/2026'}}))!;
    expect(m.rows.single.commodity, 'Tomato');
    expect(m.isOld(now), isFalse);
    expect(parseMandi(doc(atMs: DateTime(2026, 11, 20).millisecondsSinceEpoch))!.isOld(now), isTrue);
  });

  testWidgets('card shows rows per kg + quintal and the tulsi note', (t) async {
    tall(t);
    await t.pumpWidget(wrap(MandiCard(data: parseMandi(doc()), now: now)));
    expect(find.text('இன்றைய மண்டி விலை'), findsOneWidget);
    expect(find.text('Mint(Pudina)'), findsOneWidget);
    expect(find.text('₹25/kg'), findsOneWidget);
    expect(find.text('₹4000/குவிண்டால்'), findsOneWidget);
    expect(find.textContaining('துளசி அரசு மண்டிகளில்'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('no data yet -> honest message, no numbers', (t) async {
    await t.pumpWidget(wrap(MandiCard(data: null, now: now)));
    expect(find.textContaining('இன்னும் புதுப்பிக்கப்படவில்லை'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
  });
}
