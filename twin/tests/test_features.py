"""History -> features (spec section 3)."""
import pytest

from smart_agro.engine import FEATURE_NAMES, build_features

NOW = 1_000_000
H = 3600


def series(hours, step_min=15, **values):
    """Readings every step from now-hours to now with constant values (callables allowed)."""
    out = []
    for t in range(NOW - hours * H, NOW + 1, step_min * 60):
        r = {"t": t}
        for k, v in values.items():
            r[k] = v(t) if callable(v) else v
        out.append(r)
    return out


def base(hours=24, **over):
    vals = dict(temp_c=25.0, humidity_pct=60.0, soil_pct=50.0, leaf_wet=0)
    vals.update(over)
    return series(hours, **vals)


def test_all_feature_names_present(engine_cfg):
    f = build_features(base(), NOW, engine_cfg)
    assert list(f) == list(FEATURE_NAMES)


def test_empty_history_gives_all_none(engine_cfg):
    assert all(v is None for v in build_features([], NOW, engine_cfg).values())


def test_full_day_constant_values(engine_cfg):
    f = build_features(base(), NOW, engine_cfg)
    assert f["avg_temp_24h"] == 25.0 and f["max_temp_24h"] == 25.0
    assert f["avg_humidity_24h"] == 60.0
    assert f["leaf_wet_hours_24h"] == 0
    assert f["soil_is_dry"] == 0 and f["soil_is_wet"] == 0
    assert (f["temp_c"], f["humidity_pct"], f["soil_moisture_pct"], f["leaf_wet"]) == (
        25.0, 60.0, 50.0, 0)


def test_wet_hours_counted_from_durations(engine_cfg):
    # wet for the last 6 hours only
    hist = base(leaf_wet=lambda t: 1 if t >= NOW - 6 * H else 0)
    f = build_features(hist, NOW, engine_cfg)
    # readings from NOW-6h..NOW-15min each last 15 min = 6 h; reading at NOW lasts 0
    assert f["leaf_wet_hours_24h"] == pytest.approx(6.0)


def test_long_gap_counts_only_max_gap(engine_cfg):
    hist = [
        {"t": NOW - 20 * H, "temp_c": 25, "humidity_pct": 99, "soil_pct": 50, "leaf_wet": 0},
        *base(hours=12),
    ]
    f = build_features(hist, NOW, engine_cfg)
    # the 99% reading is followed by an 8 h gap: only 15 min counts
    assert f["hours_rh95_24h"] == pytest.approx(0.25)


def test_low_coverage_makes_aggregates_unknown(engine_cfg):
    f = build_features(base(hours=10), NOW, engine_cfg)  # 10 h < 50% of 24 h
    assert f["avg_temp_24h"] is None and f["leaf_wet_hours_24h"] is None
    assert f["temp_c"] == 25.0  # current values still known


def test_exactly_half_coverage_is_enough(engine_cfg):
    f = build_features(base(hours=12), NOW, engine_cfg)
    assert f["avg_temp_24h"] == 25.0


def test_old_reading_is_not_current(engine_cfg):
    hist = base(hours=24)
    hist = [r for r in hist if r["t"] <= NOW - 31 * 60]  # newest is 45 min old
    f = build_features(hist, NOW, engine_cfg)
    assert f["temp_c"] is None and f["soil_is_dry"] is None
    assert f["avg_temp_24h"] == 25.0


@pytest.mark.parametrize("bad", [None, "x", float("nan"), 99.0, -50.0, True])
def test_invalid_temperature_ignored(engine_cfg, bad):
    hist = base()
    hist[-1] = dict(hist[-1], temp_c=bad)
    f = build_features(hist, NOW, engine_cfg)
    assert f["temp_c"] == 25.0  # falls back to the previous valid reading (15 min old)
    assert f["max_temp_24h"] == 25.0


def test_leaf_wet_accepts_bool(engine_cfg):
    f = build_features(base(leaf_wet=True), NOW, engine_cfg)
    assert f["leaf_wet"] == 1 and f["leaf_wet_hours_24h"] == pytest.approx(24.0)


def test_soil_dry_and_saturated(engine_cfg):
    dry = build_features(base(soil_pct=20.0), NOW, engine_cfg)
    assert dry["soil_is_dry"] == 1 and dry["hours_soil_dry_24h"] == pytest.approx(24.0)
    wet = build_features(base(hours=72, soil_pct=90.0), NOW, engine_cfg)
    assert wet["soil_is_wet"] == 1
    assert wet["hours_soil_saturated_24h"] == pytest.approx(24.0)
    assert wet["hours_soil_saturated_72h"] == pytest.approx(72.0)


def test_soil_thresholds_inclusive(engine_cfg):
    f = build_features(base(soil_pct=30.0), NOW, engine_cfg)
    assert f["soil_is_dry"] == 1
    f = build_features(base(soil_pct=80.0), NOW, engine_cfg)
    assert f["soil_is_wet"] == 1


def test_72h_feature_needs_72h_coverage(engine_cfg):
    f = build_features(base(hours=24, soil_pct=90.0), NOW, engine_cfg)
    assert f["hours_soil_saturated_72h"] is None  # only 24 of 72 h


def test_stuck_sensor_detected(engine_cfg):
    f = build_features(base(hours=24), NOW, engine_cfg)  # identical for 24 h
    assert f["temp_c_stuck"] == 1 and f["humidity_pct_stuck"] == 1


def test_changing_sensor_not_stuck(engine_cfg):
    hist = base(temp_c=lambda t: 25.0 + (t // 900) % 3 * 0.1)
    f = build_features(hist, NOW, engine_cfg)
    assert f["temp_c_stuck"] == 0


def test_stuck_threshold_inclusive(engine_cfg):
    hist = base(temp_c=lambda t: 25.0 if t >= NOW - 6 * H else 20.0)
    assert build_features(hist, NOW, engine_cfg)["temp_c_stuck"] == 1
    hist = base(temp_c=lambda t: 25.0 if t > NOW - 6 * H else 20.0)
    assert build_features(hist, NOW, engine_cfg)["temp_c_stuck"] == 0


def test_unsorted_and_future_readings(engine_cfg):
    hist = list(reversed(base()))
    hist.append({"t": NOW + 3600, "temp_c": 50.0, "humidity_pct": 10, "soil_pct": 5,
                 "leaf_wet": 1})
    f = build_features(hist, NOW, engine_cfg)
    assert f["temp_c"] == 25.0 and f["max_temp_24h"] == 25.0


def test_input_not_modified(engine_cfg):
    hist = list(reversed(base()))
    before = [dict(r) for r in hist]
    build_features(hist, NOW, engine_cfg)
    assert hist == before
