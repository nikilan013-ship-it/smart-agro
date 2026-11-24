# Tulsi conditions — implemented thresholds (P1, 2026-11-24)

Matches `shared/disease_rules.json` exactly. Each row cites `docs/SOURCES.md`.
Confidence: H/M/L as defined there. **assumption** = project choice where no source gives a
number — say so on screen. Most research is on sweet basil; tulsi may differ.
Weights in brackets; `req` = required gate.

| id | Conditions | Levels | Conf. |
|---|---|---|---|
| downy_mildew | leaf_wet_hours_24h ≥ 4 [2]; hours_rh95_24h ≥ 7.5 [2]; avg_temp_24h 10–25 [1] | medium 3, high 5 | H* |
| botrytis | hours_rh90_24h ≥ 8 [1]; leaf_wet_hours_24h ≥ 8 [1]; avg_temp_24h 15–25 [1] | medium 2, high 3 | M |
| leaf_spot | leaf_wet_hours_24h ≥ 4 [1]; avg_humidity_24h ≥ 85 [1]; leaf_wet now ≥ 1 [1] — **assumption** numbers | medium 2, high 3 | M |
| powdery_mildew | avg_humidity_24h ≥ 90 [2]; leaf_wet_hours_24h < 1 [0, req]; avg_temp_24h 20–27 [1] | medium 2, high 3 | L |
| root_rot | hours_soil_saturated_72h ≥ 24 [2]; ≥ 48 [2] — hours **assumption** | medium 2, high 4 | M |
| fusarium_wilt (inspect) | avg_temp_24h ≥ 25 [1, req]; hours_soil_saturated_72h ≥ 24 [1, req] | medium 2 | L |
| spider_mites_thrips | avg_temp_24h 20–30 [1]; max_temp_24h ≥ 27 [1]; avg_humidity_24h ≤ 50 [2] | medium 3, high 4 | M |
| sap_suckers (inspect) | avg_temp_24h 24–30 [1]; avg_humidity_24h 50–80 [1] | low 2 | L |
| heat_stress | max_temp_24h ≥ 35 [1]; hours_temp_ge35_24h ≥ 3 [2] — **assumption** | medium 1, high 3 | L |
| cold_stress | min_temp_24h ≤ 15 [1]; ≤ 10 [2] | medium 1, high 3 | L |
| underwatering | hours_soil_dry_24h ≥ 6 [2]; soil_is_dry ≥ 1 [1] | medium 2, high 3 | M |
| overwatering | hours_soil_saturated_24h ≥ 6 [2]; leaf_wet_hours_24h < 1 [0, req] | medium 2 | M |
| sensor_fault (built in) | watched value missing, or DHT22 value unchanged ≥ 6 h | 1 fault medium, ≥ 2 high | — |

Design notes
- Spider mites need dry air: warm weather alone (very common in Tamil Nadu) gives no alert.
- Soil dry/wet levels (30% / 80%) are placeholders until P9 calibration.
- Sensors cannot see insects or fungus; pest/fusarium rules only ask the user to inspect.
- TNAU also lists chemical sprays (Malathion etc.). This project uses organic/school-safe
  options only.
- Harvest: TNAU says first cut at 90 days at full bloom, then every 75 days (see SOURCES).

Scenario results (P1 run): healthy → none; fungal_risk → downy_mildew high (+ botrytis
high); drought → underwatering high (+ mites medium); heatwave → heat_stress high (+ mites
medium); waterlogging → root_rot high (+ fusarium, overwatering medium, sap_suckers low);
sensor_fault → sensor_fault high.
