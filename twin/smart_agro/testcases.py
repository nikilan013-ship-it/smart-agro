"""Builds feature sets that drive a rule to a chosen level (used by tests and vectors)."""
from __future__ import annotations

from itertools import product
from typing import Any, Mapping

from .engine import FEATURE_NAMES, condition_state, evaluate_rule

# A calm, healthy day: no rule should fire with these values.
NEUTRAL: dict[str, float | int] = {
    "temp_c": 22.0,
    "humidity_pct": 60.0,
    "soil_moisture_pct": 50.0,
    "leaf_wet": 0,
    "avg_temp_24h": 22.0,
    "max_temp_24h": 26.0,
    "min_temp_24h": 18.0,
    "hours_temp_ge35_24h": 0.0,
    "avg_humidity_24h": 60.0,
    "hours_rh90_24h": 0.0,
    "hours_rh95_24h": 0.0,
    "leaf_wet_hours_24h": 0.0,
    "hours_soil_dry_24h": 0.0,
    "hours_soil_saturated_24h": 0.0,
    "hours_soil_saturated_72h": 0.0,
    "soil_is_dry": 0,
    "soil_is_wet": 0,
    "temp_c_stuck": 0,
    "humidity_pct_stuck": 0,
}
assert set(NEUTRAL) == set(FEATURE_NAMES)


def _candidates(conds: list[Mapping[str, Any]]) -> list[float]:
    """Threshold values first (to test boundaries), then nearby and extreme values."""
    points: list[float] = []
    for c in conds:
        vals = c["value"] if isinstance(c["value"], list) else [c["value"]]
        for v in vals:
            points += [v, v - 0.5, v + 0.5, v - 1, v + 1, v - 10, v + 10]
    points += [0, 1, 50, 100]
    seen: list[float] = []
    for p in points:
        if p not in seen:
            seen.append(p)
    return seen


def solve(rule: Mapping[str, Any], wanted: list[bool]) -> dict[str, float] | None:
    """Feature values making each condition true/false as wanted, or None if impossible."""
    by_feature: dict[str, list[int]] = {}
    for i, c in enumerate(rule["conditions"]):
        by_feature.setdefault(c["feature"], []).append(i)
    out: dict[str, float] = {}
    for feature, idxs in by_feature.items():
        conds = [rule["conditions"][i] for i in idxs]
        for x in _candidates(conds):
            if all(condition_state(rule["conditions"][i], {feature: x}) is wanted[i] for i in idxs):
                out[feature] = x
                break
        else:
            return None
    return out


def case_for_level(rule: Mapping[str, Any], level: str | None) -> dict[str, float | int]:
    """Full feature set where `rule` gives exactly `level` (None = no alert)."""
    conds = rule["conditions"]
    free = [i for i, c in enumerate(conds) if not c.get("required", False)]
    for combo in product([False, True], repeat=len(free)):
        wanted = [True] * len(conds)
        for i, v in zip(free, combo):
            wanted[i] = v
        values = solve(rule, wanted)
        if values is None:
            continue
        features = dict(NEUTRAL)
        features.update(values)
        alert = evaluate_rule(rule, features)
        got = alert["level"] if alert else None
        if got == level:
            return features
    if level is None:  # e.g. every condition required: make them all false
        values = solve(rule, [False] * len(conds))
        if values is not None:
            features = dict(NEUTRAL)
            features.update(values)
            if evaluate_rule(rule, features) is None:
                return features
    raise AssertionError(f"cannot build a {level!r} case for {rule['id']}")
