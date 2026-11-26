import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/iks_tips.dart';
import '../data/reading.dart';
import '../data/risk.dart';
import '../data/sensor_repo.dart';
import '../data/stats.dart';
import '../strings.dart';
import 'history_chart.dart';
import 'iks_screen.dart';
import 'theme.dart';

int _nowSec() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

/// Loads data and keeps it fresh. All drawing is in [DashboardView].
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.repo,
    required this.risk,
    this.clock = _nowSec,
    this.pumpControl,
    this.forecast,
  });

  final Widget? pumpControl; // manual pump card (owner request)
  final Widget? forecast; // weather card
  final SensorRepo repo;
  final RiskService risk;
  final int Function() clock;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Reading? _latest;
  String? _pump;
  List<Reading>? _h72; // 72 h: risks + 24 h graph
  List<Reading>? _h7d; // loaded only when the owner picks 7 days
  String? _error;
  Metric _metric = Metric.temp;
  bool _week = false;
  late int _now = widget.clock();
  List<RiskAlert>? _alerts; // cached: recomputed only when data or time changes
  final _subs = <StreamSubscription<Object?>>[];
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _subs.add(
      widget.repo.latest().listen(
        (r) => setState(() {
          _latest = r;
          _assess();
        }),
        onError: _onError,
      ),
    );
    _subs.add(widget.repo.pumpResult().listen((p) => setState(() => _pump = p), onError: (_) {}));
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      setState(() {
        _now = widget.clock();
        _assess();
      });
    });
    _reload();
  }

  void _onError(Object e) {
    if (!mounted) return;
    final denied = e is FirebaseException && e.code.contains('permission');
    setState(() => _error = denied ? 'notMember' : 'loadFailed');
  }

  Future<void> _reload() async {
    final now = widget.clock();
    try {
      final h72 = await widget.repo.history(now - 72 * 3600);
      final h7d = _week ? await widget.repo.history(now - 7 * 86400) : null;
      if (!mounted) return;
      setState(() {
        _now = now;
        _h72 = h72;
        _h7d = h7d;
        _error = null;
        _assess();
      });
    } catch (e) {
      _onError(e);
    }
  }

  /// Risk check over the last 72 h. Skipped while the board has never sent
  /// anything (a brand-new board is "waiting", not a "sensor problem").
  void _assess() {
    final h = _h72;
    _alerts = h == null ? null : (h.isEmpty && _latest == null ? const [] : widget.risk.assess(h, _now));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h72 = _h72;
    return RefreshIndicator(
      onRefresh: _reload,
      child: DashboardView(
        now: _now,
        latest: _latest,
        pumpResult: _pump,
        alerts: _alerts,
        history: _week ? _h7d : h72,
        metric: _metric,
        week: _week,
        error: _error,
        pumpControl: widget.pumpControl,
        forecast: widget.forecast,
        onMetric: (m) => setState(() => _metric = m),
        onWeek: (w) {
          setState(() => _week = w);
          if (w && _h7d == null) _reload();
        },
      ),
    );
  }
}

/// Pure drawing of the dashboard (easy to test with fake data).
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.now,
    required this.latest,
    required this.pumpResult,
    required this.alerts,
    required this.history,
    required this.metric,
    required this.week,
    required this.error,
    required this.onMetric,
    this.forecast,
    this.pumpControl,
    required this.onWeek,
  });

  final int now;
  final Reading? latest;
  final String? pumpResult;
  final List<RiskAlert>? alerts; // null = still loading
  final List<Reading>? history; // null = still loading
  final Metric metric;
  final bool week;
  final String? error; // 'notMember' | 'loadFailed'
  final ValueChanged<Metric> onMetric;
  final ValueChanged<bool> onWeek;
  final Widget? pumpControl;
  final Widget? forecast;

  static String num1(double? v) => v == null ? '--' : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    const pad = EdgeInsets.symmetric(horizontal: 16);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _Band(now: now, latest: latest, alerts: alerts),
        if (error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _Notice(
              text: error == 'notMember' ? s.notMember : s.loadFailed,
              color: c.bad,
              icon: Icons.error_outline,
            ),
          ),
        const SizedBox(height: 20),
        Padding(
          padding: pad,
          child: _Panel(
            latest: latest,
            pumpResult: pumpResult,
            stale: latest != null && freshness(latest, now) == Freshness.stale,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: pad,
          child: IksTipCard(
            tip: iksTipFor(
              now: DateTime.fromMillisecondsSinceEpoch(now * 1000),
              latest: latest,
              stale: latest != null && freshness(latest, now) == Freshness.stale,
              alerts: alerts,
            ),
          ),
        ),
        if (pumpControl != null) ...[const SizedBox(height: 12), Padding(padding: pad, child: pumpControl)],
        if (forecast != null) ...[const SizedBox(height: 12), Padding(padding: pad, child: forecast)],
        const SizedBox(height: 28),
        Padding(padding: pad, child: _SectionTitle(s.risks)),
        Padding(
          padding: pad,
          child: _Risks(alerts: alerts, noData: latest == null),
        ),
        const SizedBox(height: 28),
        Padding(padding: pad, child: _SectionTitle(s.history)),
        Padding(
          padding: pad,
          child: _HistoryCard(
            now: now,
            history: history,
            metric: metric,
            week: week,
            onMetric: onMetric,
            onWeek: onWeek,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500)),
  );
}

