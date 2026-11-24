# Tulsi conditions — starting thresholds (sourced 2026-11-24)

Each row cites `docs/SOURCES.md`. Confidence: H/M/L as defined there. Rows marked
**assumption** are project choices where no source gives a number — say so on screen.
Most research is on sweet basil; holy basil (tulsi) may differ.

New features needed by these rules: `hours_rh95_24h` (hours with RH ≥ 95%),
`hours_rh90_24h`, `hours_temp_ge35_24h`.

| id | Triggers (score weights in brackets) | Conf. | Organic first steps |
|---|---|---|---|
| downy_mildew | leaf_wet_hours ≥ 4 (2); hours_rh95 ≥ 7.5 (2); avg temp 10–25 °C (1). medium 3, high 5 | H* | airflow/fan at night, water soil in the morning, remove spotted leaves |
| botrytis | hours_rh90 ≥ 8 or leaf_wet_hours ≥ 8 (2); avg temp 15–25 °C (1). medium 2, high 3 | M | remove dead/soft tissue, airflow, reduce watering |
| leaf_spot | leaf_wet_hours ≥ 4 (1); avg humidity ≥ 85% (1); rain/leaf wetness today (1). medium 2, high 3 — **assumption** numbers | M | avoid overhead watering, water early, remove spotted leaves |
| powdery_mildew | avg humidity ≥ 90% (1) AND leaf_wet_hours < 1 (1); avg temp 20–27 °C (1). medium 2, high 3 | L | airflow, remove affected leaves, 0.3% wettable sulphur (TNAU) |
| root_rot | hours_soil_saturated ≥ 24 (2); ≥ 48 (+2). medium 2, high 4 — hours are **assumption** for "several days" | M | stop watering, improve drainage, repot in fresh well-drained soil |
| fusarium_wilt | avg temp ≥ 25 °C (1) AND hours_soil_saturated ≥ 24 (1) → only "inspect for wilting" (max level medium) | L | remove plant if confirmed, don't reuse soil, clean tools |
| spider_mites_thrips | avg temp 20–30 °C (1); max temp ≥ 27 °C (1); avg humidity ≤ 50% (2). medium 2, high 4 | M | spray water under leaves, neem-based spray, inspect undersides |
| sap_suckers | avg temp 24–30 °C (1); avg humidity 50–80% (1) → only "inspect" (max level medium) | L | wash off, yellow sticky traps, neem / fish-oil resin soap (TNAU) |
| heat_stress | max temp ≥ 35 °C (1); hours_temp_ge35 ≥ 3 (2). medium 1, high 3 — **assumption** | L | afternoon shade, water early morning |
| cold_stress | min temp ≤ 15 °C (1); ≤ 10 °C (2). medium 1, high 3 | L | cover or move indoors at night |
| underwatering | hours_soil_dry ≥ 6 (2); soil ≤ dry threshold now (1). medium 2, high 3 | — | water at base (safe pump rules) |
| overwatering | hours_soil_saturated ≥ 6 with no rain (2). medium 2 | M | pause watering, check drainage |
| sensor_fault | key feature NaN/missing, or unchanged for ≥ 3 h | — | check wiring/power |

\* H for sweet basil; tulsi susceptibility not confirmed in the source.

Notes
- Soil "wet"/"dry" thresholds come from calibration in P9, not literature.
- Sensors cannot see insects or fungus; pest/fusarium rules only ask the user to inspect.
- TNAU also lists chemical sprays (Malathion etc.). This project uses organic/school-safe
  options only.
- Harvest: TNAU says first cut at 90 days at full bloom, then every 75 days (see SOURCES).
