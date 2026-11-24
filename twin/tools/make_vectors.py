"""Generate shared/disease_test_vectors.json — the contract both engines must meet.

    python tools/make_vectors.py          # rewrite the file
    python tools/make_vectors.py --check  # exit 1 if the file is out of date

The Python engine produces the expected answers; the human-written intent tests in
twin/tests make sure those answers are right. The Dart engine must match them exactly.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from smart_agro import scenarios  # noqa: E402
from smart_agro.engine import FEATURE_NAMES, assess, evaluate  # noqa: E402
from smart_agro.rules_io import VECTORS_PATH, load_rules  # noqa: E402
from smart_agro.testcases import NEUTRAL, case_for_level  # noqa: E402


def compact(alerts: list[dict]) -> list[dict]:
    return [
        {
            "id": a["id"],
            "level": a["level"],
            "score": a["score"],
            "max_score": a["max_score"],
            "fired": [f["feature"] for f in a["fired"]],
            "fired_ops": [f["op"] for f in a["fired"]],
            "unknown": a["unknown"],
        }
        for a in alerts
    ]


def eval_cases(rules: dict) -> list[dict]:
    cases: list[tuple[str, dict]] = []
    for rule in rules["rules"]:
        for level in [*rule["levels"].keys(), None]:
            cases.append((f"{rule['id']}__{level or 'none'}", case_for_level(rule, level)))

    def neutral(**over):
        f = dict(NEUTRAL)
        f.update(over)
        return f

    cases += [
        ("boundary_downy_exact_thresholds",
         neutral(leaf_wet_hours_24h=4, hours_rh95_24h=7.5, avg_temp_24h=25)),
        ("boundary_downy_just_below",
         neutral(leaf_wet_hours_24h=3.99, hours_rh95_24h=7.49, avg_temp_24h=25.01)),
        ("unknown_one_of_three_downy",
         neutral(leaf_wet_hours_24h=None, hours_rh95_24h=9, avg_temp_24h=21)),
        ("unknown_two_of_three_downy_skipped",
         neutral(leaf_wet_hours_24h=None, hours_rh95_24h=None, avg_temp_24h=21)),
        ("required_unknown_powdery_skipped",
         neutral(avg_humidity_24h=95, leaf_wet_hours_24h=None, avg_temp_24h=24)),
        ("nan_string_treated_unknown", neutral(avg_temp_24h="hot", max_temp_24h=40,
                                               hours_temp_ge35_24h=5)),
        ("stuck_temperature", neutral(temp_c_stuck=1)),
        ("stuck_and_missing_same_sensor_once", neutral(humidity_pct=None, humidity_pct_stuck=1)),
        ("all_missing", {name: None for name in FEATURE_NAMES}),
        ("empty_features", {}),
        ("many_alerts_sorted",
         neutral(leaf_wet_hours_24h=9, hours_rh95_24h=9, hours_rh90_24h=10, avg_temp_24h=20,
                 avg_humidity_24h=86, leaf_wet=1, min_temp_24h=9)),
    ]
    return [
        {"name": name, "features": feats, "expected": compact(evaluate(rules, feats))}
        for name, feats in cases
    ]


def scenario_cases(rules: dict) -> list[dict]:
    out = []
    for name in scenarios.SCENARIOS:
        history = scenarios.generate(name)
        features, alerts = assess(rules, history, scenarios.NOW)
        out.append({
            "name": name,
            "now": scenarios.NOW,
            "history": history,
            "expected_features": features,
            "expected": compact(alerts),
        })
    return out


def _dump(value, indent: int = 0) -> str:
    """Readable JSON: one history reading per line, everything else indented."""
    pad, inner = " " * indent, " " * (indent + 1)
    if isinstance(value, dict):
        if not value:
            return "{}"
        items = [f"{inner}{json.dumps(k)}: {_dump(v, indent + 1)}" for k, v in value.items()]
        return "{\n" + ",\n".join(items) + "\n" + pad + "}"
    if isinstance(value, list):
        if not value:
            return "[]"
        if all(not isinstance(v, (dict, list)) for v in value):
            return json.dumps(value, ensure_ascii=False)
        if all(isinstance(v, dict) and "t" in v for v in value):  # history readings
            rows = [inner + json.dumps(v, ensure_ascii=False) for v in value]
            return "[\n" + ",\n".join(rows) + "\n" + pad + "]"
        items = [inner + _dump(v, indent + 1) for v in value]
        return "[\n" + ",\n".join(items) + "\n" + pad + "]"
    return json.dumps(value, ensure_ascii=False)


def generate_text() -> str:
    rules = load_rules()
    doc = {
        "version": 1,
        "generated_by": "twin/tools/make_vectors.py",
        "note": "Do not edit by hand. Feature values compare with tolerance 1e-6.",
        "rules_version": rules["version"],
        "evaluate_cases": eval_cases(rules),
        "scenario_cases": scenario_cases(rules),
    }
    return _dump(doc) + "\n"


def main() -> int:
    text = generate_text()
    if "--check" in sys.argv:
        current = VECTORS_PATH.read_text(encoding="utf-8") if VECTORS_PATH.exists() else ""
        if current != text:
            print("disease_test_vectors.json is OUT OF DATE — run tools/make_vectors.py")
            return 1
        print("disease_test_vectors.json is up to date")
        return 0
    VECTORS_PATH.write_text(text, encoding="utf-8", newline="\n")
    print(f"wrote {VECTORS_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