/// The one bold element: deep-leaf band with a kolam lattice, and the
/// plant's state written as a plain sentence.
class _Band extends StatelessWidget {
  const _Band({required this.now, required this.latest, required this.alerts});
  final int now;
  final Reading? latest;
  final List<RiskAlert>? alerts;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final r = latest;
    final (String status, IconData icon) = switch (r) {
      null => (s.waiting, Icons.hourglass_top_outlined),
      _ => switch (freshness(r, now)) {
        Freshness.fresh => (s.live(((now - r.t!) / 60).floor()), Icons.sensors_outlined),
        Freshness.stale => (s.stale(now - r.t!), Icons.sensors_off_outlined),
        Freshness.unknown => (s.unknownTime, Icons.schedule_outlined),
      },
    };
    final stale = r != null && freshness(r, now) == Freshness.stale;
    const alarm = Color(0xFFFFB4AB);
    final list = alerts;
    final headline = list == null
        ? s.checking
        : r == null && list.isEmpty
        ? s.noDataYet
        : list.isEmpty
        ? s.plantSafe
        : s.riskCount(list.length);

    return Container(
      color: c.band,
      child: CustomPaint(
        painter: KolamPainter(c.bandInk.withValues(alpha: 0.13)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.plant,
                style: TextStyle(
                  color: c.bandInk.withValues(alpha: 0.85),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                headline,
                style: TextStyle(color: c.bandInk, fontSize: 26, height: 1.25, fontWeight: FontWeight.w500),
              ),
              // No reading yet: the headline already says "waiting".
              if (r != null) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(icon, size: 18, color: stale ? alarm : c.turmeric),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        status,
                        style: TextStyle(
                          color: stale ? alarm : c.bandInk.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Instrument panel: four readings in one surface, divided by hairlines,
/// with the pump as the bottom row.
class _Panel extends StatelessWidget {
  const _Panel({required this.latest, required this.pumpResult, required this.stale});
  final Reading? latest;
  final String? pumpResult;

  /// Board silent: values are old, so they are dimmed and the pump state is
  /// shown as unknown (a 3-day-old "ON" must not look live).
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final r = latest;
    final v = VerticalDivider(width: 1, color: c.line);
    final h = Divider(color: c.line);
    const num1 = DashboardView.num1;
    final pumpOn = stale ? null : r?.pumpOn;
    final pumpColor = pumpOn == true ? c.good : c.muted;
    final readings = [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Reading(Icons.thermostat_outlined, s.temperature, num1(r?.tempC), '°C', c.temp),
            v,
            _Reading(Icons.water_drop_outlined, s.humidity, num1(r?.humidityPct), '%', c.humidity),
          ],
        ),
      ),
      h,
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Reading(Icons.grass_outlined, s.soil, num1(r?.soilPct), '%', c.soil),
            v,
            _Reading(
              Icons.umbrella_outlined,
              s.rain,
              r?.raining == null ? '--' : (r!.raining! ? s.raining : s.notRaining),
              '',
              c.rain,
              word: true,
            ),
          ],
        ),
      ),
    ];
    return Card(
      child: Column(
        children: [
          if (stale)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Icon(Icons.history_outlined, size: 16, color: c.warn),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(s.lastKnown, style: TextStyle(color: c.warn, fontSize: 13)),
                  ),
                ],
              ),
            ),
          Opacity(
            opacity: stale ? 0.55 : 1,
            child: Column(children: readings),
          ),
          h,
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                Icon(Icons.water_outlined, size: 18, color: c.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.pump, style: const TextStyle(fontWeight: FontWeight.w500)),
                      if (pumpResult != null)
                        Text(
                          s.lastPump(s.pumpResultText(pumpResult!)),
                          style: TextStyle(color: c.muted, fontSize: 13),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Flexible + scaleDown: never pushes the row off-screen at
                // large font sizes (break-ui #1).
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _Chip(text: pumpOn == null ? '--' : (pumpOn ? s.on : s.off), color: pumpColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Reading extends StatelessWidget {
  const _Reading(this.icon, this.label, this.value, this.unit, this.color, {this.word = false});
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color color;
  final bool word; // a word ("Raining") instead of a number

  @override
  Widget build(BuildContext context) {
    final c = AgroColors.of(context);
    final ink = Theme.of(context).colorScheme.onSurface;
    return Expanded(
      child: Semantics(
        label: '$label $value $unit',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: c.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.muted, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        color: ink,
                        fontSize: word ? 22 : 36,
                        fontWeight: word ? FontWeight.w500 : FontWeight.w300,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        height: 1.1,
                      ),
                    ),
                    if (unit.isNotEmpty && value != '--') ...[
                      const SizedBox(width: 4),
                      Text(unit, style: TextStyle(color: c.muted, fontSize: 16)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.color});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Text(text, style: const TextStyle(fontWeight: FontWeight.w500)),
    ],
  );
}

class _Risks extends StatelessWidget {
  const _Risks({required this.alerts, required this.noData});
  final List<RiskAlert>? alerts;
  final bool noData; // the board has never sent a reading

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final list = alerts;
    final note = Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(s.riskNote, style: TextStyle(color: c.muted, fontSize: 13)),
    );
    if (list == null) return const LinearProgressIndicator();
    if (list.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                noData ? Icons.hourglass_top_outlined : Icons.check_circle_outline,
                color: noData ? c.muted : c.good,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(noData ? s.noDataYet : s.noRisk)),
            ],
          ),
          note,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final a in list) ...[_RiskCard(alert: a), const SizedBox(height: 8)],
        note,
      ],
    );
  }
}

