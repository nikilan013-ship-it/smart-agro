"""Security-rules tests against the local Firebase emulators (pretend project demo-smart-agro).

Run with scripts/test-rules.ps1 (starts the emulators). In a normal pytest run these are
skipped when the emulators are not running.
"""
import json
import socket
import time
import urllib.request

import pytest

from smart_agro.rtdb_rest import SERVER_TIMESTAMP, Session, Target
from smart_agro.virtual_device import VirtualDevice

pytestmark = pytest.mark.emulator
DEV = "devices/tulsi-01"
OK = 200
DENIED = (401, 403)


def _up(hostport: str) -> bool:
    host, port = hostport.rsplit(":", 1)
    try:
        with socket.create_connection((host, int(port)), timeout=1):
            return True
    except OSError:
        return False


@pytest.fixture(scope="module")
def t():
    target = Target.emulator()
    if not (_up(target.db_base.split("//")[1]) and _up(target.auth_base.split("//")[1].split("/")[0])):
        pytest.skip("Firebase emulators not running (use scripts/test-rules.ps1)")
    return target


@pytest.fixture(scope="module")
def users(t):
    auth_host = t.auth_base.split("/identitytoolkit")[0]
    req = urllib.request.Request(f"{auth_host}/emulator/v1/projects/demo-smart-agro/accounts", method="DELETE")
    urllib.request.urlopen(req).read()
    admin = Session.emulator_admin(t)
    admin.put("/", None)
    u = {
        "admin": admin,
        "device": Session.sign_up(t, "device@twin.test", "device-pass-123"),
        "owner": Session.sign_up(t, "owner@twin.test", "owner-pass-123"),
        "stranger": Session.sign_up(t, "stranger@twin.test", "stranger-pass-123"),
        "anon": Session.anonymous(t),
    }
    admin.put(f"{DEV}/members", {u["device"].uid: "device", u["owner"].uid: "owner"})
    return u


@pytest.fixture
def fresh_cmd(users):
    users["admin"].delete(f"{DEV}/pump_cmd")
    yield


def reading(**kw):
    r = {"t": int(time.time()), "temp_c": 24.5, "humidity_pct": 70.0, "soil_pct": 48.0,
         "leaf_wet": 0, "leaf_wet_hours": 0, "pump_on": False}
    r.update(kw)
    return r


def command(users, **kw):
    c = {"id": f"c{time.time_ns()}", "seconds": 5, "requested_at": SERVER_TIMESTAMP,
         "source": "app", "by": users["owner"].uid}
    c.update(kw)
    return c


# ---------- reading data ----------
@pytest.mark.parametrize("who", ["anon", "stranger"])
def test_outsiders_cannot_read_device(users, who):
    assert users[who].get(DEV)[0] in DENIED
    assert users[who].get(f"{DEV}/latest")[0] in DENIED


@pytest.mark.parametrize("who", ["device", "owner"])
def test_members_can_read_device(users, who):
    assert users[who].get(f"{DEV}/latest")[0] == OK
    assert users[who].get(f"{DEV}/pump_cmd")[0] == OK


def test_root_and_unknown_paths_closed(users):
    assert users["owner"].get("/")[0] in DENIED
    assert users["owner"].put("anything", 1)[0] in DENIED
    assert users["device"].put(f"{DEV}/secret_field", 1)[0] in DENIED


# ---------- sensor data ----------
def test_device_writes_latest_and_history(users):
    assert users["device"].put(f"{DEV}/latest", reading())[0] == OK
    assert users["device"].post(f"{DEV}/readings", reading())[0] == OK


def test_latest_without_clock_ok_but_history_needs_t(users):
    r = reading()
    del r["t"]
    assert users["device"].put(f"{DEV}/latest", r)[0] == OK
    assert users["device"].post(f"{DEV}/readings", r)[0] in DENIED


def test_missing_sensor_value_is_fine(users):
    r = reading()
    del r["temp_c"], r["humidity_pct"]
    assert users["device"].post(f"{DEV}/readings", r)[0] == OK


@pytest.mark.parametrize("bad", [
    {"humidity_pct": 150}, {"soil_pct": -1}, {"temp_c": 200}, {"temp_c": "hot"},
    {"leaf_wet": 2}, {"pump_on": "yes"}, {"extra": 1},
    {"t": int(time.time()) + 3600},  # one hour in the future
    {"t": 12345},                     # clock not set but still sent
])
def test_bad_readings_refused(users, bad):
    assert users["device"].post(f"{DEV}/readings", reading(**bad))[0] in DENIED
    assert users["device"].put(f"{DEV}/latest", reading(**bad))[0] in DENIED


