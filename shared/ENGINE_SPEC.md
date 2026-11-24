# Disease-risk engine — exact specification (v1)

Both implementations (`twin/smart_agro/engine.py`, `packages/agro_engine`) MUST follow
this text exactly and pass `shared/disease_test_vectors.json`. Thresholds live in
`shared/disease_rules.json`; sources in `docs/SOURCES.md`.

Output is a **risk alert**, never a diagnosis.

## 1. Input history
A list of readings, each `{ "t": <unix seconds>, "temp_c", "humidity_pct", "soil_pct",
"leaf_wet" }`. Any value may be `null`. `leaf_wet` is 0/1 (or true/false).

A value is **valid** when it is a finite number inside its range from
`engine.valid_ranges` (inclusive). `leaf_wet` is valid when it is a number or bool;
wet = value ≥ 0.5. Invalid values are treated exactly like `null`.

## 2. Durations
Sort readings by `t` (stable); drop readings with `t > now`.
Duration of reading *i* = `min(t[i+1] − t[i], G)`, where `t[i+1]` is the next reading
in the sorted list, or `now` for the last one, and `G = max_gap_minutes × 60`.
A reading is **in window W** when `now − W ≤ t ≤ now`.

## 3. Features (all `null` when not computable)
For sensor *s* and window *W*, take readings in the window whose *s* value is valid.
`coverage = Σ durations` of those readings. If `coverage < min_coverage × W`, every
aggregate of *s* for that window is `null`.

| Feature | Window | Definition |
|---|---|---|
| `temp_c`, `humidity_pct`, `soil_moisture_pct`, `leaf_wet` | — | value of the latest valid reading of that sensor if `now − t ≤ current_max_age_minutes × 60`, else null. `leaf_wet` as 0/1 |
| `avg_temp_24h`, `max_temp_24h`, `min_temp_24h` | 24 h | plain mean / max / min of valid values |
| `hours_temp_ge35_24h` | 24 h | Σ durations where temp ≥ 35, ÷ 3600 |
| `avg_humidity_24h` | 24 h | plain mean |
| `hours_rh90_24h`, `hours_rh95_24h` | 24 h | Σ durations where humidity ≥ 90 / ≥ 95, ÷ 3600 |
| `leaf_wet_hours_24h` | 24 h | Σ durations where wet, ÷ 3600 |
| `hours_soil_dry_24h` | 24 h | Σ durations where soil ≤ `soil_dry_pct`, ÷ 3600 |
| `hours_soil_saturated_24h` | 24 h | Σ durations where soil ≥ `soil_wet_pct`, ÷ 3600 |
| `hours_soil_saturated_72h` | 72 h | same, 72 h window (coverage on 72 h) |
| `soil_is_dry`, `soil_is_wet` | — | 1/0 from current `soil_moisture_pct` (≤ dry / ≥ wet); null if current is null |
| `temp_c_stuck`, `humidity_pct_stuck` | — | null if current value is null. Else walk back from the latest valid reading over earlier valid readings while the value is exactly equal; `span = t_latest − t_earliest_equal`. 1 if `span ≥ stuck_hours × 3600`, else 0 |

Comparisons are on the stored number (no rounding).

## 4. Evaluating a rule
A condition is `{feature, op, value, weight, required?}`; `op` ∈ `<`, `<=`, `>`, `>=`,
`between` (`value` = `[lo, hi]`, inclusive).
- Feature missing or null (or NaN) → condition is **unknown**.
- Otherwise it is true or false.

For each rule:
1. If any `required` condition is false → no alert.
2. If any `required` condition is unknown → no alert.
3. If unknown conditions > half of all conditions (`2 × unknown > count`) → no alert.
4. `score = Σ weight` of true conditions; `max_score = Σ weight` of all conditions.
5. `level` = the highest of `high`, `medium`, `low` present in `rule.levels` whose
   threshold ≤ score. None reached → no alert.

Alert:
```json
{ "id", "label": "risk_alert", "level", "score", "max_score", "kind", "confidence",
  "inspect_only", "name_en", "name_ta",
  "fired":   [ {"feature", "op", "value", "actual"} ],   // true conditions, rule order
  "unknown": [ "feature", ... ] }                           // unique, rule order
```

## 5. Sensor fault (built in)
For each feature in `engine.sensor_fault.watch` that is null → fault `{feature, op:"missing"}`.
For each feature in `engine.sensor_fault.stuck` equal to 1 → fault `{stem, op:"stuck"}` where
stem is the name without `_stuck`. Same feature never listed twice.
If ≥ 1 fault: alert `id "sensor_fault"`, `label "system_alert"`, `kind "system"`,
`confidence "-"`, `inspect_only false`, `score` = number of faults,
`max_score = len(watch)`, `level "high"` if faults ≥ 2 else `"medium"`,
`fired` = faults with `value`/`actual` null, `unknown` = [].

## 6. Ordering
Sort all alerts by level rank (high 3, medium 2, low 1) descending, then score
descending, then id ascending.

## 7. Purity
No file/network access, no clock reads, no randomness, inputs never modified.