class _RiskCard extends StatelessWidget {
  const _RiskCard({required this.alert});
  final RiskAlert alert;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final a = alert;
    final color = switch (a.level) {
      'high' => c.bad,
      'medium' => c.warn,
      _ => c.muted,
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Wrap: at large font sizes the level chip moves under
                    // the name instead of pushing off-screen (break-ui #2).
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          s.ta ? a.nameTa : a.nameEn,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                        _Chip(text: s.level(a.level), color: color),
                      ],
                    ),
                    if (a.adviceTa.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(a.adviceTa, style: const TextStyle(height: 1.45)),
                    ],
                    if (a.inspectOnly) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.search_outlined, size: 16, color: c.muted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(s.inspect, style: TextStyle(color: c.muted)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.now,
    required this.history,
    required this.metric,
    required this.week,
    required this.onMetric,
    required this.onWeek,
  });
  final int now;
  final List<Reading>? history;
  final Metric metric;
  final bool week;
  final ValueChanged<Metric> onMetric;
  final ValueChanged<bool> onWeek;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final from = now - (week ? 7 * 86400 : 86400);
    final h = history;
    final sum = h == null ? null : summarize(h, metric, fromSec: from, toSec: now);
    final unit = metric == Metric.temp ? ' °C' : ' %';
    String f(double v) => '${v.toStringAsFixed(1)}$unit';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (m, label) in [
                  (Metric.temp, s.temperature),
                  (Metric.humidity, s.humidity),
                  (Metric.soil, s.soil),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: metric == m,
                    showCheckmark: false,
                    onSelected: (_) => onMetric(m),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: Text(s.h24)),
                ButtonSegment(value: true, label: Text(s.d7)),
              ],
              selected: {week},
              onSelectionChanged: (v) => onWeek(v.first),
            ),
            const SizedBox(height: 16),
            if (h == null)
              const LinearProgressIndicator()
            else if (sum == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  s.noHistory,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.muted),
                ),
              )
            else ...[
              HistoryChart(readings: h, metric: metric, fromSec: from, toSec: now),
              const SizedBox(height: 16),
              Row(
                children: [
                  _MiniStat(s.minL, f(sum.min)),
                  _MiniStat(s.avgL, f(sum.avg)),
                  _MiniStat(s.maxL, f(sum.max)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                s.rainHours(rainHours(h, fromSec: from, toSec: now).toStringAsFixed(1)),
                style: TextStyle(color: c.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: AgroColors.of(context).muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.color, required this.icon});
  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.5)),
    ),
    child: Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

/// Home: today's traditional (IKS) tip, matched to the live risk and the
/// Tamil month. Tap opens the Traditional knowledge screen.
class IksTipCard extends StatelessWidget {
  const IksTipCard({super.key, required this.tip});
  final IksTip tip;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const IksScreen())),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.spa_outlined, color: c.leaf),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.ta ? 'இன்றைய பாரம்பரிய அறிவுரை' : "Today's traditional tip",
                      style: TextStyle(color: c.leaf, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Text(s.ta ? tip.ta : tip.en, style: const TextStyle(height: 1.5)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}
