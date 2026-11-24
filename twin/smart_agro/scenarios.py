"""Deterministic 72-hour sensor histories for the digital-twin scenarios.

No randomness: the same call always returns the same readings, so tests and the
shared vectors stay stable. Times are UNIX seconds; hour-of-day uses UTC.
"""
from __future__ import annotations

import math

NOW = 1_767_268_800  # 2026-01-01 12:00 UTC (noon)
STEP_MIN = 15
HOURS = 72

SCENARIOS = (
    "healthy",
    "fungal_risk",
    "drought",
    "heatwave",
    "waterlogging",
    "sensor_fault",
)


def _hod(t: int) -> float:
    return (t % 86400) / 3600


def _daily(t: int, mean: float, amp: float) -> float:
    """Daily wave: peak at 15:00, lowest at 03:00."""
    return mean + amp * math.cos(2 * math.pi * (_hod(t) - 15) / 24)


def _humid(t: int, mean: float, amp: float) -> float:
    """Humidity is highest when it is coolest."""
    return mean - amp * math.cos(2 * math.pi * (_hod(t) - 15) / 24)


def _wiggle(t: int, mean: float, amp: float, period_h: float = 5) -> float:
    return mean + amp * math.sin(2 * math.pi * t / (period_h * 3600))


def generate(name: str, now: int = NOW, hours: int = HOURS, step_min: int = STEP_MIN) -> list[dict]:
    if name not in SCENARIOS:
        raise ValueError(f"unknown scenario {name!r}")
    start = now - hours * 3600
    step = step_min * 60
    out: list[dict] = []
    for t in range(start, now + 1, step):
        h = _hod(t)
        leaf = 0
        if name == "healthy" or name == "sensor_fault":
            temp, hum, soil = _daily(t, 23, 3), _humid(t, 65, 5), _wiggle(t, 50, 2)
        elif name == "fungal_risk":
            temp, soil = _daily(t, 21, 3), _wiggle(t, 55, 2)
            # very humid nights; small wiggle so a real sensor never looks "stuck"
            hum = _wiggle(t, 97, 1, 3) if (h >= 21 or h < 7) else _wiggle(t, 75, 2, 3)
            leaf = 1 if (h >= 22 or h < 6) else 0
        elif name == "drought":
            frac = (t - start) / (hours * 3600)
            temp, hum, soil = _daily(t, 32, 2.5), _humid(t, 45, 5), 45 - 30 * frac
        elif name == "heatwave":
            temp, hum, soil = _daily(t, 34, 5), _humid(t, 35, 5), _wiggle(t, 50, 2)
        else:  # waterlogging
            temp, hum, soil = _daily(t, 27, 3), _humid(t, 75, 5), _wiggle(t, 92, 1)

        reading = {
            "t": t,
            "temp_c": round(temp, 1),
            "humidity_pct": round(hum, 1),
            "soil_pct": round(soil, 1),
            "leaf_wet": leaf,
        }
        if name == "sensor_fault" and now - t < 2 * 3600:
            reading["temp_c"] = None  # DHT22 stopped answering
            reading["humidity_pct"] = None
        out.append(reading)
    return out


# Top alert each scenario must produce (None = no alerts at all).
EXPECTED_TOP = {
    "healthy": None,
    "fungal_risk": ("downy_mildew", "high"),
    "drought": ("underwatering", "high"),
    "heatwave": ("heat_stress", "high"),
    "waterlogging": ("root_rot", "high"),
    "sensor_fault": ("sensor_fault", "high"),
}
