// break-ui regression test: every fixture, worst environments.
// Data enters through the repo boundary (FixtureRepo), never by editing widgets.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_agro/src/data/risk.dart';
import 'package:smart_agro/src/dev/fixtures.dart';
import 'package:smart_agro/src/ui/dashboard.dart';
import 'package:smart_agro/src/ui/shell.dart';
import 'package:smart_agro/src/ui/theme.dart';

const now = 1767268800;
final risk = RiskService(File('assets/disease_rules.json').readAsStringSync());

class Env {
  const Env(this.name, this.width, this.scale, this.lang, this.b);
  final String name;
  final double width;
  final double scale;
  final String lang;
  final Brightness b;
}

const envs = [
  Env('320dp 200% ta dark', 320, 2.0, 'ta', Brightness.dark),
  Env('320dp 200% en light', 320, 2.0, 'en', Brightness.light),
  Env('412dp 100% ta light', 412, 1.0, 'ta', Brightness.light),
];

Widget wrap(Widget child, Env e) => MaterialApp(
  theme: agroTheme(e.b),
  locale: Locale(e.lang),
  supportedLocales: const [Locale('ta'), Locale('en')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  builder: (context, w) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(e.scale)),
    child: w!,
  ),
  home: child,
);

void size(WidgetTester t, double w) {
  t.view.physicalSize = Size(w * 2, 6000 * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

/// All visible text, for reading the report.
String texts(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
    .where((s) => s.trim().isNotEmpty)
    .join(' | ');

Future<List<String>> errors(WidgetTester t) async {
  final out = <String>[];
  Object? e;
  while ((e = t.takeException()) != null) {
    out.add(e.toString().split('\n').first);
  }
  return out;
}

void main() {
  for (final e in envs) {
    for (final f in Fixture.values) {
      testWidgets('dashboard ${f.name} @ ${e.name}', (t) async {
        size(t, e.width);
        final repo = FixtureRepo(f, now);
        await t.pumpWidget(
          wrap(
            Scaffold(
              body: DashboardScreen(repo: repo, risk: risk, clock: () => now),
            ),
            e,
          ),
        );
        await t.pumpAndSettle();
        final errs = await errors(t);
        if (Platform.environment['BREAK_UI_DUMP'] == '1') {
          // ignore: avoid_print
          print('[${f.name} @ ${e.name}] ${texts(t)}');
        }
        expect(errs, isEmpty, reason: errs.join('\n'));
      });
    }

    testWidgets('shell tabs + more @ ${e.name}', (t) async {
      size(t, e.width);
      await t.pumpWidget(
        wrap(
          HomeShell(
            repo: FixtureRepo(Fixture.worst, now),
            risk: risk,
            tamil: e.lang == 'ta',
            onLanguage: (_) {},
            onSignOut: () {},
          ),
          e,
        ),
      );
      await t.pumpAndSettle();
      for (final i in [1, 2, 3, 4]) {
        await t.tap(find.byType(NavigationDestination).at(i));
        await t.pumpAndSettle();
      }
      final errs = await errors(t);
      expect(errs, isEmpty, reason: errs.join('\n'));
    });

    testWidgets('login @ ${e.name}', (t) async {
      size(t, e.width);
      await t.pumpWidget(wrap(const LoginScreen(), e));
      await t.pumpAndSettle();
      final errs = await errors(t);
      expect(errs, isEmpty, reason: errs.join('\n'));
    });
  }
}
