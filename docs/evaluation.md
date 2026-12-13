# Commit & Co. (GitQuest) — Quantitative Evaluation & Algorithmic Audit

Complete measurement methodology, experimental ablation matrix (`S0`–`S4`), Operations-Research solver dominance audit, and deterministic runtime verification for **Commit & Co. (`gitquest`)** on **Flutter `3.47.7`** / **Dart `3.13.5`**.

---

## 1. Experimental Protocol & Ablation Matrix (`S0`–`S4`)

All `10,000` project simulations (`5` policies × `4` engineering domains × `500` deterministic FNV-1a seeds) were executed headlessly against the production simulation loop (`EconomyEngine`, `Firma`, `PlanungsZyklus`, `ScrumPlan`, `HuerdenGenerator`, `SituationsKatalog`) via [`tool/pm_benchmark_campaign.dart`](../tool/pm_benchmark_campaign.dart) (`data/measured/20261213_pm_benchmark/ablation_campaign.csv`, `synthetic=false`) and audited by [`analysis/evaluate.py`](../analysis/evaluate.py):

| Scenario | Policy & PM Control Stack | Domains × Seeds | Total Runs | Engineering Question Answered |
|---|---|---:|---:|---|
| **`S0`** | **Ad-hoc Unplanned (`Naive`)** | `4 × 500` | `2,000` | What happens when teams skip Sprint Planning and trade-off governance completely? |
| **`S1`** | **Uncontrolled `115%` Overcommit** | `4 × 500` | `2,000` | Why does pulling FIFO beyond capacity without DAG/ballast filtering destroy delivery predictability? |
| **`S2`** | **`MoSCoW` Greedy (`85%` Buffer)** | `4 × 500` | `2,000` | How far do ordinal priorities (`Muss/Soll/Kann/Später`) and a `15%` capacity buffer carry a team? |
| **`S3`** | **`WSJF + Exact 0/1 PCKP` + EVM Guard** | `4 × 500` | `2,000` | What win-rate & delay improvement comes from Cost-of-Delay knapsack optimization and CPI-aware decisions? |
| **`S4`** | **Closed-Loop PM Control** | `4 × 500` | `2,000` | How much reliability do `WSJF+PCKP`, EVM/Tech-Debt governance, and continuous code-review quality control add? |

---

## 2. End-to-End Campaign Results (`N = 10,000` Runs, `1,479,530` Sim-Days)

![Scenario Ablation Overview](assets/eval_scenario_overview.png)

| Scenario | Runs | Win Rate | Insolvency | Capital Median (`P10`–`P90`) | Mean Delay | Mean `CPI` | Mean `SPI` |
|---|---:|---:|---:|---:|---:|---:|---:|
| **`S0` Naive** | `2,000` | `0.0%` | `100.0%` | `-0.6k €` (`-2.9k`–`-0.2k`) | `23.43 d` | `1.763` | `2.586` |
| **`S1` Overcommit** | `2,000` | `5.3%` | `0.0%` | `100.3k €` (`76.0k`–`124.4k`) | `56.67 d` | `0.383` | `1.000` |
| **`S2` Greedy** | `2,000` | `34.7%` | `0.0%` | `96.5k €` (`47.8k`–`118.5k`) | `44.48 d` | `0.443` | `1.000` |
| **`S3` EVM-Guard** | `2,000` | `60.2%` | `0.0%` | `83.3k €` (`38.9k`–`116.5k`) | `31.10 d` | `0.465` | `1.000` |
| **`S4` Closed-Loop** | `2,000` | **`81.8%`** | `0.0%` | `97.4k €` (`39.6k`–`129.6k`) | **`22.37 d`** | **`0.560`** | `1.000` |

- **Why `S1` Shows High Cash Yet Only `5.3%` Wins:** `S1` systematically picks short-term `-schnell` trade-offs that boost immediate cash (`100.3k €` median) while accumulating tech debt and schedule rework (`56.67 d` mean delay), failing the `BAL-06` `<= 20%` delay gate and `>= 58` quality gate on `94.7%` of runs. `S4` invests in structural quality and dependency-closed sprints, cutting mean delay by `60.5%` (`56.67 d -> 22.37 d`) and lifting win rate by **`+76.5 pp`**.

---

## 3. Cross-Domain Generalization Matrix (`S1` vs. `S4`)

![Domain Control Matrix](assets/eval_evm_timeseries_campaign.png)

