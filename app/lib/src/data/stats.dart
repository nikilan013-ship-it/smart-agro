// Pure helpers for the dashboard: no Flutter, no Firebase, no clock.
// `now` is always passed in so tests are exact.
import 'reading.dart';

/// The board sends every 60 s. Older than this = "board not sending".
const staleAfterSeconds = 180;

enum Freshness { fresh, stale, unknown }

Freshness freshness(Reading? latest, int nowSec) {
  final t = latest?.t;
  if (t == null) return Freshness.unknown;
  return nowSec - t > staleAfterSeconds ? Freshness.stale : Freshness.fresh;
}

/// Average of one metric per time bucket. Buckets with no data are `null`
/// (the graph shows a gap, never an invented value).
class Bucket {
  const Bucket(this.startSec, this.avg);
  final int startSec;
  final double? avg;
}

List<Bucket> bucketAverages(
  List<Reading> readings,
  Metric metric, {
  required int fromSec,
  required int toSec,
  required int bucketSec,
}) {
  final n = ((toSec - fromSec) / bucketSec).ceil();
  if (n <= 0) return const [];
  final sums = List<double>.filled(n, 0);
  final counts = List<int>.filled(n, 0);
  for (final r in readings) {
    final t = r.t;
    final v = metric.of(r);
    if (t == null || v == null || t < fromSec || t >= toSec) continue;
    final i = (t - fromSec) ~/ bucketSec;
    sums[i] += v;
    counts[i]++;
  }
  return [
    for (var i = 0; i < n; i++)
      Bucket(
        fromSec + i * bucketSec,
        counts[i] == 0 ? null : sums[i] / counts[i],
      ),
  ];
}

/// Min / average / max of one metric in a time window (null if no data).
class Summary {
  const Summary(this.min, this.avg, this.max, this.count);
  final double min;
  final double avg;
  final double max;
  final int count;
}

Summary? summarize(
  List<Reading> readings,
  Metric metric, {
  required int fromSec,
  required int toSec,
}) {
  final vals = [
    for (final r in readings)
      if (r.t != null &&
          r.t! >= fromSec &&
          r.t! < toSec &&
          metric.of(r) != null)
        metric.of(r)!,
  ];
  if (vals.isEmpty) return null;
  var lo = vals.first, hi = vals.first, sum = 0.0;
  for (final v in vals) {
    if (v < lo) lo = v;
    if (v > hi) hi = v;
    sum += v;
  }
  return Summary(lo, sum / vals.length, hi, vals.length);
}

/// Hours of rain in the window: each reading counts until the next one,
/// but never more than 5 min (a gap is not counted as rain).
double rainHours(
  List<Reading> readings, {
  required int fromSec,
  required int toSec,
}) {
  final rows = [
    for (final r in readings)
      if (r.t != null && r.raining != null && r.t! >= fromSec && r.t! < toSec)
        r,
  ]..sort((a, b) => a.t!.compareTo(b.t!));
  var secs = 0;
  for (var i = 0; i < rows.length; i++) {
    if (!rows[i].raining!) continue;
    final end = i + 1 < rows.length ? rows[i + 1].t! : toSec;
    final d = end - rows[i].t!;
    secs += d > 300 ? 300 : d;
  }
  return secs / 3600;
}
