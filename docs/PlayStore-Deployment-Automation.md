# Google Play Store Deployment & Closed-Loop Automation

Diese Dokumentation beschreibt die automatisierte Auslieferung von **Commit & Co.** (`de.commitco.gitquest`) in den Google Play Store sowie den täglichen Feedback-Loop von Play-Store-Kommentaren bis zur neuen App-Version.

## 1. Übersicht der Closed-Loop-Pipeline

```mermaid
flowchart LR
    A["Täglicher Cron (06:00 UTC)<br/>play-reviews-sync.yml"] -->|"reviews.list + Triage"| B["GitHub Issue<br/>(play-review + agent-ready)"]
    B -->|"auto-implement-issue.yml"| C["Feature-Branch + Gemini CLI<br/>+ lokale Testpyramide"]
    C -->|"Policy-Guardrail + PR"| D["Auto-Merge auf main<br/>(nur Low/Medium Risk)"]
    D -->|"auto-release-on-merge.yml"| E["Version + versionCode Bump<br/>& Git-Tag vX.Y.Z"]
    E -->|"workflow_call -> release.yml"| F["Signiertes .aab bauen &<br/>in Play Track deployen"]
    F -->|"reply_play_reviews.py"| G["Antwort auf Play-Kommentar<br/>(play-replied)"]
```

## 2. Bereits eingerichtete Repository-Automatisierung

- **Upload-Keystore & Signatur**: `KEYSTORE_BASE64`, `KEY_ALIAS`, `KEY_PASSWORD`, `STORE_PASSWORD` sind als Repository-Secrets hinterlegt; `release.yml` signiert `.apk` und `.aab` und verifiziert mit `apksigner`, dass kein Debug-Zertifikat verwendet wurde (`BAU-07`).
- **Account- & Release-Variablen**:
  - `PLAY_DEVELOPER_EMAIL = lahouaguen@gmail.com`
  - `PLAY_PACKAGE_NAME = de.commitco.gitquest`
  - `PLAY_RELEASE_TRACK = internal` (sicherer Standard; umstellbar auf `production` oder über `PLAY_AUTO_PROMOTE_PRODUCTION=true` mit Staged Rollout `0.10`)
  - `PLAY_AUTO_MERGE_ENABLED = true`
  - `PLAY_AUTO_REPLY_REVIEWS = true`
- **Sicherheits-Guardrails (`tools/check_auto_pr_policy.py`)**:
  - Untrusted Play-Store-Texte werden bereinigt und strukturiert gekapselt.
  - Automatische PRs dürfen **keine** sensiblen Pfade verändern (`.github/workflows/`, `android/app/build.gradle.kts`, `AndroidManifest.xml`, `lib/core/economy*`, `pubspec.yaml`, Security-/Automation-Skripte). Solche PRs bekommen `needs-human-review` statt Auto-Merge.
  - Jeder PR muss `dart format`, `flutter analyze lib test tool`, alle `smoke`-, `unit`-, `widget`- und 88 `business`-Balance-Tests sowie den Hygiene- und Link-Scan bestehen.

## 3. Einmalige Einrichtung in der Google Play Console (`lahouaguen@gmail.com`)

Google verlangt genau **drei einmalige** Konten-/Console-Schritte, bevor der Vollautomatismus scharf geschaltet wird:

1. **Allererstes `.aab` einmalig manuell in der Play Console hochladen**:
   - Aus dem GitHub-Actions-Lauf von `Release (APK & Play Store AAB)` das Artefakt `CommitCo-Release` (`CommitCo-v0.3.0.aab`) herunterladen und in der Google Play Console (`lahouaguen@gmail.com`) unter **Testen → Interner Test** einmalig als ersten Build hochladen (App-Signatur durch Google Play aktivieren).
2. **Service Account anlegen & als GitHub Secret `PLAY_SERVICE_ACCOUNT_JSON` speichern**:
   - In Google Cloud (selbes Google-Konto `lahouaguen@gmail.com`) die **Google Play Android Developer API** aktivieren, einen Service Account erstellen, einen JSON-Schlüssel erzeugen und in der Play Console unter **Nutzer und Berechtigungen** einladen (*Releases verwalten* + *Auf Rezensionen antworten*).
   - Danach einmalig setzen:
     ```bash
     gh secret set PLAY_SERVICE_ACCOUNT_JSON --repo nlahoua/gitquest < service-account.json
     ```
3. **Gemini API Key fuer autonome PR-Umsetzung hinterlegen**:
   - Für den Coding-Agent-Workflow (`auto-implement-issue.yml`) einmalig setzen:
     ```bash
     gh secret set GEMINI_API_KEY --repo nlahoua/gitquest
     ```

## 4. Von `internal` auf `production` mit minimalem Eingriff

Sobald `internal` reibungslos läuft, lässt sich die schrittweise Auslieferung ohne Codeänderung über Repository-Variablen aktivieren:

```bash
gh variable set PLAY_AUTO_PROMOTE_PRODUCTION --repo nlahoua/gitquest --body "true"
gh variable set PLAY_PRODUCTION_ROLLOUT_FRACTION --repo nlahoua/gitquest --body "0.10"
```

Damit landet jedes verifizierte Play-Feedback-Update automatisch zuerst im Internal-Test und zusätzlich als 10-%-Staged-Rollout in Production.
