"""The rules JSON is well-formed, honest, organic and sourced."""
import re

import jsonschema
import pytest

from smart_agro.engine import FEATURE_NAMES
from smart_agro.rules_io import REPO_ROOT, SCHEMA_PATH, load_json

TAMIL = re.compile(r"[஀-௿]")
DIAGNOSIS_WORDS = ["diagnos", "confirmed", "your plant has", "definitely", "for sure"]
CHEMICALS = ["malathion", "parathion", "mercur", "carbendazim", "mancozeb",
             "chlorpyrifos", "imidacloprid", "glyphosate", "copper oxychloride"]


def text_fields(rule):
    yield from (rule["name_en"], rule["cause"], rule["spread"], rule["effect"])
    yield from rule["organic_cure"]


def test_schema_valid(rules):
    jsonschema.Draft202012Validator(load_json(SCHEMA_PATH)).validate(rules)


def test_ids_unique(rules):
    ids = [r["id"] for r in rules["rules"]]
    assert len(ids) == len(set(ids))
    assert "sensor_fault" not in ids  # built into the engine


def test_every_condition_uses_a_known_feature(rules):
    for rule in rules["rules"]:
        for c in rule["conditions"]:
            assert c["feature"] in FEATURE_NAMES, (rule["id"], c["feature"])
    for name in rules["engine"]["sensor_fault"]["watch"] + rules["engine"]["sensor_fault"]["stuck"]:
        assert name in FEATURE_NAMES


@pytest.mark.parametrize("key", ["low", "medium", "high"])
def test_levels_reachable_and_ordered(rules, key):
    for rule in rules["rules"]:
        max_score = sum(c["weight"] for c in rule["conditions"])
        lv = rule["levels"]
        if key in lv:
            assert 1 <= lv[key] <= max_score, rule["id"]
        order = [lv[k] for k in ("low", "medium", "high") if k in lv]
        assert order == sorted(order) and len(order) == len(set(order)), rule["id"]


def test_wording_is_risk_not_diagnosis(rules):
    for rule in rules["rules"]:
        for text in text_fields(rule):
            low = text.lower()
            for word in DIAGNOSIS_WORDS:
                assert word not in low, (rule["id"], text)


def test_cures_are_organic_and_school_safe(rules):
    for rule in rules["rules"]:
        for cure in rule["organic_cure"]:
            for chem in CHEMICALS:
                assert chem not in cure.lower(), (rule["id"], cure)


def test_disease_cures_point_to_expert(rules):
    for rule in rules["rules"]:
        if rule["kind"] in ("oomycete", "fungal", "bacterial"):
            assert any("agriculture officer" in c for c in rule["organic_cure"]), rule["id"]


def test_tamil_text_present_and_speakable(rules):
    sf = rules["engine"]["sensor_fault"]
    items = [(r["id"], r["name_ta"], r["advice_ta"]) for r in rules["rules"]]
    items.append(("sensor_fault", sf["name_ta"], sf["advice_ta"]))
    for rid, name, advice in items:
        assert TAMIL.search(name) and TAMIL.search(advice), rid
        assert not re.search(r"[%°₹/]|\d", advice), (rid, "no symbols/digits in TTS text")


def test_every_rule_has_a_source_row(rules):
    sources = (REPO_ROOT / "docs" / "SOURCES.md").read_text(encoding="utf-8")
    for rule in rules["rules"]:
        assert rule["source"] == f"docs/SOURCES.md#{rule['id']}"
        assert f"| {rule['id']} |" in sources, f"add a row for {rule['id']} in docs/SOURCES.md"


def test_inspect_only_rules_never_high(rules):
    for rule in rules["rules"]:
        if rule["inspect_only"]:
            assert "high" not in rule["levels"], rule["id"]
