# Analysis & Quantitative Evaluation Pipeline

This directory contains the reproducible evaluation suite for **Commit & Co. (`gitquest`)**. It consumes raw deterministic simulation benchmarks produced by the Dart headless engine and outputs summary statistics, 5 automated plausibility gates, and 4 publication-grade `1600x920` Okabe-Ito charts.

## Dependencies

Install the lightweight Python dependency (pure `Pillow`, no heavy plotting stack required):

```bash
pip install -r analysis/requirements.txt
```

## Usage

```bash
python analysis/evaluate.py \
  --input analysis/data/raw \
  --out-processed analysis/data/processed \
  --out-assets docs/assets
```

### Expected Input Artifacts (`--input`)

| File | Required Columns / Keys | Description |
| --- | --- | --- |
| `ablation_campaign.csv` | `scenario,domain,seed,win,insolvent,final_capital,profit,delay_days,quality,tech_debt,open_bugs,cpi,spi,eac,delivered_cod,wall_ms` | Multi-seed ablation across `S0`–`S4` and all 4 domains (`software`, `maschine`, `anlage`, `medizinprodukt`). |
| `knapsack_vs_heuristics.csv` | `instance_id,domain,n_items,capacity,fifo_cod,moscow_cod,wsjf_greedy_cod,pckp_cod,gap_moscow_pct,gap_wsjf_pct,pckp_us,bnb_nodes` | Exact Precedence-Constrained Knapsack (PCKP) Branch-and-Bound vs. FIFO, MoSCoW, and WSJF greedy heuristics. |
| `brooks_kingman_sweep.csv` | `kind,param_a,param_b,gross_vel,net_vel,comm_channels,utilization,wait_multiplier,flow_efficiency,implied_wip` | Parametric sweep for Brooks's Law (`kind=brooks`) and Kingman VUT queueing (`kind=kingman`). |
| `runtime_determinism_audit.json` | `roles_checked,determinism_mismatches,p50_cpm_us,p50_pckp_us,p99_pckp_us,sim_days_per_sec,puzzle_count` | SIM-01 determinism check across all 14 roles plus solver throughput. |
| `meta.json` | `synthetic,flutter_version,dart_version` | Provenance metadata for the campaign run. |

### Outputs

- **`--out-processed/summary.json`**: Complete per-scenario, per-domain, and per-(scenario, domain) statistics (`mean`, `median`, `stdev`, `p10`, `p50`, `p90`, `p95`, `p99`, `win_rate_pct`, `insolvency_rate_pct`), knapsack gap/latency stats, and plausibility gate results.
- **`--out-processed/summary.md`**: Executive CTO Markdown tables summarizing the campaign.
- **`--out-assets/*.png`** (`1600x920`, Okabe-Ito colorblind-safe):
  1. `eval_scenario_overview.png` — 4-panel small multiples across `S0`–`S4`.
  2. `eval_knapsack_cpm_pareto.png` — PCKP vs. heuristics Cost-of-Delay & microsecond solver latency.
  3. `eval_brooks_kingman_roofline.png` — Brooks's Law net velocity & Kingman VUT 85% Agile buffer knee.
  4. `eval_evm_timeseries_campaign.png` — Cross-domain control matrix (`S1` overcommit vs. `S4` closed-loop PM control).

## Automated Plausibility Gates (Exit Code `1` on Failure)

1. **PCKP Dominance**: `pckp_cod >= max(fifo_cod, moscow_cod, wsjf_greedy_cod) - 1e-6` on 100% of instances.
2. **EVM / Scenario Consistency**: Finite `cpi > 0`, `spi > 0`, `eac >= 0` for every row, and `S4` mean win rate >= `S1` mean win rate.
3. **Domain & Scenario Coverage**: All 5 scenarios (`S0`–`S4`) and all 4 domains (`software`, `maschine`, `anlage`, `medizinprodukt`) present.
4. **Determinism Invariant**: `determinism_mismatches == 0` across all `14` roles in [PerspektivenKatalog](../lib/core/perspektive.dart).
5. **Brooks & Kingman Physical Law Monotonicity**: `comm_channels == n * (n - 1) // 2` for `brooks` rows and `wait_multiplier` strictly increases with `rho` (`param_a`) for `kingman` rows.

## Testing

```bash
python -m unittest discover -s tests/python -v
```
