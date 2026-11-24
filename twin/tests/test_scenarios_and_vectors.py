"""Twin scenarios give the expected top alert; shared vectors are current and pass."""
import sys
from pathlib import Path

import pytest

from smart_agro import scenarios
from smart_agro.engine import assess, evaluate
from smart_agro.rules_io import VECTORS_PATH, load_json

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import make_vectors  # noqa: E402


@pytest.mark.parametrize("name", scenarios.SCENARIOS)
def test_scenario_top_alert(rules, name):
    history = scenarios.generate(name)
    _, alerts = assess(rules, history, scenarios.NOW)
    expected = scenarios.EXPECTED_TOP[name]
    if expected is None:
        assert alerts == [], [a["id"] for a in alerts]
    else:
        assert (alerts[0]["id"], alerts[0]["level"]) == expected, [
            (a["id"], a["level"], a["score"]) for a in alerts]


def test_scenarios_are_deterministic():
    for name in scenarios.SCENARIOS:
        assert scenarios.generate(name) == scenarios.generate(name)


def test_unknown_scenario_rejected():
    with pytest.raises(ValueError):
        scenarios.generate("volcano")


def test_vectors_file_up_to_date():
    assert VECTORS_PATH.read_text(encoding="utf-8") == make_vectors.generate_text(), (
        "run: python tools/make_vectors.py")


def test_python_engine_matches_vectors(rules):
    doc = load_json(VECTORS_PATH)
    assert len(doc["evaluate_cases"]) >= 40
    for case in doc["evaluate_cases"]:
        assert make_vectors.compact(evaluate(rules, case["features"])) == case["expected"], case["name"]
    for case in doc["scenario_cases"]:
        features, alerts = assess(rules, case["history"], case["now"])
        for k, v in case["expected_features"].items():
            assert (features[k] is None) == (v is None), (case["name"], k)
            if v is not None:
                assert features[k] == pytest.approx(v, abs=1e-6), (case["name"], k)
        assert make_vectors.compact(alerts) == case["expected"], case["name"]
