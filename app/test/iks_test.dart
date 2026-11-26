import 'package:flutter_test/flutter_test.dart';
import 'package:smart_agro/src/ai/jarvis_tools.dart';
import 'package:smart_agro/src/ui/iks_screen.dart';

import 'ai_screens_test.dart' show wrap, tall;

void main() {
  test('Tamil month: today is Karthigai, edges are right', () {
    String m(int y, int mo, int d) => tamilMonths[tamilMonthIndex(DateTime(y, mo, d))].en;
    expect(m(2026, 11, 26), 'Karthigai');
    expect(m(2026, 1, 13), 'Margazhi');
    expect(m(2026, 1, 14), 'Thai');
    expect(m(2026, 4, 13), 'Panguni');
    expect(m(2026, 4, 14), 'Chithirai');
    expect(m(2026, 7, 17), 'Aadi');
    expect(m(2026, 12, 31), 'Margazhi');
  });

  testWidgets('calendar shows this month, expands to all 12', (t) async {
    tall(t);
    await t.pumpWidget(wrap(IksScreen(now: DateTime(2026, 11, 26))));
    expect(find.text('கார்த்திகை'), findsOneWidget);
    expect(find.text('இந்த மாதம்'), findsOneWidget);
    expect(find.text('தை'), findsNothing);
    await t.tap(find.text('12 மாதங்களையும் காட்டு'));
    await t.pump();
    expect(find.text('தை'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('Aadi pattam: 17 July to 16 August only', () {
    expect(isAadi(DateTime(2026, 7, 16)), isFalse);
    expect(isAadi(DateTime(2026, 7, 17)), isTrue);
    expect(isAadi(DateTime(2026, 8, 16)), isTrue);
    expect(isAadi(DateTime(2026, 8, 17)), isFalse);
    expect(isAadi(DateTime(2026, 11, 27)), isFalse);
  });

  testWidgets('IKS screen shows practices, herbs, sayings and the safety notes', (t) async {
    tall(t);
    await t.pumpWidget(wrap(IksScreen(now: DateTime(2026, 7, 20))));
    expect(find.text('பஞ்சகவ்யா'), findsOneWidget);
    expect(find.textContaining('ஆடிப் பட்டம்'), findsWidgets);
    await t.scrollUntilVisible(find.textContaining('மருத்துவ ஆலோசனை அல்ல'), 300);
    expect(find.textContaining('மருத்துவ ஆலோசனை அல்ல'), findsOneWidget);
    await t.scrollUntilVisible(find.text('நீரின்றி அமையாது உலகு'), 300);
    expect(find.text('நீரின்றி அமையாது உலகு'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('Jarvis care guide carries IKS knowledge without recipe numbers', () {
    final iks = '${JarvisTools.careGuide['traditional_practices']}';
    expect(iks, contains('Panchagavya'));
    expect(RegExp(r'\d').hasMatch(iks), isFalse);
    expect('${JarvisTools.careGuide['traditional_herbal_use']}', contains('not medical advice'));
  });
}
