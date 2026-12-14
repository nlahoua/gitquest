# Commit & Co. (GitQuest)

[![CI](https://github.com/nlahoua/gitquest/actions/workflows/ci.yml/badge.svg)](https://github.com/nlahoua/gitquest/actions/workflows/ci.yml)
[![Tests](https://github.com/nlahoua/gitquest/actions/workflows/test-matrix.yml/badge.svg)](https://github.com/nlahoua/gitquest/actions/workflows/test-matrix.yml)
[![Web App](https://github.com/nlahoua/gitquest/actions/workflows/pages.yml/badge.svg)](https://nlahoua.github.io/gitquest/)
[![Live Browser Demo](https://img.shields.io/badge/Live_Demo-Browser_Web_Edition-009E73?logo=googlechrome&logoColor=white)](https://nlahoua.github.io/gitquest/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Flutter](https://img.shields.io/badge/Flutter-3.47.7-02569B?logo=flutter)

> **Jira shows what is open; Commit & Co. computes what it costs, schedules the critical path, and proves the financial outcome.**

**Commit & Co. (`gitquest`)** is a deterministic, zero-plugin **Flutter (Android + Live Browser Web Edition)** engineering management simulation and interactive coding academy. Built on a strict pure-Dart kernel ([`lib/core/`](lib/core/)), it couples **double-aspect cash vs. accrual accounting (`§ 17 / § 19 InsO`)**, **14 C-level-to-IC executive role lenses**, **135 executable coding challenges (`Python`, `Node.js`, `Dart`, `Git`)**, and **five Operations-Research & Project Management solvers (`CPM/PERT`, `Reinertsen WSJF + Exact 0/1 PCKP`, `Earned Value Management`, `Brooks's Law / Kingman VUT & DORA`, `Backlog Monte-Carlo`)**.

---

## Showcase Media & Live Browser Edition

- **Live Browser Edition:** [**`https://nlahoua.github.io/gitquest/`**](https://nlahoua.github.io/gitquest/) (zero-plugin Flutter Web build with `dart:js_interop` `localStorage`/`sessionStorage` persistence and desktop mouse/trackpad scroll).

![Commit & Co. Preview](docs/media/gitquest_preview.gif)

- **Preview GIF ([`docs/media/gitquest_preview.gif`](docs/media/gitquest_preview.gif)):** *How captured:* Deterministic 4-scene Flutter capture (`Roboto` + `JetBrainsMono` + `MaterialIcons` via [`tool/rundgang/showcase_media_test.dart`](tool/rundgang/showcase_media_test.dart)), cycling through Desktop Browser Edition, CTO Role Dashboard, WSJF + Exact `0/1-PCKP` Sprint Planning, and EVM/CPM/Git-Flow Analytics.
- **Live Application Captures:** *How captured:* Direct Flutter render-boundary captures (`docs/media/01..04_*.png`) at Day 0–38 of deterministic simulation runs:

| Browser Web Edition (`1280×720`) | CTO Role Dashboard (`6` KPIs) | OR Sprint Optimizer (`WSJF + 0/1 PCKP`) | EVM, CPM Slack & 5-Lane Git Flow |
|---|---|---|---|
| ![Browser Web Edition](docs/media/03_browser_web_edition.png) | ![CTO Role Dashboard](docs/media/01_cto_role_dashboard.png) | ![WSJF & PCKP Planning](docs/media/02_wsjf_cpm_planning.png) | ![EVM & Git Flow](docs/media/04_evm_analytics_gitflow.png) |

---

## Measured — CTO Algorithmic & Empirical Audit (`N = 10,000` Simulations)

Every figure below is reproducible from committed benchmark datasets ([`data/measured/20261213_pm_benchmark/`](data/measured/20261213_pm_benchmark/)), processed statistical summaries ([`data/processed/summary.md`](data/processed/summary.md)), and the 5-gate evaluator ([`docs/evaluation.md`](docs/evaluation.md)).

![Scenario Ablation Overview](docs/assets/eval_scenario_overview.png)

| Metric | Measured Result | Conditions & `n` (`2026-12-13`, `synthetic=false`) | Evidence |
|---|---|---|---|
| **Closed-Loop PM (`S4`) vs. Overcommit (`S1`)** | **`81.8%`** vs. `5.3%` win rate (**`+76.5 pp`**) | `N = 10,000` (`5` policies × `4` domains × `500` seeds, `1,479,530` sim-days) | [`summary.md`](data/processed/summary.md) |
| **Schedule Delay Reduction (`S4` vs. `S1`)** | **`22.37 d`** vs. `56.67 d` (**`-60.5%` delay**) | Cross-domain mean across `Software`, `Maschine`, `Anlage`, `Medizinprodukt` | [`ablation_campaign.csv`](data/measured/20261213_pm_benchmark/ablation_campaign.csv) |
| **Cross-Domain `S4` Win Consistency** | `82.0%` SW · `81.6%` Mach · `81.8%` Plant · `82.0%` Med | vs. `0.0%–12.6%` under `S1` FIFO overcommit (`n = 500` / cell) | [`eval_evm_timeseries_campaign.png`](docs/assets/eval_evm_timeseries_campaign.png) |
| **Exact `0/1-PCKP` Dominance & Gap** | **`0` violations**; beats `MoSCoW` (`-8.02%` / `-30.90%` `P95`) | `n = 1,000` DAGs (`N <= 60`), beats `WSJF-Greedy` (`-0.94%` / `-6.12%` `P95`) | [`knapsack_vs_heuristics.csv`](data/measured/20261213_pm_benchmark/knapsack_vs_heuristics.csv) |
| **OR Solver Tail Latency (`P50` / `P99`)** | `CPM` **`12.0 us` / `106.0 us`** · `PCKP` **`58.0 us` / `1,998.8 us`** | `EVM P50 = 49.0 us`; sub-`2 ms` interactive budget on `N <= 60` DAGs | [`runtime_determinism_audit.json`](data/measured/20261213_pm_benchmark/runtime_determinism_audit.json) |
| **Role-Lens Determinism (`ROL-03`)** | **`0 / 14` divergences** across `100`-day simulation | Bit-exact capital, quality, debt, valuation & ledger across all `14` roles | [`runtime_determinism_audit.json`](data/measured/20261213_pm_benchmark/runtime_determinism_audit.json) |
| **Automated Plausibility & Academy Audit** | **`5 / 5`** Python plausibility gates · **`135 / 135`** code puzzles | `3,649.4` sim-days/s throughput; `Wasm dry run` clean (`build/web`) | [`evaluation.md`](docs/evaluation.md) |

![Exact PCKP vs Heuristics](docs/assets/eval_knapsack_cpm_pareto.png)

---

## Project Management Theory → Software Engineering Transfer

Commit & Co. translates formal Project Management and Operations-Research theory into deterministic, testable code ([`docs/pm-transfer.md`](docs/pm-transfer.md)):

| PM / OR Framework | Core Mathematical Model | Implementation (`lib/core/`) | Measured Engineering Impact |
|---|---|---|---|
| **CPM & PERT 3-Point Scheduling** | Kahn topological sort, Forward/Backward pass ($ES, EF, LS, LF, TF, FF$), $\mu = \frac{O+4M+P}{6}$, $\sigma_{\text{CP}}$, $P(T \le T_{\text{plan}})$ | [`CpmPertNetzplan`](lib/core/pm_algorithmen.dart) | Exposes critical-path bottlenecks & $P_{50}/P_{85}/P_{95}$ completion risk in `12.0 us` (`P50`) |
| **Reinertsen WSJF + Exact `0/1-PCKP`** | $\text{WSJF} = \frac{\text{BV} + \text{TC}(TF) + \text{OE}_{\text{DAG}}}{p_i}$, 2-word 30-bit Branch-and-Bound + LP upper bound | [`WsjfKnapsackOptimierer`](lib/core/pm_algorithmen.dart) | Eliminates `8.02%` mean (`30.90%` `P95`) CoD loss of MoSCoW heuristics (`0` violations) |
| **Earned Value Management (ANSI/EIA-748)** | Time-phased $PV, EV, AC$ (`erfolg`-accrual ledger), $CPI, SPI, EAC_{\text{komp}}, VAC, TCPI$ | [`EarnedValueAnalyse`](lib/core/pm_algorithmen.dart) | Separates short-term cash spikes (`S1` `CPI 0.383`) from earned delivery value (`S4` `CPI 0.560`) |
| **Brooks's Law & Mentoring J-Curve** | $K(n) = \frac{n(n-1)}{2}$, $\phi(n) = \max(0.35, 1 - \kappa K(n))$, senior mentoring drain & $t_{\text{amortisation}}$ | [`TeamFlowDynamik`](lib/core/pm_algorithmen_teil_flow.dart) | Proves why adding staff late in a project temporarily drops net velocity (`eval_brooks_kingman_roofline.png`) |
| **Kingman VUT & Little's Law** | $W_q(\rho) = \frac{\rho}{1-\rho}\frac{c_a^2+c_s^2}{2}\tau_0$, $L = \lambda W$, flow efficiency $\tau_0 / W(\rho)$ | [`TeamFlowDynamik`](lib/core/pm_algorithmen_teil_flow.dart) | Quantifies **`7.23x`** queueing blow-up between `85%` agile buffer & `98%` overcommit |
| **DORA Four Keys & Git Flow DAG** | 5-lane branch topology, deploy frequency, lead time, `CFR`, `MTTR`, `Elite..Low` tiering | [`GitFlow`](lib/core/git_flow.dart), [`DoraMetriken`](lib/core/pm_algorithmen_teil_flow.dart) | Prevents `> 10` commits/feature regressions and maps live repo telemetry to DORA tiers |
| **Double-Aspect Accounting (`§ 17 / § 19 InsO`)** | `(kasse, erfolg)` separation: provisions (`altBug`), linear 30d capex depreciation, debt interest | [`EconomyEngine`](lib/core/economy.dart), [`Firmenakte`](lib/core/firmenakte.dart) | Exposes liquidity vs. P&L illusions and tech-debt vs. financial-debt insolvency |
| **Executive Role Lenses & Escalation** | `14` roles (`CEO..Junior`) over `37` KPIs, `<= 6` tiles, `<= 12` tappable elements, deadline escalation | [`PerspektivenKatalog`](lib/core/perspektive.dart), [`LagebildRechner`](lib/core/lagebild.dart) | Orders cognitive overload without altering simulation determinism (`0/14` divergences) |

![Brooks and Kingman Roofline](docs/assets/eval_brooks_kingman_roofline.png)

---

## Architecture

```mermaid
flowchart LR
    CORE["lib/core (Pure Dart, ARC-02 / SIM-01): EconomyEngine, CpmPertNetzplan, WsjfKnapsackOptimierer, EarnedValueAnalyse, TeamFlowDynamik, GitFlow"]
    SPIEL["lib/spiel (ChangeNotifier & Platform Dispatch): SpielSitzung, SpielShell, AppPfade"]
    PLAT["Conditional Persistence & HTTP: dart:io (.tmp/.bak) vs. dart:js_interop (localStorage/fetch)"]
    UI["lib/ui & lib/render: 14 Role Dashboards, 25 Tool Subtabs, CustomPainter Charts & 5-Lane Git DAG"]
    OUT["Dual Targets: Android (.apk / .aab) + Live Browser Web PWA (nlahoua.github.io/gitquest)"]

    CORE --> SPIEL
    SPIEL --> PLAT
    SPIEL --> UI
    UI --> OUT
```

- **Strict Layer & Determinism Guards:** Enforced in CI via [`architektur_schichten_test.dart`](test/unit/architektur_schichten_test.dart) (`lib/core/` imports zero UI/Flutter widgets), [`architektur_erreichbarkeit_test.dart`](test/unit/architektur_erreichbarkeit_test.dart) (100% import reachability + `<= 1,500` LOC/file), and `500`-run Monte-Carlo balance gates ([`bal01_balance_gate_test.dart`](test/business/bal01_balance_gate_test.dart)).
- **Zero-Plugin Policy:** Runtime `pubspec.yaml` depends **only** on `flutter` and `path_provider`, avoiding third-party state, chart, HTTP, or storage plugins; Web persistence and LLM transport compile cleanly via conditional `dart:js_interop` imports.

---

## What Was Hard

- **Solving Precedence-Constrained `0/1-PCKP` Across `56`-Item Backlogs on Both 64-Bit VM & 32-Bit Web JS:** An initial `n <= 32` Branch-and-Bound threshold fell back to greedy WSJF on `Backlog.alle` (`56` items), causing `8 / 1,000` dominance violations against FIFO (`software_96`). Upgrading to two `30`-bit integer word masks (`n <= 60`) with WSJF-greedy warm-start and fractional LP upper-bound pruning eliminated all `8` violations (`0 / 1,000`) at `58.0 us` median latency while remaining 100% safe against JS 32-bit bitwise truncation ([`docs/design-decisions.md`](docs/design-decisions.md)).
- **Zero-Plugin Flutter Web Persistence & HTTP Redaction:** Six files across `lib/core`, `lib/render`, and `lib/spiel` originally imported `dart:io` directly. Splitting file I/O and LLM HTTP into conditional `*_io.dart` (atomic `.tmp`/`.bak` files) and `*_web.dart` (`dart:js_interop` `localStorage`/`sessionStorage`/`fetch` with 256 KB caps and Bearer token redaction) unlocked `flutter build web --release` and `Wasm dry run` without adding a single plugin.
- **Exposing Overcommit Cash Illusions via Closed-Loop EVM:** Naive `-schnell` overcommit (`S1`) yields `100.3k €` median short-term cash yet wins only `5.3%` of projects because schedule delay averages `56.67 d` (`> 20%` gate). Coupling `EarnedValueAnalyse` (`CPI 0.560` vs `0.383`) with `WsjfKnapsackOptimierer` and continuous quality reviews lifts cross-domain wins to `81.8%` ([`docs/lessons-learned.md`](docs/lessons-learned.md)).

---

## Quickstart

### 1. Live Browser Edition & Local Web Build

- **Play Live Online:** [**`https://nlahoua.github.io/gitquest/`**](https://nlahoua.github.io/gitquest/)
- **Build & Serve Locally:**
  ```bash
  git clone https://github.com/nlahoua/gitquest.git && cd gitquest
  flutter pub get
  flutter build web --release
  python tool/serve_web.py --port 8080 --dir build/web
  # Open http://localhost:8080 in any desktop or mobile browser
  ```

### 2. Developer Setup, Pre-Commit Hook & Full Verification Suite

- **Prerequisites:** Flutter `3.47.7` (Dart `3.13.5`, pinned in [`.fvmrc`](.fvmrc)) and Python `>= 3.10` with `Pillow>=10.0.0`.
- **Pre-Commit Hook (Formatting):** Enable automatic formatting checks before every commit (`QS-14`):
  ```bash
  git config core.hooksPath .githooks
  ```

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze lib test tool
dart run tool/pruefe_raetsel.dart
dart run tool/lern_gate_check.dart
flutter test
```

### 3. Reproduce the `10,000`-Run Benchmark & Evaluation Charts

```bash
dart run tool/pm_benchmark_campaign.dart --out data/measured/20261213_pm_benchmark
python analysis/evaluate.py --input data/measured/20261213_pm_benchmark --out-processed data/processed --out-assets docs/assets
python -m unittest discover -s tests/python -v
python tools/check_brand_and_secrets.py && python tools/check_links.py
```

---

## Known Limitations

- **Discrete Daily Simulation Tick:** Calendar time advances in 1-day discrete steps; intraday context-switching and sub-day continuous queueing are modeled analytically via `TeamFlowDynamik.kingmanKurve` rather than sub-hour event queues.
- **Exhausted Non-Software Backlogs in Multi-Month Campaigns:** `PlanungsZyklus.backlogFuer` generates infinite `wartungsStories` only for `Projektart.software` by default; `pm_benchmark_campaign.dart` supplies maintenance sprints when hardware/plant/medtech backlogs complete early and applies `ProjektartWerte.bestandsErtrag` upon commissioning.
- **Client-Side Web Storage Scope:** On the Browser Edition, game saves and campaign records persist in `window.localStorage` and optional LLM API tokens live in `window.sessionStorage` (cleared on tab close) with no server-side sync.
- **CI Golden Font Parity:** Pixel-exact widget goldens (`test/golden/`) require Linux `fonts-dejavu` and `fonts-liberation` (tagged `golden` and skipped locally on Windows/macOS via [`dart_test.yaml`](dart_test.yaml), executed in GitHub Actions).

---

## Documentation & License

[`docs/evaluation.md`](docs/evaluation.md) · [`docs/pm-transfer.md`](docs/pm-transfer.md) · [`docs/design-decisions.md`](docs/design-decisions.md) · [`docs/lessons-learned.md`](docs/lessons-learned.md) · [`docs/oekonomie/modell.md`](docs/oekonomie/modell.md) · [`docs/PlayStore-Deployment-Automation.md`](docs/PlayStore-Deployment-Automation.md) · [`analysis/README.md`](analysis/README.md) · [`docs/datenschutz.md`](docs/datenschutz.md) · [`CONTRIBUTING.md`](CONTRIBUTING.md) · [`CHANGELOG.md`](CHANGELOG.md)

Licensed under the [**MIT License**](LICENSE) (`Copyright (c) 2026 Lahouague Nizar`). Bundled *JetBrains Mono* font is licensed under SIL OFL 1.1 (`assets/fonts/OFL.txt`).