@pytest.mark.parametrize("who", ["owner", "stranger", "anon"])
def test_only_device_writes_sensor_data(users, who):
    assert users[who].put(f"{DEV}/latest", reading())[0] in DENIED
    assert users[who].post(f"{DEV}/readings", reading())[0] in DENIED


def test_history_is_append_only(users):
    code, res = users["device"].post(f"{DEV}/readings", reading())
    key = res["name"]
    assert users["device"].put(f"{DEV}/readings/{key}", reading(temp_c=30))[0] in DENIED
    assert users["device"].delete(f"{DEV}/readings/{key}")[0] in DENIED
    assert users["device"].delete(f"{DEV}/readings")[0] in DENIED
    assert users["owner"].delete(f"{DEV}/readings")[0] in DENIED


def test_history_time_query_works(users):
    since = int(time.time()) - 600
    code, res = users["owner"].get(f"{DEV}/readings",
                                    {"orderBy": json.dumps("t"), "startAt": since})
    assert code == OK and isinstance(res, dict) and len(res) >= 1


# ---------- pump commands ----------
def test_owner_can_send_command(users, fresh_cmd):
    assert users["owner"].put(f"{DEV}/pump_cmd", command(users))[0] == OK
    code, saved = users["device"].get(f"{DEV}/pump_cmd")
    assert abs(saved["requested_at"] - time.time() * 1000) < 10_000  # server time in ms


def test_second_command_within_30_s_refused(users, fresh_cmd):
    assert users["owner"].put(f"{DEV}/pump_cmd", command(users))[0] == OK
    assert users["owner"].put(f"{DEV}/pump_cmd", command(users))[0] in DENIED


@pytest.mark.parametrize("bad", [
    {"seconds": 300}, {"seconds": 21}, {"seconds": 0}, {"seconds": -5}, {"seconds": 2.5},
    {"seconds": "10"}, {"requested_at": 1_767_268_800_000}, {"source": "hacker"},
    {"by": "someone-else"}, {"id": ""}, {"id": "x" * 41}, {"extra": True},
])
def test_bad_commands_refused(users, fresh_cmd, bad):
    assert users["owner"].put(f"{DEV}/pump_cmd", command(users, **bad))[0] in DENIED


def test_command_missing_field_refused(users, fresh_cmd):
    c = command(users)
    del c["by"]
    assert users["owner"].put(f"{DEV}/pump_cmd", c)[0] in DENIED


def test_owner_cannot_delete_command(users, fresh_cmd):
    users["owner"].put(f"{DEV}/pump_cmd", command(users))
    assert users["owner"].delete(f"{DEV}/pump_cmd")[0] in DENIED


@pytest.mark.parametrize("who", ["device", "stranger", "anon"])
def test_only_owner_sends_commands(users, fresh_cmd, who):
    c = command(users, by=users[who].uid or "x")
    assert users[who].put(f"{DEV}/pump_cmd", c)[0] in DENIED


# ---------- rain hint (app -> board: skip auto-watering before rain) ----------
def test_owner_writes_rain_hint(users):
    assert users["owner"].put(f"{DEV}/rain_hint", {"prob_6h": 80, "at": SERVER_TIMESTAMP})[0] == OK
    code, saved = users["device"].get(f"{DEV}/rain_hint")
    assert code == OK and saved["prob_6h"] == 80


@pytest.mark.parametrize("bad", [
    {"prob_6h": 101, "at": SERVER_TIMESTAMP}, {"prob_6h": -1, "at": SERVER_TIMESTAMP},
    {"prob_6h": 50.5, "at": SERVER_TIMESTAMP}, {"prob_6h": "80", "at": SERVER_TIMESTAMP},
    {"prob_6h": 80, "at": 5}, {"prob_6h": 80}, {"prob_6h": 80, "at": SERVER_TIMESTAMP, "x": 1},
])
def test_bad_rain_hint_refused(users, bad):
    assert users["owner"].put(f"{DEV}/rain_hint", bad)[0] in DENIED


@pytest.mark.parametrize("who", ["device", "stranger", "anon"])
def test_only_owner_writes_rain_hint(users, who):
    assert users[who].put(f"{DEV}/rain_hint", {"prob_6h": 80, "at": SERVER_TIMESTAMP})[0] in DENIED


