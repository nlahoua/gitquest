# Engineering Management & Project Delivery Mathematical Transfer

**Commit & Co. (`gitquest`)** models software, hardware, plant-engineering, and regulated medical-device delivery as a coupled dynamical system of **capacity**, **queueing**, **scope prioritization**, and **cash-flow accounting**. Rather than abstracting project management into qualitative checklists, the simulation core (`lib/core/`) enforces deterministic mathematical invariants (`SIM-01`) that map directly to executive CTO/VP Engineering governance.

---

## 1. Domain Mapping: Simulation Core to Real-World Engineering Governance

| Governance Concept | Core Implementation | Mathematical / Operational Mechanism |
| --- | --- | --- |
| **Cash vs. Accrual Separation** | [finanz_cockpit.dart](../lib/core/finanz_cockpit.dart) (`FinanzCockpit`), [economy.dart](../lib/core/economy.dart) (`EngineState`, `LedgerEntry`) | Separates liquid cash (`kasse`), runway (`reichweiteTage`, critical below `warnTage = 30`), monthly accrual profit (`ergebnisMonat`), and earned receivables (`offeneForderungen`). |
| **Causal Cost Attribution** | [buchung_kette.dart](../lib/core/buchung_kette.dart) (`BuchungsKette`) | Every financial mutation records an immutable causal chain (`cause -> kette -> formula -> amount`), preventing "black-box" budget variance. |
| **Contract Risk Allocation** | [vertrag.dart](../lib/core/vertrag.dart) (`Abrechnungsart`) | Models `festpreis` (vendor absorbs overrun risk), `aufwand` (T&M with client ceiling), and `mischung` (fixed baseline + T&M change requests). |
| **Multi-Domain Complexity** | [projektart.dart](../lib/core/projektart.dart) (`Projektart`) | Distinguishes `software` (`fundamentAnzahl = 1`), `maschine` (`4`), `anlage` (`5`), and `medizinprodukt` (`6`), scaling coordination (`zeremonienFaktor`), defect remediation (`huerdenFaktor`), and external regulatory wait (`zulassungsWartezeitFaktor = 1.6`). |
| **Derived Capacity & Tension** | [kapazitaet.dart](../lib/core/kapazitaet.dart) (`Kapazitaet`, `Auslastung`, `teamKapazitaetProTag`, `kapazitaetMitKi`) | Replaces static velocity constants with demand-to-time ratios (`bedarfProTag = auftragsPunkte / projektTage`) and true daily team output including onboarding drag. |
| **Turnover & Brooks's Law** | [team.dart](../lib/core/team.dart) (`Team`, `Mitglied`, `Einarbeitung`) | Quantifies `Einarbeitung.verlorenePunkte` (`punkteProTag * tage * (1 - leistungsAnteil)`) and shows why high-churn junior staffing degrades net delivery despite lower hourly rates. |
| **Stochastic Plan Validation** | [monte_carlo.dart](../lib/core/monte_carlo.dart) (`MonteCarlo`, `SimSzenario`, `SimSpieler`) | Evaluates decision policies (`rusher`, `perfektionist`, `pragmatiker`, `gierig`, `zufall`) over fixed deterministic seed sequences against the live [EconomyEngine](../lib/core/economy_teil_engine.dart). |
| **Role-Aligned Observability** | [perspektive.dart](../lib/core/perspektive.dart) (`PerspektivenKatalog`), [kennzahlen.dart](../lib/core/kennzahlen.dart) (`KennzahlKatalog`) | Projects the same single source of truth onto 14 role perspectives across `RollenEbene.fuehrung`, `RollenEbene.leitung`, and `RollenEbene.umsetzung`. |

---

## 2. Core Quantitative Laws Verified by the Evaluation Pipeline

The Python evaluation suite in [analysis/evaluate.py](../analysis/evaluate.py) (documented in [analysis/README.md](../analysis/README.md)) validates five formal invariants across benchmark campaigns:

### 2.1 Precedence-Constrained Knapsack (PCKP) vs. Naive Heuristics
In sprint planning ([backlog.dart](../lib/core/backlog.dart)), stories carry Cost-of-Delay value, story-point effort (`3/5/8` derived from code churn via `sizeFromDiff`), and dependency DAGs (`voraussetzungen` from foundation stories such as architecture, chassis, electronics, or commissioning). Naive FIFO, MoSCoW, or unguided WSJF heuristics routinely pull leaf features without foundations, wasting capacity on blocked work. Exact Branch-and-Bound (`PCKP`) guarantees:

$$\text{CoD}_{\text{PCKP}} \ge \max(\text{CoD}_{\text{FIFO}},\; \text{CoD}_{\text{MoSCoW}},\; \text{CoD}_{\text{WSJF}}) - 10^{-6}$$

### 2.2 Earned Value Management (EVM) & Closed-Loop Control (`S0`–`S4`)
Across the five-tier ablation (`S0` Naive through `S4` Closed-Loop PM Control), every trajectory is audited for positive finite Cost Performance Index ($\text{CPI} > 0$), Schedule Performance Index ($\text{SPI} > 0$), and Estimate at Completion ($\text{EAC} \ge 0$), verifying that closed-loop EVM + dependency-aware planning (`S4`) dominates uncontrolled overcommitment (`S1`).

### 2.3 Brooks's Law & Kingman VUT Queueing Knee
- **Communication Overhead:** For team size $n$, pairwise coordination channels scale quadratically as $C(n) = \frac{n(n-1)}{2}$, creating a peak net-velocity envelope beyond which headcount additions reduce throughput.
- **Utilization Buffer Knee ($\rho = 0.85$):** Kingman's VUT queueing approximation shows wait-time amplification growing nonlinearly as utilization $\rho \to 1$. This provides the quantitative rationale for maintaining a 15% capacity buffer (`Auslastung.spuerbar` at `0.75` vs. `Auslastung.eng` at `0.95` and `Auslastung.unmoeglich` at `1.15` in [kapazitaet.dart](../lib/core/kapazitaet.dart)).

### 2.4 Multi-Domain & Regulatory Non-Linearity
As modeled in [szenario.dart](../lib/core/szenario.dart) and [projektart.dart](../lib/core/projektart.dart):
1. **Installed-Base Economics (`lebtVomBestand`):** In `anlage` and `medizinprodukt`, upfront delivery margin is secondary to operational recurring revenue—underpricing installation destroys lifetime value.
2. **External Regulatory Bottlenecks (`unterliegtRegulatorien`):** In `medizinprodukt`, `zulassungsWartezeitFaktor = 1.6` models authority review latency (CE/FDA) that cannot be compressed by adding engineers.

---

## 3. Executive Checklist for Applying This Model to Real Teams

1. **Instrument Causal Unit Economics:** Require every variance (rework, incident response, scope creep) to trace back to root cause (`BuchungsKette` discipline), separating cash runway from recognized revenue.
2. **Respect the 85% Utilization Knee:** Schedule sprints with explicit slack (`15–25%`) so unplanned hurdles do not trigger cascading schedule slips and rework penalties.
3. **Price Contracts to Scope Uncertainty:** Avoid `festpreis` commitments when requirements or hardware/regulatory dependencies are unresolved; use `mischung` (fixed core + T&M extensions).
4. **Account for Onboarding Drag Before Hiring:** Model the `Einarbeitung` dip and $\binom{n}{2}$ coordination tax explicitly before adding engineers late in a delivery window.

---

*Related documents: [Architecture Decision Records](design-decisions.md) · [Empirical Lessons Learned](lessons-learned.md) · [Economy Model Specification](oekonomie/modell.md)*
