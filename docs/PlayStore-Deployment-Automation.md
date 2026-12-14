# How-To: Deployment über GitHub CI/CD (Web & Google Play Store)

Dieses How-To dokumentiert die vollständig über **GitHub Actions (CI/CD)** laufende Auslieferung von **Commit & Co.** (`de.commitco.gitquest`) — sowohl für die **Web-Edition (GitHub Pages)** als auch für den **Google Play Store (Android `.aab`)** inklusive täglichem Review-zu-Issue-zu-Release-Closed-Loop.

---

## 1. Übersicht der GitHub-CI/CD-Pipeline

```mermaid
flowchart LR
    A["Täglicher Cron (06:00 UTC)<br/>play-reviews-sync.yml"] -->|"reviews.list + Triage"| B["GitHub Issue<br/>(play-review + agent-ready)"]
    B -->|"auto-implement-issue.yml"| C["Feature-Branch + Gemini CLI<br/>+ lokale Testpyramide"]
    C -->|"Policy-Guardrail + PR"| D["Auto-Merge auf main<br/>(nur Low/Medium Risk)"]
    D -->|"auto-release-on-merge.yml"| E["Version + versionCode Bump<br/>& Git-Tag vX.Y.Z"]
    E -->|"workflow_call → release.yml"| F["Signiertes .aab bauen &<br/>in Play Track deployen"]
    F -->|"reply_play_reviews.py"| G["Antwort auf Play-Kommentar<br/>(play-replied)"]
    H["Push auf main"] -->|"pages.yml"| I["Live Web-App<br/>GitHub Pages"]
```

---

## 2. Trigger-Matrix: Wann deployt GitHub CI was?

| Auslöser | Workflow | Automatische Aktionen in GitHub CI |
|---|---|---|
| Jeder Push / PR auf `main` | [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) & [`.github/workflows/test-matrix.yml`](../.github/workflows/test-matrix.yml) | Vollständiges Quality-Gate (`dart format`, `flutter analyze`, Unit-/Widget-/88 Business-Gates, Goldens, Python-Tests, Hygiene- & Link-Audit). |
| Jeder Push auf `main` | [`.github/workflows/pages.yml`](../.github/workflows/pages.yml) | Baut die Browser-Version (`flutter build web --release`) und deployt sie live auf `https://nlahoua.github.io/gitquest/`. |
| Täglich `06:00 UTC` *(oder manuell)* | [`.github/workflows/play-reviews-sync.yml`](../.github/workflows/play-reviews-sync.yml) | Liest Google-Play-Kommentare via `androidpublisher` v3 (`tools/sync_play_reviews.py`), dedupliziert per `play-review-id`, klassifiziert per Gemini API und erstellt GitHub Issues (`play-review`, `agent-ready` bzw. `needs-human-review`). |
| Label `agent-ready` am Issue | [`.github/workflows/auto-implement-issue.yml`](../.github/workflows/auto-implement-issue.yml) | Erstellt Branch `auto/play-review-<nr>`, setzt die Änderung per `@google/gemini-cli` um, erzwingt alle Tests + Policy-Guardrail (`tools/check_auto_pr_policy.py`), öffnet einen PR und aktiviert `auto-merge`. |
| Merge eines Play-Review-PRs auf `main` | [`.github/workflows/auto-release-on-merge.yml`](../.github/workflows/auto-release-on-merge.yml) | Erhöht über `tools/bump_version.py` synchron `pubspec.yaml`, `tool/version.txt`, Android-`versionCode` und `fastlane/metadata/android/`-Changelogs, erstellt Tag `vX.Y.Z` und ruft `release.yml` auf. |
| Tag `v*`, `auto-release` oder `workflow_dispatch` | [`.github/workflows/release.yml`](../.github/workflows/release.yml) | Führt `flutter test` aus, signiert `.apk` & `.aab` (`KEYSTORE_BASE64`), prüft die Signatur per `apksigner`, erstellt ein GitHub Release, lädt `.aab` via `PLAY_SERVICE_ACCOUNT_JSON` in den Google Play Store hoch und beantwortet geschlossene Play-Feedback-Issues (`tools/reply_play_reviews.py`). |

