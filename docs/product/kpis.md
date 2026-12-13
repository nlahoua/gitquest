# KPIs & Erfolgskriterien

Quelle: *Commit & Co. – Konzept & Anforderungen*, Stand 24.09.2026 (S. 11, 17).

## North Star Metric

> **Wöchentlich aktive Firmen** — Teams mit mindestens **einem Besuch** und **einer Entscheidung** pro Woche.

Eine „Entscheidung" ist eine bewusste Spielhandlung: Investition (ENT-01), Strategiewahl (ENT-02) oder Ereignis-Reaktion (ENT-03). Passives Öffnen zählt nicht.

## Kern-KPIs

| KPI | Zielwert | Messpunkt |
|---|---|---|
| **Aktivierung** — Zeit bis zur ersten Firma | **< 5 Minuten** | Onboarding (INT-03/INT-04) bis erste Firmenansicht (PER-02) |
| **Bindung** — Teams nach 12 Wochen noch aktiv | **≥ 20 %** | Kohortenanalyse |
| **Umsatz** — Conversion Free → Team | **4 %** | Abrechnung (MON-02) |
| **Umsatz** — Net Revenue Retention | **≥ 100 %** | Abrechnung (MON-02) |

## Go/No-Go-Schwellen (12.04.2027)

Entscheidung über Phase 2 nach **8 Wochen Beta** (15.02.2027 → 12.04.2027).

| Kriterium | Schwelle |
|---|---|
| Teams nach 4 Wochen noch wöchentlich aktiv | **≥ 30 %** |
| Teams, die den Quartalsbericht in der Retro nutzen | **≥ 40 %** |
| Teams, die Badge **oder** Bericht teilen | **≥ 10 %** |
| Beta-Teams, die das bezahlte Founding-Angebot annehmen | **≥ 5 %** |
| Zustimmung der Entwickler:innen („keine Überwachung") | **≥ 70 %** |

## Bekannte Inkonsistenz

Das Kriterium „Badge **oder** Bericht teilen (≥ 10 %)" referenziert **WAC-01 (README-Badge)**.
Dieses Feature setzt einen öffentlich erreichbaren Badge-Endpoint voraus — also Server/Webhooks.

Mit **ADR-0001 (Mobile-only-App, kein Web-Backend, keine Webhooks)** entfällt dieser Pfad.
Damit hängt ein Go/No-Go-Kriterium an einem bewusst gestrichenen Feature.

**Zu klären vor dem Go/No-Go:** Entweder
- (a) Kriterium auf „Bericht teilen" reduzieren (BER-03, in-App-Teilung — bleibt möglich), oder
- (b) ADR-0001 für einen Badge-Endpoint revidieren.

Dieser Punkt ist als Entscheidung offen, nicht als Implementierungsauftrag.
