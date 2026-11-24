"""Offline checks: rules file, layout doc and the virtual device agree with the firmware."""
import json
from pathlib import Path

from smart_agro.rtdb_rest import load_env
from smart_agro.virtual_device import VirtualDevice

ROOT = Path(__file__).resolve().parents[2]
RULES = json.loads((ROOT / "database.rules.json").read_text(encoding="utf-8"))["rules"]
DEV = RULES["devices"]["$deviceId"]


def test_default_is_closed():
    assert RULES[".read"] is False and RULES[".write"] is False


def test_rules_reading_keys_match_firmware_payload():
    main = (ROOT / "firmware/src/main.cpp").read_text()
    keys = {"t", "temp_c", "humidity_pct", "soil_pct", "leaf_wet", "leaf_wet_hours", "pump_on"}
    for k in keys:
        assert f'"{k}"' in main, k
    assert set(DEV["latest"]) - {".write", "$other"} == keys
    assert set(DEV["readings"]["$readingId"]) - {".write", ".validate", "$other"} == keys


def test_rules_result_words_are_what_the_firmware_sends():
    rule = DEV["pump_result"]["result"][".validate"]
    for word in ["started", "clamped", "done", "refused:cooldown", "refused:busy",
                 "refused:invalid", "ignored:stale"]:
        assert f"'{word}'" in rule
    assert "ignored:duplicate" not in rule  # never written by the device


def test_pump_cmd_limits_in_rules():
    v = DEV["pump_cmd"]["seconds"][".validate"]
    assert "newData.val() >= 1" in v and "newData.val() <= 20" in v
    assert DEV["pump_cmd"]["requested_at"][".validate"] == "newData.val() === now"


def test_readings_indexed_by_time():
    assert DEV["readings"][".indexOn"] == ["t"]


class _FakeSession:
    def __init__(self):
        self.calls = []

    def put(self, path, value):
        self.calls.append(("PUT", path, value))
        return 200, value

    def post(self, path, value):
        self.calls.append(("POST", path, value))
        return 200, {"name": "-x"}

    def get(self, path, query=None):
        return 200, None


def test_virtual_reading_shape_fits_rules():
    allowed = set(DEV["latest"]) - {".write", "$other"}
    for scen in ["healthy", "sensor_fault", "fungal_risk"]:
        dev = VirtualDevice(_FakeSession(), "tulsi-01", scen)
        for _ in range(300):
            r = dev.next_reading(1_767_268_800, 1.0)
            assert set(r) <= allowed
            assert None not in r.values()
            assert isinstance(r["pump_on"], bool)
            for k in ("humidity_pct", "soil_pct"):
                if k in r:
                    assert 0 <= r[k] <= 100


def test_sensor_fault_drops_missing_values():
    dev = VirtualDevice(_FakeSession(), "tulsi-01", "sensor_fault")
    rs = [dev.next_reading(1_767_268_800, 1.0) for _ in range(len(dev._samples))]
    assert any("temp_c" not in r for r in rs)


def test_load_env_parses_and_ignores_comments(tmp_path):
    f = tmp_path / ".env"
    f.write_text('# c\nA=1\nB = "two"\n\nbad line\n', encoding="utf-8")
    assert load_env(f) == {"A": "1", "B": "two"}
    assert load_env(tmp_path / "missing") == {}
