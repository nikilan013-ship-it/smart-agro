// DEV ONLY (break-ui toggle): the app shell on fixture data, no Firebase.
// Start with:  flutter run --dart-define=FIXTURE=worst
// main.dart never builds this in release mode.
import 'package:material_ui/material_ui.dart';

import '../data/risk.dart';
import '../ui/shell.dart';
import '../ui/theme.dart';
import 'fixtures.dart';

class FixtureApp extends StatefulWidget {
  const FixtureApp({super.key, required this.risk, required this.initial});
  final RiskService risk;
  final Fixture initial;

  @override
  State<FixtureApp> createState() => _FixtureAppState();
}

class _FixtureAppState extends State<FixtureApp> {
  late Fixture _f = widget.initial;
  bool _tamil = true;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return MaterialApp(
      theme: agroTheme(Brightness.light),
      darkTheme: agroTheme(Brightness.dark),
      locale: Locale(_tamil ? 'ta' : 'en'),
      supportedLocales: const [Locale('ta'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      builder: (context, child) => Stack(
        children: [
          child!,
          // Plain chrome, bottom-centre, above the nav bar. Not part of the design.
          Positioned(
            left: 0,
            right: 0,
            bottom: 84,
            child: Center(
              child: Material(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final f in Fixture.values)
                        GestureDetector(
                          onTap: () => setState(() => _f = f),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: f == _f ? Colors.white : null,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              f.name,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      home: HomeShell(
        key: ValueKey(_f), // fresh data load per fixture, instant switch
        repo: FixtureRepo(_f, now),
        risk: widget.risk,
        tamil: _tamil,
        onLanguage: (v) => setState(() => _tamil = v),
        onSignOut: () {},
      ),
    );
  }
}
