"""Smart Agro disease-risk engine — pure functions.

Exact behaviour is defined in shared/ENGINE_SPEC.md. The Dart port in
packages/agro_engine must give identical results (shared/disease_test_vectors.json).

Output is a *risk alert*, never a diagnosis.
No file/network access, no clock reads, no randomness, inputs are never modified.
"""
from __future__ import annotations

import math
from typing import Any, Mapping, Sequence

LEVEL_RANK = {"high": 3, "medium": 2, "low": 1}
LEVELS_HIGH_FIRST = ("high", "medium", "low")

HOUR = 3600
WINDOW_24H = 24 * HOUR
WINDOW_72H = 72 * HOUR

FEATURE_NAMES = (
    "temp_c",
    "humidity_pct",
    "soil_moisture_pct",
    "leaf_wet",
    "avg_temp_24h",
    "max_temp_24h",
    "min_temp_24h",
    "hours_temp_ge35_24h",
    "avg_humidity_24h",
    "hours_rh90_24h",
    "hours_rh95_24h",
    "leaf_wet_hours_24h",
    "hours_soil_dry_24h",
    "hours_soil_saturated_24h",
    "hours_soil_saturated_72h",
    "soil_is_dry",
    "soil_is_wet",
    "temp_c_stuck",
    "humidity_pct_stuck",
)

Features = dict[str, float | int | None]


# ---------------------------------------------------------------- helpers
def is_number(value: Any) -> bool:
    """True for a finite int/float (bools are not numbers here)."""
    return (
        isinstance(value, (int, float))
        and not isinstance(value, bool)
        and math.isfinite(value)
    )


def _valid(sensor: str, value: Any, engine: Mapping[str, Any]) -> bool:
    if sensor == "leaf_wet":
        return isinstance(value, bool) or is_number(value)
    if not is_number(value):
        return False
    lo, hi = engine["valid_ranges"][sensor]
    return lo <= value <= hi


def _wet(value: Any) -> int:
    if isinstance(value, bool):
        return 1 if value else 0
    return 1 if value >= 0.5 else 0


# ---------------------------------------------------------------- features
def build_features(
    history: Sequence[Mapping[str, Any]], now: float, engine: Mapping[str, Any]
) -> Features:
    """Turn raw readings into the numbers the rules use (spec section 3)."""
    gap = engine["max_gap_minutes"] * 60
    max_age = engine["current_max_age_minutes"] * 60
    min_cov = engine["min_coverage"]
    dry = engine["soil_dry_pct"]
    wet = engine["soil_wet_pct"]
    stuck_span = engine["stuck_hours"] * HOUR

    indexed = [
        (i, r) for i, r in enumerate(history) if is_number(r.get("t")) and r["t"] <= now
    ]
    indexed.sort(key=lambda p: (p[1]["t"], p[0]))  # stable: time, then input order
    rows = [r for _, r in indexed]
    n = len(rows)
    durations = [
        min((rows[i + 1]["t"] if i + 1 < n else now) - rows[i]["t"], gap) for i in range(n)
    ]

    def window(key: str, span: float) -> list[tuple[Any, float]]:
        return [
            (r.get(key), d)
            for r, d in zip(rows, durations)
            if now - span <= r["t"] <= now and _valid(key, r.get(key), engine)
        ]

    def covered(items: list[tuple[Any, float]], span: float) -> bool:
        return len(items) > 0 and sum(d for _, d in items) >= min_cov * span

    def hours(items: list[tuple[Any, float]], test) -> float:
        return sum(d for v, d in items if test(v)) / HOUR

    def latest(key: str) -> tuple[int, Any] | None:
        for i in range(n - 1, -1, -1):
            v = rows[i].get(key)
            if _valid(key, v, engine):
                return i, v
        return None

    def current(key: str) -> Any:
        found = latest(key)
        if found is None:
            return None
        i, v = found
        if now - rows[i]["t"] > max_age:
            return None
        return _wet(v) if key == "leaf_wet" else v

    def stuck(key: str) -> int | None:
        if current(key) is None:
            return None
        k, v = latest(key)  # type: ignore[misc]
        earliest_t = rows[k]["t"]
        for j in range(k - 1, -1, -1):
            vj = rows[j].get(key)
            if not _valid(key, vj, engine):
                continue
            if vj != v:
                break
            earliest_t = rows[j]["t"]
        return 1 if rows[k]["t"] - earliest_t >= stuck_span else 0

    f: Features = {name: None for name in FEATURE_NAMES}

    f["temp_c"] = current("temp_c")
    f["humidity_pct"] = current("humidity_pct")
    f["soil_moisture_pct"] = current("soil_pct")
    f["leaf_wet"] = current("leaf_wet")

    temp = window("temp_c", WINDOW_24H)
    if covered(temp, WINDOW_24H):
        values = [v for v, _ in temp]
        f["avg_temp_24h"] = sum(values) / len(values)
        f["max_temp_24h"] = max(values)
        f["min_temp_24h"] = min(values)
        f["hours_temp_ge35_24h"] = hours(temp, lambda v: v >= 35)

    hum = window("humidity_pct", WINDOW_24H)
    if covered(hum, WINDOW_24H):
        values = [v for v, _ in hum]
        f["avg_humidity_24h"] = sum(values) / len(values)
        f["hours_rh90_24h"] = hours(hum, lambda v: v >= 90)
        f["hours_rh95_24h"] = hours(hum, lambda v: v >= 95)

    leaf = window("leaf_wet", WINDOW_24H)
    if covered(leaf, WINDOW_24H):
        f["leaf_wet_hours_24h"] = hours(leaf, lambda v: _wet(v) == 1)

    soil = window("soil_pct", WINDOW_24H)
    if covered(soil, WINDOW_24H):
        f["hours_soil_dry_24h"] = hours(soil, lambda v: v <= dry)
        f["hours_soil_saturated_24h"] = hours(soil, lambda v: v >= wet)

    soil72 = window("soil_pct", WINDOW_72H)
    if covered(soil72, WINDOW_72H):
        f["hours_soil_saturated_72h"] = hours(soil72, lambda v: v >= wet)

    s = f["soil_moisture_pct"]
    if s is not None:
        f["soil_is_dry"] = 1 if s <= dry else 0
        f["soil_is_wet"] = 1 if s >= wet else 0

    f["temp_c_stuck"] = stuck("temp_c")
    f["humidity_pct_stuck"] = stuck("humidity_pct")
    return f


