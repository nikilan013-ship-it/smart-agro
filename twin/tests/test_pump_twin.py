"""Virtual-device pump logic must behave like firmware/lib/pump_logic (same limits, same words)."""
import re
from pathlib import Path

import pytest

from smart_agro import virtual_device as vd
from smart_agro.virtual_device import PumpController

ROOT = Path(__file__).resolve().parents[2]
NOW = 1_767_268_800


def cmd(cid="c1", seconds=5, age_s=0):
    return {"id": cid, "seconds": seconds, "requested_at": (NOW - age_s) * 1000, "source": "app"}


def test_constants_match_firmware():
    text = (ROOT / "firmware/lib/pump_logic/safety_config.h").read_text()
    assert "kMaxRunMs = 20UL * 1000UL" in text and vd.MAX_RUN_S == 20
    assert "kMinGapMs = 10UL * 60UL * 1000UL" in text and vd.MIN_GAP_S == 600
    assert "kStaleCommandS = 60" in text and vd.STALE_S == 60
    assert "kFutureToleranceS = 5" in text and vd.FUTURE_TOLERANCE_S == 5


def test_result_words_match_firmware():
    text = (ROOT / "firmware/lib/pump_logic/pump_logic.cpp").read_text()
    fw = set(re.findall(r'return "([a-z:]+)";', text))
    assert {"started", "clamped", "refused:cooldown", "refused:busy", "refused:invalid",
            "ignored:duplicate", "ignored:stale"} <= fw


def test_start_and_stop_after_requested_seconds():
    p = PumpController()
    assert p.handle(cmd(seconds=5), 0, NOW) == "started"
    assert p.on
    assert not p.tick(4.9)
    assert p.tick(5.0) and not p.on


def test_long_request_is_clamped_to_20_s():
    p = PumpController()
    assert p.handle(cmd(seconds=300), 0, NOW) == "clamped"
    assert p.run_s == 20
    assert p.tick(20) and not p.on


def test_busy_then_cooldown_then_ok():
    p = PumpController()
    p.handle(cmd("a", 5), 0, NOW)
    assert p.handle(cmd("b", 5), 1, NOW) == "refused:busy"
    p.tick(5)
    assert p.handle(cmd("c", 5), 5 + 599, NOW) == "refused:cooldown"
    assert p.handle(cmd("d", 5), 5 + 600, NOW) == "started"


def test_duplicate_id_ignored():
    p = PumpController()
    p.handle(cmd("same", 5), 0, NOW)
    p.tick(5)
    assert p.handle(cmd("same", 5), 700, NOW) == "ignored:duplicate"


@pytest.mark.parametrize("age", [61, 600, -6])
def test_stale_or_future_command_ignored(age):
    assert PumpController().handle(cmd(age_s=age), 0, NOW) == "ignored:stale"


def test_no_clock_means_stale():
    assert PumpController().handle(cmd(), 0, 0) == "ignored:stale"


@pytest.mark.parametrize("seconds", [0, -3, 2.5, "10", True, None])
def test_bad_seconds_refused(seconds):
    assert PumpController().handle(cmd(seconds=seconds), 0, NOW) == "refused:invalid"


@pytest.mark.parametrize("cid", ["", None, 7, "x" * 41])
def test_bad_id_refused(cid):
    assert PumpController().handle(cmd(cid=cid), 0, NOW) == "refused:invalid"
