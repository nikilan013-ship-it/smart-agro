from smart_agro.mandi import pick_rows


def rec(com, mkt="Koyambedu", modal="4000", date="27/11/2026", **kw):
    return {"commodity": com, "market": mkt, "modal_price": modal, "arrival_date": date,
            "district": "Chennai", "min_price": "3500", "max_price": "4500", **kw}


def test_preferred_herbs_first_then_others():
    rows = pick_rows([rec("Tomato"), rec("Banana"), rec("Mint(Pudina)"), rec("Coriander(Leaves)")])
    assert [r["commodity"] for r in rows] == ["Mint(Pudina)", "Coriander(Leaves)", "Tomato", "Banana"]


def test_one_row_per_commodity_and_max_rows():
    rows = pick_rows([rec("Tomato", mkt=f"M{i}") for i in range(5)] + [rec(f"Item{i}") for i in range(20)], max_rows=12)
    assert len(rows) == 12
    assert sum(r["commodity"] == "Tomato" for r in rows) == 1


def test_bad_rows_dropped_numbers_cleaned():
    rows = pick_rows([rec("A", modal="abc"), rec("B", modal="-5"), rec("", modal="10"),
                      rec("C", modal="1,250.4", date="")] + [rec("D", modal="1,250.6")])
    assert rows == [{"commodity": "D", "market": "Koyambedu", "modal": 1251, "date": "27/11/2026",
                     "district": "Chennai", "min": 3500, "max": 4500}]


def test_rows_fit_firebase_rules():
    r = pick_rows([rec("X" * 90, mkt="Y" * 90)])[0]
    assert len(r["commodity"]) <= 60 and len(r["market"]) <= 60 and len(r["date"]) <= 12
    assert set(r) <= {"commodity", "market", "district", "modal", "min", "max", "date"}