# ---------------------------------------------------------------- rules
def condition_state(cond: Mapping[str, Any], features: Mapping[str, Any]) -> bool | None:
    """True / False, or None when the feature is unknown (missing, null, NaN)."""
    x = features.get(cond["feature"])
    if not is_number(x):
        return None
    op, v = cond["op"], cond["value"]
    if op == "between":
        return v[0] <= x <= v[1]
    if op == "<":
        return x < v
    if op == "<=":
        return x <= v
    if op == ">":
        return x > v
    if op == ">=":
        return x >= v
    raise ValueError(f"unknown op {op!r}")


def evaluate_rule(rule: Mapping[str, Any], features: Mapping[str, Any]) -> dict | None:
    conds = rule["conditions"]
    states = [condition_state(c, features) for c in conds]

    for c, s in zip(conds, states):
        if c.get("required", False) and s is not True:
            return None  # required condition false or unknown

    unknown_count = sum(1 for s in states if s is None)
    if 2 * unknown_count > len(conds):
        return None

    score = sum(c["weight"] for c, s in zip(conds, states) if s is True)
    max_score = sum(c["weight"] for c in conds)

    level = None
    for name in LEVELS_HIGH_FIRST:
        threshold = rule["levels"].get(name)
        if threshold is not None and score >= threshold:
            level = name
            break
    if level is None:
        return None

    fired = [
        {
            "feature": c["feature"],
            "op": c["op"],
            "value": list(c["value"]) if isinstance(c["value"], list) else c["value"],
            "actual": features[c["feature"]],
        }
        for c, s in zip(conds, states)
        if s is True
    ]
    unknown: list[str] = []
    for c, s in zip(conds, states):
        if s is None and c["feature"] not in unknown:
            unknown.append(c["feature"])

    return {
        "id": rule["id"],
        "label": "risk_alert",
        "level": level,
        "score": score,
        "max_score": max_score,
        "kind": rule["kind"],
        "confidence": rule["confidence"],
        "inspect_only": rule["inspect_only"],
        "name_en": rule["name_en"],
        "name_ta": rule["name_ta"],
        "fired": fired,
        "unknown": unknown,
    }


def sensor_fault_alert(engine: Mapping[str, Any], features: Mapping[str, Any]) -> dict | None:
    cfg = engine["sensor_fault"]
    faults: list[dict] = []
    seen: set[str] = set()
    for name in cfg["watch"]:
        if not is_number(features.get(name)) and name not in seen:
            seen.add(name)
            faults.append({"feature": name, "op": "missing", "value": None, "actual": None})
    for name in cfg["stuck"]:
        stem = name[: -len("_stuck")]
        if features.get(name) == 1 and stem not in seen:
            seen.add(stem)
            faults.append({"feature": stem, "op": "stuck", "value": None, "actual": None})
    if not faults:
        return None
    return {
        "id": "sensor_fault",
        "label": "system_alert",
        "level": "high" if len(faults) >= 2 else "medium",
        "score": len(faults),
        "max_score": len(cfg["watch"]),
        "kind": "system",
        "confidence": "-",
        "inspect_only": False,
        "name_en": cfg["name_en"],
        "name_ta": cfg["name_ta"],
        "fired": faults,
        "unknown": [],
    }


def evaluate(rules_doc: Mapping[str, Any], features: Mapping[str, Any]) -> list[dict]:
    """All alerts for these features, most important first (spec sections 4–6)."""
    alerts = [a for a in (evaluate_rule(r, features) for r in rules_doc["rules"]) if a]
    fault = sensor_fault_alert(rules_doc["engine"], features)
    if fault:
        alerts.append(fault)
    alerts.sort(key=lambda a: (-LEVEL_RANK[a["level"]], -a["score"], a["id"]))
    return alerts


def assess(
    rules_doc: Mapping[str, Any], history: Sequence[Mapping[str, Any]], now: float
) -> tuple[Features, list[dict]]:
    """Convenience: history -> (features, alerts)."""
    features = build_features(history, now, rules_doc["engine"])
    return features, evaluate(rules_doc, features)