| Domain | Horizon | `S1` Win Rate | `S4` Win Rate | Delta | `S1` Median Cap | `S4` Median Cap | `S4` Mean `CPI` |
|---|---:|---:|---:|---:|---:|---:|---:|
| **Software** (`erstes-produkt`) | `90 d` | `8.6%` | **`82.0%`** | `+73.4 pp` | `107,605 €` | `40,079 €` | `0.557` |
| **Maschine** (`maschinenbau`) | `120 d` | `0.0%` | **`81.6%`** | `+81.6 pp` | `76,644 €` | `73,636 €` | `0.525` |
| **Anlage** (`anlage`) | `150 d` | `0.0%` | **`81.8%`** | `+81.8 pp` | `106,420 €` | `104,816 €` | `0.561` |
| **Medizinprodukt** (`medizinprodukt`) | `180 d` | `12.6%` | **`82.0%`** | `+69.4 pp` | `100,788 €` | `127,592 €` | `0.596` |

---

## 4. Exact 0/1 PCKP Branch-and-Bound vs. Heuristics (`n = 1,000` Instances)

![PCKP Branch-and-Bound Pareto](assets/eval_knapsack_cpm_pareto.png)

Across `1,000` precedence-constrained sprint planning DAGs (`250` per domain, `N <= 60` using 2-word 30-bit bitmasks + WSJF-greedy warm-start + fractional LP upper-bound pruning in [`WsjfKnapsackOptimierer`](../lib/core/pm_algorithmen.dart)):

| Solver / Heuristic | Mean CoD Delivered | Mean Optimality Gap | `P95` Optimality Gap | Dominance Violations |
|---|---:|---:|---:|---:|
| **FIFO (Naive Backlog Order)** | `106.45` | `—` | `—` | `—` |
| **MoSCoW Greedy (`SprintPlan.vorschlag`)** | `111.01` | `8.02%` | `30.90%` | `—` |
| **Topological WSJF Greedy** | `118.47` | `0.94%` | `6.12%` | `—` |
| **Exact 0/1 PCKP Branch-and-Bound** | **`119.42`** | **`0.00%`** | **`0.00%`** | **`0 / 1,000`** |

- **Solver Microsecond Latency (`n = 1,000`):** `P50 = 58.0 us`, `P95 = 383.8 us`, `P99 = 1,998.78 us` (interactive sub-`2 ms` tail latency inside the Sprint Planning UI and Flutter Web WASM/JS target).

---

## 5. Brooks's Law & Kingman VUT Queueing Sweep (`n = 55` Grid Points)

![Brooks and Kingman Roofline](assets/eval_brooks_kingman_roofline.png)

- **Brooks's Law (`K(n) = n(n-1)/2`):** At `basisProduktivitaet = 2.4 P/d` and `kappa = 0.025`, steady-state net velocity peaks at `n* = 6` (`9.00 P/d` net vs. `14.40 P/d` gross linear capacity) before coordination drag (`K(8) = 28`) reduces net throughput (`7.00 P/d`). Adding `2` new hires imposes simultaneous mentoring drain (`0.25/hire`) and quadratic channel growth (`+15` to `+21` channels).
- **Kingman VUT Queueing (`tau_0 = 1.5 d`, `c_a = 0.85`, `c_s = 0.90`):** Moving from the `85%` Agile capacity buffer (`W(0.85) / tau_0 = 5.34x`) to `98%` overcommitment (`W(0.98) / tau_0 = 38.58x`) causes a **`7.23x` cycle-time blow-up**, quantitatively justifying the `85%` sprint buffer enforced in `WsjfKnapsackOptimierer`.

---

## 6. Automated Plausibility & Determinism Audit (`5/5` Gates)

| Gate ID | Verified Property | Measured Evidence | Artifact |
|---|---|---|---|
| **`pckp_dominance`** | Exact PCKP dominates FIFO, MoSCoW, WSJF on all instances | `0` violations / `1,000` instances | [`knapsack_vs_heuristics.csv`](../data/measured/20261213_pm_benchmark/knapsack_vs_heuristics.csv) |
| **`evm_scenario_consistency`** | Finite `CPI > 0`, `SPI > 0`, `EAC >= 0`, `S4 >= S1` win rate | `10,000/10,000` valid; `81.8% >= 5.3%` | [`ablation_campaign.csv`](../data/measured/20261213_pm_benchmark/ablation_campaign.csv) |
| **`domain_scenario_coverage`** | Full `S0..S4` × 4-domain coverage | `20` cells × `500` seeds = `10,000` | [`summary.json`](../data/processed/summary.json) |
| **`determinism_invariant`** | Bit-identical 100-day simulation across all 14 role lenses | `0 / 14` mismatches (`ROL-03`) | [`runtime_determinism_audit.json`](../data/measured/20261213_pm_benchmark/runtime_determinism_audit.json) |
| **`brooks_kingman_monotonicity`** | Exact `K(n) = n(n-1)/2` & strictly convex `W(rho)` | `42` Brooks + `13` Kingman rows verified | [`brooks_kingman_sweep.csv`](../data/measured/20261213_pm_benchmark/brooks_kingman_sweep.csv) |
