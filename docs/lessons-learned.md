# Empirical Lessons Learned

Building, calibrating, and verifying **Commit & Co. (`gitquest`)** across 13 structured deep reviews surfaced several non-obvious engineering and modeling lessons. Each finding below is grounded in measured simulation data and regression gates.

---

## 1. Hardcoded Velocity Constants Destroy Strategic Decision Pressure
- **Observation:** Early measurements (`2026-09-27`, documented in [kapazitaet.dart](../lib/core/kapazitaet.dart)) showed that a static capacity of `3.2 P/day` yielded `288 P` over 90 days against a `95 P` backlog (`47 P` required). The backlog emptied after 3 of 9 sprints, leaving 6 sprints with zero trade-offs or deadline risk.
- **Root Cause:** Supply was decoupled from demand.
- **Fix & Takeaway:** Capacity must be derived from project scope and deadline (`Kapazitaet.bedarfProTag`) and staffed dynamically (`teamKapazitaetProTag`). Whenever a simulation parameter feels "off", test whether a static constant is masking an unconstrained resource.

---

## 2. Calibration Cliffs Between Fallback Cost Models and Real Payroll
- **Observation:** As documented in [Balancing](../lib/core/economy.dart) (`OEK-14`), setting the unstaffed fallback daily burn (`tagesFixkosten`) to `460 EUR/day` yielded only **2.0% insolvency** across 1,008 benchmark runs—making survival trivial. Conversely, charging full realistic payroll (`1,254 EUR/day`: Senior + 2 Juniors at `1,152 EUR/day` + `102 EUR/day` rent) drove insolvency to **58%**.
- **Fix & Takeaway:** Calibrating the fallback block to `820 EUR/day` landed empirical insolvency at **16.3%**, squarely inside the `15–25%` target tension band. Balancing requires multi-seed sweeps (`tool/messung_kalibrierung.dart`) rather than single-run intuition.

---

## 3. Passive Exploit Paths Must Be Actively Gated
- **Observation:** When educational code puzzles (`CodeRaetselKatalog`) granted indirect bonuses without strong economic coupling, a degenerate policy could grind puzzles passively while ignoring delivery.
- **Fix & Takeaway:** Added automated economic exploit gates (`test/business/qa03_oekonomie_gate_test.dart`, `QS-06`) asserting **0% win rate** for a puzzle-only passive player, alongside `BAL-02` verifying a measurable edge for players who combine active learning with sound sprint execution.

---

## 4. Physical & Regulated Domains Cannot Be Modeled as Simple Cost Multipliers
- **Observation:** Scaling software economics by a flat difficulty factor fails to teach why hardware (`maschine`), industrial plants (`anlage`), and medical devices (`medizinprodukt`) behave differently ([projektart.dart](../lib/core/projektart.dart)).
- **Fix & Takeaway:**
  - Multi-domain products require parallel foundation tracks (`fundamentAnzahl`: 1 vs. 4 vs. 5 vs. 6) before integration stories unlock.
  - Plant and medical businesses (`lebtVomBestand`) monetize post-commissioning operations, flipping upfront pricing incentives.
  - Regulated products (`unterliegtRegulatorien`) face external authority wait states (`zulassungsWartezeitFaktor = 1.6`) where adding headcount increases burn without shortening approval latency.

---

## 5. Isolate Offloading, Lifecycle Hygiene, and Removing Test-Only Branches
- **Observation:** Running 100k-path Monte-Carlo advisor simulations on the UI thread caused frame jank (`PERF-01`), backgrounded auto-ticks continued advancing days (`PERF-02`), and `FLUTTER_TEST` conditionals in `lib/` risked masking production regressions (`ARC-06`).
- **Fix & Takeaway:** Offload Monte-Carlo computation to background isolates (`compute`), pause `Takt` timers on `paused`/`inactive`/`hidden` lifecycle transitions, and eliminate all `FLUTTER_TEST` runtime branches from `lib/`.

---

## 6. Automated Plausibility Gates Catch Silent Model Drift
- **Observation:** Manual inspection of CSV dumps misses subtle violations (e.g., a greedy heuristic beating an exact solver due to a DAG indexing bug, or non-monotonic queueing latency).
- **Fix & Takeaway:** [analysis/evaluate.py](../analysis/evaluate.py) runs five hard plausibility assertions before emitting final summary reports, failing fast with exit code `1` if PCKP dominance, EVM positivity, domain coverage, `SIM-01` determinism across all 14 roles, or Brooks/Kingman monotonicity breaks.

---

*Related documents: [PM Mathematical Transfer](pm-transfer.md) · [Architecture Decision Records](design-decisions.md) · [Analysis Pipeline](../analysis/README.md)*
