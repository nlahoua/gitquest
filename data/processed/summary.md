# Commit & Co. — Quantitative PM Campaign Evaluation Summary

- **Generated (UTC):** `2026-12-13T22:06:50Z`
- **Campaign Runs:** `10000` | **Synthetic:** `False` | **Flutter / Dart:** `3.47.7` / `3.13.5`
- **Plausibility Gates:** `5/5` PASSED

## 1. Automated Plausibility Checks

| Check | Status | Details |
| --- | --- | --- |
| PCKP Dominance over FIFO/MoSCoW/WSJF | **PASS** | Checked 1000 instances; 0 violations. |
| EVM Positivity & S4 >= S1 Win Rate | **PASS** | All 10000 rows have finite CPI>0, SPI>0, EAC>=0; S4 win rate 81.8% >= S1 win rate 5.3%. |
| Full S0..S4 & 4-Domain Coverage | **PASS** | Scenarios=['S0', 'S1', 'S2', 'S3', 'S4'], Domains=['anlage', 'maschine', 'medizinprodukt', 'software']. |
| SIM-01 Determinism Across All 14 Roles | **PASS** | roles_checked=14, determinism_mismatches=0. |
| Brooks n(n-1)/2 & Kingman VUT Monotonicity | **PASS** | Verified 42 Brooks rows and 13 Kingman rows. |

## 2. Scenario Ablation (`S0`–`S4`)

| Scenario | Runs | Win Rate | Insolvency | Capital Median (P10–P90) | Delay Mean (d) | CPI Mean | SPI Mean |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| S0 Naive | 2000 | 0.0% | 100.0% | -0.6k (-2.9k–-0.2k) | 23.43 | 1.763 | 2.586 |
| S1 Overcommit | 2000 | 5.3% | 0.0% | 100.3k (76.0k–124.4k) | 56.67 | 0.383 | 1.000 |
| S2 Greedy | 2000 | 34.7% | 0.0% | 96.5k (47.8k–118.5k) | 44.48 | 0.443 | 1.000 |
| S3 EVM-Guard | 2000 | 60.2% | 0.0% | 83.3k (38.9k–116.5k) | 31.10 | 0.465 | 1.000 |
| S4 Closed-Loop | 2000 | 81.8% | 0.0% | 97.4k (39.6k–129.6k) | 22.37 | 0.560 | 1.000 |

## 3. Domain Matrix (`S1` Overcommit vs. `S4` Closed-Loop PM Control)

| Domain | S1 Win Rate | S4 Win Rate | Delta (pp) | S1 Median Cap (€) | S4 Median Cap (€) | S4 Mean CPI |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Software | 8.6% | 82.0% | +73.4 | 107,605 | 40,079 | 0.557 |
| Maschine | 0.0% | 81.6% | +81.6 | 76,644 | 73,636 | 0.525 |
| Anlage | 0.0% | 81.8% | +81.8 | 106,420 | 104,816 | 0.561 |
| Medizinprodukt | 12.6% | 82.0% | +69.4 | 100,788 | 127,592 | 0.596 |

## 4. Exact PCKP Branch-and-Bound vs. Heuristics

- **Instances Evaluated:** `1000`
- **Mean CoD Delivered:** PCKP `119.42` vs. WSJF `118.47` vs. MoSCoW `111.01` vs. FIFO `106.45`
- **Optimality Gap (Mean / P95):** vs. MoSCoW `8.02% / 30.90%` | vs. WSJF `0.94% / 6.12%`
- **Solver Latency (P50 / P95 / P99):** `58.0 us` / `383.8 us` / `1998.8 us`

## 5. Runtime & SIM-01 Determinism Audit

- **Roles Checked:** `14` | **Determinism Mismatches:** `0`
- **CPM P50:** `12.0 us` | **PCKP P50 / P99:** `58.0 / 1998.78 us`
- **Throughput:** `3649.4 sim-days/s` | **Verified Code Puzzles:** `135`
