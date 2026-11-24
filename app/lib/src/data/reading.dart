/// One sensor reading from Firebase (shape: shared/FIREBASE_LAYOUT.md).
///
/// NaN-safe: anything missing, non-numeric, infinite or out of the valid range
/// becomes `null`, so the UI shows "--" instead of a wrong number.
class Reading {
  const Reading({
    this.t,
    this.tempC,
    this.humidityPct,
    this.soilPct,
    this.raining,
    this.pumpOn,
  });

  /// Device time, UNIX seconds (null if the board clock was not set yet).
  final int? t;
  final double? tempC;
  final double? humidityPct;
  final double? soilPct;

  /// Rain sensor on D5 (Firebase field `leaf_wet`): true = raining.
  final bool? raining;
  final bool? pumpOn;

  static double? _num(Object? v, double lo, double hi) {
    if (v is! num || !v.isFinite) return null;
    final d = v.toDouble();
    return (d < lo || d > hi) ? null : d;
  }

  factory Reading.fromMap(Map<Object?, Object?> m) {
    final t = _num(m['t'], 1600000000, 1e11);
    final wet = m['leaf_wet'];
    return Reading(
      t: t?.toInt(),
      tempC: _num(m['temp_c'], -40, 80),
      humidityPct: _num(m['humidity_pct'], 0, 100),
      soilPct: _num(m['soil_pct'], 0, 100),
      raining: wet == 1 || wet == true
          ? true
          : (wet == 0 || wet == false ? false : null),
      pumpOn: m['pump_on'] is bool ? m['pump_on'] as bool : null,
    );
  }

  /// Row for the disease engine (same keys the firmware sends).
  Map<String, dynamic> toEngineRow() => {
    't': t,
    if (tempC != null) 'temp_c': tempC,
    if (humidityPct != null) 'humidity_pct': humidityPct,
    if (soilPct != null) 'soil_pct': soilPct,
    if (raining != null) 'leaf_wet': raining! ? 1 : 0,
  };
}

/// Which value a graph shows.
enum Metric { temp, humidity, soil }

extension MetricValue on Metric {
  double? of(Reading r) => switch (this) {
    Metric.temp => r.tempC,
    Metric.humidity => r.humidityPct,
    Metric.soil => r.soilPct,
  };
}
