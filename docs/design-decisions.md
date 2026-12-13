# Architecture Decision Records (ADRs)

This document captures the foundational architectural decisions governing **Commit & Co. (`gitquest`)**, linking each design constraint to its concrete module boundaries and verification gates.

---

## ADR-001: Pure-Dart Headless Core & Strict 4-Layer Separation (`ARC-02`)

- **Context:** Mixing simulation math with Flutter `Widget` trees prevents fast Monte-Carlo sweeps, headless CLI calibration, and deterministic regression testing.
- **Decision:** Split `lib/` into four strictly ordered layers:
  1. `lib/core/` — Pure Dart domain engine (`EconomyEngine`, `Kapazitaet`, `Backlog`, `ScrumPlan`, `MonteCarlo`, `PerspektivenKatalog`, `CodeRaetselKatalog`). Zero `package:flutter` UI imports, with only two explicitly documented platform abstraction ports (`barrierefreiheit.dart`, `feedback_kanal.dart`).
  2. `lib/ui/` — Design-system tokens (`lib/ui/tokens/`) and reusable game components (`lib/ui/komponenten/`).
  3. `lib/render/` — Custom painters, isometric office scene (`buero_szene_iso.dart`), skins, and role dashboards (`rollen_dashboard.dart`).
  4. `lib/spiel/` — Application shell (`SpielShell`), session state (`SpielSitzung`), persistence (`app_pfade.dart`), and tick lifecycle (`spieltag.dart`).
- **Consequences:** All headless benchmarks (`tool/simulation_*.dart`) and business gates execute in milliseconds without a UI harness, enforced by `architektur_erreichbarkeit_test.dart`.

---

## ADR-002: Strict Seeded Determinism Across Engine, Simulation, and Academy (`SIM-01`)

- **Context:** Reproducible learning outcomes, golden tests, and scientific ablation campaigns require zero non-deterministic drift across platforms and runs.
- **Decision:** Prohibit `DateTime.now()` and unseeded `Random()` inside `lib/core/`.
  - Monte-Carlo sweeps ([monte_carlo.dart](../lib/core/monte_carlo.dart)) derive seeds deterministically (`k * prime + offset`).
  - Team onboarding/attrition ([team.dart](../lib/core/team.dart)) and Scrum calendars ([scrum.dart](../lib/core/scrum.dart)) are pure functions of day index and role metadata.
  - Code puzzle selection ([code_raetsel_katalog.dart](../lib/core/code_raetsel_katalog.dart)) uses seeded selection (`CodeRaetselKatalog.waehle`) tracked against solved IDs in the save state.
- **Consequences:** The evaluation audit in [analysis/evaluate.py](../analysis/evaluate.py) enforces `determinism_mismatches == 0` across all 14 roles in [PerspektivenKatalog](../lib/core/perspektive.dart).

---

## ADR-003: Derived Capacity & Dynamic Tension Instead of Hardcoded Velocity

- **Context:** A fixed sprint velocity (`3.2 P/day`) caused 90-day backlogs to drain by Sprint 3, eliminating trade-off pressure.
- **Decision:** Derive required daily throughput from contract demand and schedule (`Kapazitaet.bedarfProTag` in [kapazitaet.dart](../lib/core/kapazitaet.dart)) and compute actual team output via `teamKapazitaetProTag` and `kapazitaetMitKi` over daily `Team.leistungAmTag(t)` trajectories.
- **Consequences:** Staffing choices (`Rolle`), turnover, onboarding periods (`Einarbeitung`), and AI subscriptions (`KiAbo`) have direct, measurable schedule and margin impacts.

---

## ADR-004: Causal Double-Faceted Ledger & Calibrated Cost Paths (`OEK-03`, `OEK-14`)

- **Context:** Collapsing cash, profit, and technical debt into a single scalar obscured liquidity crises and let players "buy" revenue via bug fixes or refactoring.
- **Decision:**
  - Record every financial event as an immutable [LedgerEntry](../lib/core/economy.dart) rendered with its full provenance via [BuchungsKette](../lib/core/buchung_kette.dart).
  - Separate liquidity (`kasse`), runway (`reichweiteTage`), and accrual profit (`ergebnisMonat`) in [FinanzCockpit](../lib/core/finanz_cockpit.dart).
  - Restrict interest (`techDebtZins / 365`) to financial debt rather than technical debt (`OEK-05`), and remove direct cash rewards from bug fixes/refactoring (`OEK-12`).
  - Calibrate the unstaffed fallback cost block (`tagesFixkosten = 820.0`) between `460.0` (2.0% insolvency) and full-team payroll (`1254.0`, 58% insolvency) to preserve a balanced `15–25%` baseline risk envelope.
- **Consequences:** Every monetary delta is auditable in the UI and in headless CSV exports.

---

## ADR-005: Dependency-Minimal Tooling & Pure-Pillow Publication Charts

- **Context:** Heavy Python scientific stacks (`matplotlib`, `pandas`, `scipy`) slow down CI setup and introduce binary wheel fragility across Windows/Linux environments.
- **Decision:** Implement [analysis/evaluate.py](../analysis/evaluate.py) using only Python 3 stdlib (`csv`, `json`, `math`, `statistics`) plus `Pillow>=10.0.0` ([analysis/requirements.txt](../analysis/requirements.txt)), rendering `1600x920` Okabe-Ito colorblind-safe PNGs directly via `ImageDraw`. Similarly, implement local Web/WASM previewing in [tool/serve_web.py](../tool/serve_web.py) using stdlib `http.server`.
- **Consequences:** Evaluation and chart generation complete in under 2 seconds with minimal installation footprint and deterministic pixel output.

---

## ADR-006: Atomic Save Persistence & Network Secret Redaction (`SPS-05`, `SIC-01`)

- **Context:** Mobile lifecycle interruptions can corrupt JSON save files during writes, and optional LLM advisor HTTP errors could expose bearer tokens in logs.
- **Decision:** Write save states (`SpielSitzung`, `SpielerProfil`) atomically with `.bak` fallback recovery (`SPS-05`), cap advisor HTTP payloads at 256 KB with end-to-end stream timeouts, and redact authorization headers/tokens in error surfaces (`SIC-01`), backed by repository-wide secret scanning in [tools/check_brand_and_secrets.py](../tools/check_brand_and_secrets.py).
- **Consequences:** Zero silent state corruption on crash and zero credential leakage across logs or tracked files.

---

*Related documents: [PM Mathematical Transfer](pm-transfer.md) · [Empirical Lessons Learned](lessons-learned.md) · [Contributing Guide](../CONTRIBUTING.md)*
