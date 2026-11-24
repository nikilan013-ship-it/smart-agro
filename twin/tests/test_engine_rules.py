"""Rule evaluation: levels, boundaries, unknown data, sensor faults, ordering, purity."""
import copy
import math

import pytest

from smart_agro.engine import evaluate, evaluate_rule
from smart_agro.rules_io import load_rules
from smart_agro.testcases import NEUTRAL, case_for_level

RULES = load_rules()
LEVEL_CASES = [
    (rule["id"], level)
    for rule in RULES["rules"]
    for level in [*rule["levels"].keys(), None]
]


def by_id(rules, rid):
    return next(r for r in rules["rules"] if r["id"] == rid)


def alert_for(alerts, rid):
    return next((a for a in alerts if a["id"] == rid), None)


def neutral(**over):
    f = dict(NEUTRAL)
    f.update(over)
    return f


def test_neutral_day_gives_no_alerts(rules):
    assert evaluate(rules, NEUTRAL) == []


@pytest.mark.parametrize("rid,level", LEVEL_CASES, ids=[f"{r}-{l}" for r, l in LEVEL_CASES])
def test_each_rule_reaches_each_level(rules, rid, level):
    rule = by_id(rules, rid)
    features = case_for_level(rule, level)
    alert = alert_for(evaluate(rules, features), rid)
    if level is None:
        assert alert is None
    else:
        assert alert is not None and alert["level"] == level
        assert alert["label"] == "risk_alert"


def test_downy_example_from_skill_eval(rules):
    f = neutral(leaf_wet_hours_24h=6, hours_rh95_24h=9, avg_temp_24h=21)
    a = alert_for(evaluate(rules, f), "downy_mildew")
    assert (a["level"], a["score"], a["max_score"]) == ("high", 5, 5)
    assert [x["feature"] for x in a["fired"]] == [
        "leaf_wet_hours_24h", "hours_rh95_24h", "avg_temp_24h"]
    assert a["fired"][2]["value"] == [10, 25]


def test_thresholds_are_inclusive(rules):
    rule = by_id(rules, "downy_mildew")
    exact = neutral(leaf_wet_hours_24h=4, hours_rh95_24h=7.5, avg_temp_24h=25)
    assert evaluate_rule(rule, exact)["level"] == "high"
    edge_low = neutral(leaf_wet_hours_24h=4, hours_rh95_24h=7.5, avg_temp_24h=10)
    assert evaluate_rule(rule, edge_low)["score"] == 5


def test_just_below_thresholds_do_not_fire(rules):
    rule = by_id(rules, "downy_mildew")
    f = neutral(leaf_wet_hours_24h=3.99, hours_rh95_24h=7.49, avg_temp_24h=25.01)
    assert evaluate_rule(rule, f) is None


@pytest.mark.parametrize("bad", [None, float("nan"), float("inf"), "21", True])
def test_bad_values_are_unknown_never_true(rules, bad):
    rule = by_id(rules, "downy_mildew")
    f = neutral(leaf_wet_hours_24h=bad, hours_rh95_24h=9, avg_temp_24h=21)
    a = evaluate_rule(rule, f)
    assert a["score"] == 3 and a["level"] == "medium"
    assert a["unknown"] == ["leaf_wet_hours_24h"]


def test_more_than_half_unknown_skips_rule(rules):
    rule = by_id(rules, "downy_mildew")
    f = neutral(leaf_wet_hours_24h=None, hours_rh95_24h=None, avg_temp_24h=21)
    assert evaluate_rule(rule, f) is None


def test_exactly_half_unknown_still_evaluates(rules):
    rule = by_id(rules, "heat_stress")  # 2 conditions
    f = neutral(max_temp_24h=None, hours_temp_ge35_24h=5)
    a = evaluate_rule(rule, f)
    assert a is not None and a["unknown"] == ["max_temp_24h"]


def test_required_false_blocks_rule(rules):
    rule = by_id(rules, "powdery_mildew")  # needs dry leaves
    f = neutral(avg_humidity_24h=95, avg_temp_24h=24, leaf_wet_hours_24h=3)
    assert evaluate_rule(rule, f) is None


def test_required_unknown_blocks_rule(rules):
    rule = by_id(rules, "powdery_mildew")
    f = neutral(avg_humidity_24h=95, avg_temp_24h=24, leaf_wet_hours_24h=None)
    assert evaluate_rule(rule, f) is None


def test_missing_feature_key_is_unknown(rules):
    f = dict(NEUTRAL)
    del f["hours_rh95_24h"]
    f.update(leaf_wet_hours_24h=6, avg_temp_24h=21)
    a = alert_for(evaluate(rules, f), "downy_mildew")
    assert a["unknown"] == ["hours_rh95_24h"] and a["level"] == "medium"


def test_sensor_fault_one_missing_is_medium(rules):
    a = alert_for(evaluate(rules, neutral(soil_moisture_pct=None)), "sensor_fault")
    assert a["level"] == "medium" and a["label"] == "system_alert"
    assert a["fired"] == [{"feature": "soil_moisture_pct", "op": "missing",
                           "value": None, "actual": None}]


def test_sensor_fault_two_problems_is_high(rules):
    a = alert_for(evaluate(rules, neutral(temp_c=None, humidity_pct_stuck=1)), "sensor_fault")
    assert a["level"] == "high" and a["score"] == 2
    assert [(x["feature"], x["op"]) for x in a["fired"]] == [
        ("temp_c", "missing"), ("humidity_pct", "stuck")]


def test_sensor_not_listed_twice(rules):
    a = alert_for(evaluate(rules, neutral(humidity_pct=None, humidity_pct_stuck=1)),
                  "sensor_fault")
    assert a["score"] == 1 and a["level"] == "medium"


def test_everything_missing(rules):
    alerts = evaluate(rules, {})
    assert [a["id"] for a in alerts] == ["sensor_fault"]
    assert alerts[0]["score"] == len(rules["engine"]["sensor_fault"]["watch"])


def test_alerts_sorted_level_then_score_then_id(rules):
    f = neutral(leaf_wet_hours_24h=9, hours_rh95_24h=9, hours_rh90_24h=10, avg_temp_24h=20,
                avg_humidity_24h=86, leaf_wet=1, min_temp_24h=9)
    alerts = evaluate(rules, f)
    rank = {"high": 3, "medium": 2, "low": 1}
    keys = [(-rank[a["level"]], -a["score"], a["id"]) for a in alerts]
    assert keys == sorted(keys) and len(alerts) >= 3
    assert alerts[0]["id"] == "downy_mildew"


def test_inputs_not_modified(rules):
    f = neutral(leaf_wet_hours_24h=6, hours_rh95_24h=9)
    rules_before, f_before = copy.deepcopy(rules), copy.deepcopy(f)
    alerts = evaluate(rules, f)
    alerts[0]["fired"][0]["value"] = 999  # changing output must not touch rules
    alerts[0]["fired"][-1]["value"].append(1) if isinstance(
        alerts[0]["fired"][-1]["value"], list) else None
    assert rules == rules_before and f == f_before


def test_same_input_same_output(rules):
    f = neutral(max_temp_24h=38, hours_temp_ge35_24h=4)
    assert evaluate(rules, f) == evaluate(rules, f)


def test_no_nan_leaks_into_scores(rules):
    for a in evaluate(rules, neutral(avg_temp_24h=float("nan"))):
        assert not math.isnan(a["score"])
