import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../data/reading.dart';
import '../data/stats.dart';
import 'theme.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// Line graph of bucket averages. Empty buckets = gaps (no invented values).
class HistoryChart extends StatelessWidget {
  const HistoryChart({
    super.key,
    required this.readings,
    required this.metric,
    required this.fromSec,
    required this.toSec,
  });

  final List<Reading> readings;
  final Metric metric;
  final int fromSec;
  final int toSec;

  bool get _week => toSec - fromSec > 2 * 86400;

  @override
  Widget build(BuildContext context) {
    final bucketSec = _week ? 3600 : 900; // 7 d: hourly, 24 h: 15 min
    final buckets = bucketAverages(
      readings,
      metric,
      fromSec: fromSec,
      toSec: toSec,
      bucketSec: bucketSec,
    );
    final spots = [
      for (final b in buckets)
        b.avg == null
            ? FlSpot.nullSpot
            : FlSpot((b.startSec - fromSec) / 3600, b.avg!),
    ];
    // A reading with no neighbour draws no line, so give it a dot
    // (break-ui #7: one reading must not look like an empty chart).
    bool lonely(int i) =>
        !spots[i].isNull() &&
        (i == 0 || spots[i - 1].isNull()) &&
        (i == spots.length - 1 || spots[i + 1].isNull());
    final lonelyX = {
      for (var i = 0; i < spots.length; i++)
        if (lonely(i)) spots[i].x,
    };
    final c = AgroColors.of(context);
    final color = switch (metric) {
      Metric.temp => c.temp,
      Metric.humidity => c.humidity,
      Metric.soil => c.soil,
    };
    final unit = metric == Metric.temp ? '°C' : '%';
    final grid = Theme.of(context).colorScheme.outlineVariant;
    // Muted, even-width axis numbers (unslop: charts sit on a muted grid).
    final axis = TextStyle(
      fontSize: 11,
      color: c.muted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final totalH = (toSec - fromSec) / 3600;
    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: totalH,
          minY: metric == Metric.temp ? null : 0,
          maxY: metric == Metric.temp ? null : 100,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              color: color,
              barWidth: 2.5,
              isCurved: true,
              preventCurveOverShooting: true,
              isStrokeCapRound: true,
              dotData: FlDotData(
                checkToShowDot: (spot, _) => lonelyX.contains(spot.x),
                getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
                  radius: 3.5,
                  color: color,
                  strokeWidth: 0,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.28),
                    color.withValues(alpha: 0.02),
                  ],
                ),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) =>
                  Theme.of(context).colorScheme.inverseSurface,
              getTooltipItems: (spots) => [
                for (final sp in spots)
                  LineTooltipItem(
                    '${sp.y.toStringAsFixed(1)} $unit',
                    TextStyle(
                      color: Theme.of(context).colorScheme.onInverseSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: grid, strokeWidth: 1, dashArray: const [4, 4]),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(meta.formattedValue, style: axis),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: _week ? 24 : 6,
                getTitlesWidget: (value, meta) {
                  final t = DateTime.fromMillisecondsSinceEpoch(
                    ((fromSec + value * 3600) * 1000).round(),
                  );
                  final label = _week
                      ? '${t.day}/${t.month}'
                      : '${_two(t.hour)}:${_two(t.minute)}';
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(label, style: axis),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
