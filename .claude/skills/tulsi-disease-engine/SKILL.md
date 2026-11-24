---
name: tulsi-disease-engine
description: Rules and contract for the Smart Agro tulsi (holy basil) disease-risk engine — the JSON rule file, the pure evaluation functions (Python digital twin + Dart app), shared test vectors, and the wording of risk alerts. Use this skill whenever you create, edit, review or test anything about tulsi diseases, pests, plant stress, disease thresholds, risk scoring, leaf-wetness hours, disease alerts, the Diseases screen, get_disease_info, or camera + sensor fusion — even if the user just says "add a disease", "tune humidity", "why did it alert" or "P1".
---

# Tulsi disease-risk engine

Smart Agro watches ONE tulsi plant with a DHT22 (air temp + humidity), a capacitive
soil-moisture sensor and a rain sensor used as a leaf-wetness sensor. From these it
raises **risk alerts**. It is a school prototype, so honesty matters more than cleverness:
the engine says "conditions favour X", never "your plant has X".

## Why it is built this way

- **One rule file, two engines.** Rules live in `shared/disease_rules.json`. The Python
  twin (`twin/`) and the Flutter app (`app/`) each implement the same evaluator. Both must
  pass the same `shared/disease_test_vectors.json`, so they can never disagree silently.
- **Pure functions.** `evaluate(rules, features, now)` takes data in and returns alerts out.
  No file/network I/O, no reading the clock, no globals. This makes it trivially testable
  and lets the twin replay scenarios (healthy, fungal_risk, drought, heatwave,
  waterlogging, sensor_fault) fast.
- **Thresholds are data, not code.** Teachers/judges may ask "why 85%?". Every number sits
  in JSON with a `source` note, so it can be tuned without touching code.

## Pipeline

1. `build_features(history, now)` → derived numbers over a window (default 24 h):
   `temp_c`, `humidity_pct`, `soil_moisture_pct`, `leaf_wet` (latest), plus
   `leaf_wet_hours_24h`, `avg_humidity_24h`, `avg_temp_24h`, `max_temp_24h`, `min_temp_24h`,
   `hours_soil_saturated_24h`, `hours_soil_dry_24h`, `hours_humid_24h`.
2. `evaluate(rules, features, now)` → list of alerts, highest score first.
3. UI / Jarvis / FCM turn alerts into words (see the `tamil-voice-style` skill).

## Rule JSON shape

```json
{
  "version": 1,
  "rules": [
    {
      "id": "downy_mildew",
      "name_en": "Downy mildew",
      "name_ta": "அடிச்சாம்பல் நோய்",
      "kind": "oomycete",
      "conditions": [
        { "feature": "leaf_wet_hours_24h", "op": ">=", "value": 6, "weight": 2 },
        { "feature": "avg_humidity_24h", "op": ">=", "value": 85, "weight": 1 },
        { "feature": "avg_temp_24h", "op": "between", "value": [15, 27], "weight": 1 }
      ],
      "levels": { "medium": 2, "high": 4 },
      "cause": "...", "spread": "...", "effect": "...",
      "organic_cure": ["...", "..."],
      "source": "docs/SOURCES.md#downy-mildew"
    }
  ]
}
```

- `op` is one of `<`, `<=`, `>`, `>=`, `between` (inclusive).
- Score = sum of weights of conditions that are TRUE. `levels` maps score → `medium`/`high`;
  below `medium` = no alert.
- Keep `name_ta` reviewed by a Tamil speaker before the exhibition.

## Alert output

```json
{ "id": "downy_mildew", "level": "high", "score": 4,
  "reasons": ["leaf_wet_hours_24h=8.0 >= 6", "avg_humidity_24h=91 >= 85"],
  "unknown": [], "label": "risk_alert" }
```

`reasons` exist so the app and Jarvis can explain *why*, in plain words.

## Rules for missing or bad data

Sensors fail (DHT22 returns NaN, wires come loose). A wrong alert scares the user; a
silent failure hides a real problem. So:

- A condition whose feature is missing/NaN is **unknown**, not true and not false. It
  adds 0 to the score and is listed in `unknown`.
- If more than half of a rule's conditions are unknown, skip that rule.
- Emit a separate `sensor_fault` alert when key features are missing or stuck.
- Never invent values or carry stale data forward silently.

## Wording (important)

Always "risk" / "conditions favour" / "possible". Never "diagnosed", "your plant has",
"confirmed". Cures are organic and gentle (remove affected leaves, improve airflow,
water at the base in the morning, neem-based sprays, etc.) and end with "if it gets
worse, ask a local agriculture officer". This keeps the project honest and safe.

## Conditions to cover

The 13 conditions, weights and thresholds are in `references/conditions.md`, each linked
to a source in `docs/SOURCES.md` with a confidence level (H/M/L). Read it when writing or
tuning rules. Rows marked "assumption" have no published number — the app must say so.
Never present an L/assumption threshold as scientific fact.

## Tests (must exist and pass)

- Each rule: one case that triggers `high`, one `medium`, one no-alert.
- Boundary values (exactly at threshold) behave as documented.
- NaN / missing feature → `unknown`, never triggers.
- Each twin scenario yields the expected top alert (e.g. `drought` → `underwatering`).
- Python and Dart produce identical output for every vector in
  `shared/disease_test_vectors.json`.
