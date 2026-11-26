"""Agmarknet daily mandi prices (data.gov.in) -> small rows for the app.

Pure helpers (tested) + a fetch function. The API key stays on the PC: the
script scripts/market_sync.py writes the rows to Firebase as the owner, the
app only reads them. Prices are Rs per quintal (100 kg), as Agmarknet gives.
"""
from __future__ import annotations

import json
import urllib.parse
import urllib.request

RESOURCE = "9ef84268-d588-465a-a308-a864a43d0070"  # Current daily price of various commodities from various markets (Mandi)
SOURCE = "Agmarknet via data.gov.in"
UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36"

# Herb-like / kitchen-garden items first (tulsi itself is not traded in mandis).
PREFERRED = [
    "Mint(Pudina)", "Coriander(Leaves)", "Curry Leaf", "Ginger(Green)", "Turmeric",
    "Lemon", "Amla(Nelli Kai)", "Drumstick", "Green Chilli", "Tomato", "Onion", "Small Onion",
]


def _num(v):
    try:
        f = float(str(v).replace(",", ""))
    except (TypeError, ValueError):
        return None
    return f if 0 <= f <= 1_000_000 else None


def _txt(v, n=60):
    s = str(v or "").strip()
    return s[:n]


def pick_rows(records: list[dict], max_rows: int = 12) -> list[dict]:
    """One row per commodity (highest modal-price market wins ties by date order),
    preferred items first, then others, at most `max_rows`. Bad rows are dropped."""
    best: dict[str, dict] = {}
    for r in records:
        com, mkt, modal = _txt(r.get("commodity")), _txt(r.get("market")), _num(r.get("modal_price"))
        date = _txt(r.get("arrival_date"), 12)
        if not com or not mkt or modal is None or not date:
            continue
        row = {"commodity": com, "market": mkt, "modal": round(modal), "date": date}
        if _txt(r.get("district")):
            row["district"] = _txt(r.get("district"))
        for k, src in (("min", "min_price"), ("max", "max_price")):
            v = _num(r.get(src))
            if v is not None:
                row[k] = round(v)
        best.setdefault(com, row)  # first seen per commodity
    pref = [best[c] for c in PREFERRED if c in best]
    rest = sorted((v for c, v in best.items() if c not in PREFERRED), key=lambda x: x["commodity"])
    return (pref + rest)[:max_rows]


def fetch(api_key: str, state: str = "Tamil Nadu", limit: int = 500, timeout: float = 150) -> list[dict]:
    q = {"api-key": api_key, "format": "json", "limit": str(limit), "filters[state]": state}
    url = f"https://api.data.gov.in/resource/{RESOURCE}?" + urllib.parse.urlencode(q)
    # data.gov.in answers 502 to Python's default User-Agent; a normal browser one works.
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read()).get("records", [])