> **Schutz vor ungewollten Releases:** Ein regulärer Entwickler-Push auf `main` deployt automatisch die Web-Edition und führt die CI-Tests aus, löst aber **kein** Play-Store-Release aus. Ein Android-/Play-Store-Deployment über GitHub CI erfolgt gezielt bei gemergten `play-review`-PRs, beim Pushen eines `v*`-Tags oder per manuellem *Run workflow*.

---

## 3. Eingerichteter Setup-Stand (Repository & Konten)

- **GitHub Repository Secrets (`nlahoua/gitquest`)** — alle 6 Secrets eingerichtet:
  - Release-Signatur: `KEYSTORE_BASE64`, `KEY_ALIAS`, `KEY_PASSWORD`, `STORE_PASSWORD`
  - Play-Store-API & Review-Sync: `PLAY_SERVICE_ACCOUNT_JSON` (`gitquest-play-deploy@commitco-gitquest.iam.gserviceaccount.com` im Projekt `commitco-gitquest`, `androidpublisher.googleapis.com` aktiv, in der Play Console unter *Nutzer & Berechtigungen* aktiv)
  - Coding-Agent & Triage: `GEMINI_API_KEY`
- **GitHub Repository Variables**:
  - `PLAY_DEVELOPER_EMAIL = lahouaguen@gmail.com`
  - `PLAY_PACKAGE_NAME = de.commitco.gitquest`
  - `PLAY_RELEASE_TRACK = internal`
  - `PLAY_AUTO_PROMOTE_PRODUCTION = false` *(Standard: sicher im `internal`-Track)*
  - `PLAY_PRODUCTION_ROLLOUT_FRACTION = 0.10`
  - `PLAY_AUTO_MERGE_ENABLED = true`
  - `PLAY_AUTO_REPLY_REVIEWS = true`
- **Sicherheits-Guardrails (`tools/check_auto_pr_policy.py`)**:
  - Untrusted Play-Store-Texte werden bereinigt und gekapselt; `.github/workflows/`, `android/app/build.gradle.kts`, `AndroidManifest.xml`, `lib/core/economy*`, `pubspec.*` sowie Security-/Automations-Skripte sind für Auto-Merge gesperrt (`needs-human-review`).

---

## 4. Betrieb, erstes `.aab` & manuelles Release

### A. Einmaliger Erst-Upload in Google Play Console
Google Play verlangt vor dem ersten automatisierten CI-API-Upload, dass das **allererste signierte `.aab`** einmalig manuell in der Play Console hochgeladen wird (nach Abschluss der Konto-/Identitätsprüfung des Entwicklerkontos):

1. In GitHub Actions den erfolgreichen Lauf von **Release (APK & Play Store AAB)** öffnen und das Artefakt `CommitCo-Release` herunterladen (`CommitCo-v0.3.0.aab`).
2. In der Google Play Console (`lahouaguen@gmail.com`) App **Commit & Co.** anlegen, Google Play App Signing akzeptieren und `CommitCo-v0.3.0.aab` einmalig unter **Testen → Interner Test** hochladen.
3. Ab dem nächsten Build (`0.3.1+6` ff.) übernimmt GitHub Actions den Upload in Google Play komplett automatisch.

### B. Manuelles Android-Release über GitHub CI anstoßen
```bash
# Option 1: Per Git-Tag (nach lokalem `python tools/bump_version.py`)
git tag v0.3.1 && git push origin main v0.3.1

# Option 2: Direkt per GitHub CLI auf bestehendem main-Stand
gh workflow run release.yml --repo nlahoua/gitquest -f tag=v0.3.1 -f track=internal
```

### C. Automatischen Staged Rollout auf Production aktivieren
Sobald der `internal`-Track freigegeben und getestet ist, kann ohne Codeänderung zusätzlich der automatische 10-%-Rollout in `production` aktiviert werden:

```bash
gh variable set PLAY_AUTO_PROMOTE_PRODUCTION --repo nlahoua/gitquest --body "true"
gh variable set PLAY_PRODUCTION_ROLLOUT_FRACTION --repo nlahoua/gitquest --body "0.10"
```