# ---------- pump result ----------
def result(**kw):
    r = {"id": "c1", "result": "started", "run_s": 5, "cooldown_s": 600, "at": SERVER_TIMESTAMP}
    r.update(kw)
    return r


def test_device_writes_result(users):
    assert users["device"].put(f"{DEV}/pump_result", result())[0] == OK


@pytest.mark.parametrize("bad", [{"result": "exploded"}, {"run_s": 300}, {"at": 5}, {"x": 1}])
def test_bad_result_refused(users, bad):
    assert users["device"].put(f"{DEV}/pump_result", result(**bad))[0] in DENIED


def test_owner_cannot_fake_result(users):
    assert users["owner"].put(f"{DEV}/pump_result", result())[0] in DENIED


# ---------- membership ----------
@pytest.mark.parametrize("who", ["stranger", "owner", "device"])
def test_nobody_can_change_members(users, who):
    u = users[who]
    assert u.put(f"{DEV}/members/{u.uid}", "owner")[0] in DENIED
    assert u.delete(f"{DEV}/members")[0] in DENIED


def test_user_reads_own_role_only(users):
    s = users["stranger"]
    assert s.get(f"{DEV}/members/{s.uid}")[0] == OK  # null: not a member
    assert s.get(f"{DEV}/members/{users['owner'].uid}")[0] in DENIED


# ---------- per-user data ----------
def test_user_data_private(users):
    o, s = users["owner"], users["stranger"]
    assert o.put(f"users/{o.uid}/settings/lang", "ta")[0] == OK
    assert o.post(f"users/{o.uid}/alerts", {"text": "test"})[0] == OK
    assert s.get(f"users/{o.uid}")[0] in DENIED
    assert s.put(f"users/{o.uid}/settings/lang", "en")[0] in DENIED
    assert o.put(f"users/{o.uid}/other", 1)[0] in DENIED


# ---------- end to end ----------
def test_virtual_device_runs_owner_command(users, fresh_cmd):
    dev = VirtualDevice(users["device"], "tulsi-01", "drought")
    dev.seed_last_id()
    dev.send_reading(time.time())
    c = command(users, seconds=5)
    assert users["owner"].put(f"{DEV}/pump_cmd", c)[0] == OK
    assert dev.poll_command(time.monotonic(), time.time()) == "started"
    code, res = users["owner"].get(f"{DEV}/pump_result")
    assert res["id"] == c["id"] and res["result"] == "started" and res["run_s"] == 5
    assert abs(res["at"] - time.time() * 1000) < 10_000
    assert dev.poll_command(time.monotonic(), time.time()) is None  # duplicate: silent


def test_old_command_never_runs_at_startup(users, fresh_cmd):
    c = command(users)
    users["owner"].put(f"{DEV}/pump_cmd", c)
    dev = VirtualDevice(users["device"], "tulsi-01", "healthy")
    dev.seed_last_id()
    assert dev.poll_command(time.monotonic(), time.time()) is None
    assert not dev.pump.on


# ---- market prices (PC script writes Agmarknet rows as the owner; members read) ----
def market(**kw):
    m = {"at": SERVER_TIMESTAMP, "source": "Agmarknet via data.gov.in",
         "rows": [{"commodity": "Coriander(Leaves)", "market": "Koyambedu", "district": "Chennai",
                   "modal": 4000, "min": 3500, "max": 4500, "date": "26/11/2026"}]}
    m.update(kw)
    return m


def test_owner_writes_market_and_device_reads(users):
    assert users["owner"].put(f"{DEV}/market", market())[0] == OK
    code, saved = users["device"].get(f"{DEV}/market")
    assert code == OK and saved["rows"][0]["modal"] == 4000


@pytest.mark.parametrize("bad", [
    {"rows": [{"commodity": "", "market": "X", "modal": 1, "date": "1/1/2026"}]},
    {"rows": [{"commodity": "A", "market": "X", "modal": -5, "date": "1/1/2026"}]},
    {"rows": [{"commodity": "A", "market": "X", "modal": 5, "date": "1/1/2026", "evil": 1}]},
    {"at": 123},
    {"extra": "x"},
])
def test_bad_market_refused(users, bad):
    assert users["owner"].put(f"{DEV}/market", market(**bad))[0] in DENIED


@pytest.mark.parametrize("who", ["device", "stranger", "anon"])
def test_only_owner_writes_market(users, who):
    assert users[who].put(f"{DEV}/market", market())[0] in DENIED
