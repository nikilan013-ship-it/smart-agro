# Firebase Realtime Database layout (P3)

One database (Spark plan, asia-southeast1). Rules file: `database.rules.json`.
Everything not listed below is **closed** (no read, no write).

```
devices/
  {deviceId}/                      e.g. tulsi-01
    members/{uid}: "device"|"owner"  set by the owner with the Firebase CLI / console only
    latest                           newest reading (device PUTs every 2 s: live values)
    readings/{pushId}                history (device POSTs every 60 s, append-only)
    pump_cmd                         newest pump request (owner: app / Jarvis)
    pump_result                      what the device did with it
users/
  {uid}/
    settings/...                     app settings, only that user
    alerts/{alertId}                 stored alerts for offline Jarvis, only that user
```

## Who can do what

| Path | Read | Write |
|---|---|---|
| `devices/{id}` (whole node) | any member of that device | — |
| `members/{uid}` | that user (to learn their role) | **nobody** through rules (CLI/console only) |
| `latest` | members | device member only |
| `readings/{pushId}` | members | device member, **new keys only** (no edit, no delete) |
| `pump_cmd` | members | owner member only, at most one new command every 30 s |
| `pump_result` | members | device member only |
| `users/{uid}` | that user | that user |

## Record shapes (validated by the rules)

**Reading** (`latest` and every `readings/*`) — `t` is UNIX **seconds** (device clock).
Missing sensor values are simply absent (the firmware sends `null`, Firebase drops it).

| key | type | range |
|---|---|---|
| `t` | number | ≥ 1 600 000 000, ≤ server time + 5 min. Required in `readings`, optional in `latest` (clock not set yet) |
| `temp_c` | number | −40 … 80 |
| `humidity_pct` | number | 0 … 100 |
| `soil_pct` | number | 0 … 100 |
| `leaf_wet` | number | 0 or 1 |
| `leaf_wet_hours` | number | 0 … 10 000 |
| `pump_on` | boolean | |

**Pump command** (`pump_cmd`) — all keys required, no extra keys.

| key | rule |
|---|---|
| `id` | string, 1 … 40 characters (firmware limit) |
| `seconds` | whole number 1 … 20 |
| `requested_at` | must be `{".sv":"timestamp"}` (server time in **ms**) |
| `source` | `"app"`, `"jarvis"` or `"test"` |
| `by` | must equal the writer's uid (audit trail) |

**Pump result** (`pump_result`) — `id`, `result`, `at` required.

| key | rule |
|---|---|
| `id` | string ≤ 40 |
| `result` | `started`, `clamped`, `done`, `refused:cooldown`, `refused:busy`, `refused:invalid`, `ignored:stale` |
| `run_s` | 0 … 20 |
| `cooldown_s` | 0 … 600 |
| `at` | server time (ms) |

## Safety note
These rules are the **second** line of defence. The firmware's hard limits (max 20 s run,
10 min gap, 60 s stale, duplicate ids) still decide everything and do not trust Firebase.

## Free-tier budget (Spark: 1 GB stored, ~360 MB/day download, 100 connections)
- Live: `latest` PUT every 2 s. Uploads are not billed; an app open all day downloads
  ~43 200 x ~200 B ≈ 9 MB/day of `latest` updates. Fine.
- History: 1 reading/min (unchanged; 2 s history would fill 1 GB in ~2 months) ≈ 1 440/day × ~150 B ≈ 0.2 MB/day ≈ 80 MB/year. Fine.
- Device polling `pump_cmd` every 5 s ≈ 17 280 reads/day × ~150 B ≈ 2.6 MB/day. Fine.
- The app must read `readings` with a time range (`orderBy="t"`, `startAt=…`), never the whole
  history. `readings` has `.indexOn: t` for that.

## Setting members (owner, once)
```powershell
npx firebase-tools@15.37.0 database:set /devices/tulsi-01/members/<DEVICE_UID> --data '"device"' --project <project-id>
npx firebase-tools@15.37.0 database:set /devices/tulsi-01/members/<YOUR_APP_UID> --data '"owner"' --project <project-id>
```
`scripts/firebase-setup.ps1` does this from `.env` without printing secrets.
