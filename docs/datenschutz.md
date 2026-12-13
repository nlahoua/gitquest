# Datenschutzerklärung und Data-Safety-Angaben

*Stand: Oktober 2026 — GitQuest / Commit & Co.*

---

## 1. Grundsatz: Lokales Spiel ohne Tracking

**Commit & Co.** ist als primär offline lauffähige Lernsimulation konzipiert.
- **Keine Werbenetzwerke:** Die App enthält keine Werbe-SDKs.
- **Keine Tracking- oder Analyse-Dienste:** Weder Google Analytics, Firebase Crashlytics noch sonstige Telemetriedienste sind eingebunden.
- **Keine Kontopflicht:** Die Nutzung erfordert keine Registrierung, kein Login und keine Angabe von persönlichen Daten (Name, E-Mail-Adresse, Telefonnummer).
- **Lokale Speicherung:** Sämtliche Spielstände, Einstellungen und Fortschritte (Akademie, Sterne, Rekorde, Fehlerprotokoll) werden ausschließlich lokal als JSON-Dateien im App-Support-Verzeichnis (`filesDir` / Application Support im Sandbox-Dateisystem des Endgeräts) gespeichert.

---

## 2. Internetzugriff & Berater-Funktion (KI/LLM)

Die App deklariert die Android-Berechtigung `android.permission.INTERNET` ausschließlich für eine einzige, rein optionale Funktion:
**Die KI-Berater-Anbindung (`HttpLlmTransport`)**.

### Wann fließen Daten über das Internet?
Nur wenn der Nutzer:
1. In den Einstellungen oder im Berater-Menü aktiv einen externen LLM-Endpunkt (z. B. OpenAI, Anthropic oder eigener Server) konfiguriert und aktiviert, **und**
2. Eine Beratung oder Lageanalyse ausdrücklich anfordert.

### Welche Daten werden übermittelt?
- Ausschließlich aggregierte, spielbezogene Kennzahlen:
  - Aktueller Tag, Kassenstand, Qualität, Ruf, offene Bugs
  - Gewählte Rollen / Teamgröße
  - Anonymisierte Zusammenfassung der aktuellen Situation / des Sprints
- **Keine persönlichen Profildaten im Anfrage-Payload:** Die App überträgt im Inhalt der Anfrage keine Namen, Gerätekennungen oder Kontodaten. Technisch bedingt wird bei jeder HTTPS-Verbindung jedoch die **IP-Adresse** des Endgeräts an den vom Nutzer selbst gewählten und konfigurierten Anbieter (z. B. OpenAI, Anthropic oder eigener Server) übermittelt; für die Datenverarbeitung auf Seiten dieses gewählten Anbieters gilt dessen jeweilige Datenschutzerklärung.
- Der API-Schlüssel wird ausschließlich im lokalen Speicher des Nutzers gehalten und nur als Autorisierungs-Header per HTTPS direkt an den vom Nutzer gewählten Endpunkt gesendet.
- Fehlermeldungen und Logs maskieren API-Schlüssel und Autorisierungs-Header vollständig (SIC-01).

---

## 3. Google Play Data Safety (Datensicherheit im Play Store)

Für den Google Play Store Fragebogen zur Datensicherheit:

| Kategorie | Erhoben? | Weitergegeben? | Zweck / Beschreibung |
|---|---|---|---|
| **Standort** | Nein | Nein | Keine Standorterfassung |
| **Personenbezogene Daten** | Nein | Nein | Keine Erfassung von Namen, E-Mails, IDs |
| **Finanzdaten** | Nein | Nein | Die In-Game-Währung ist rein fiktiv; keine echten Zahlungsdaten |
| **Gesundheit & Fitness** | Nein | Nein | Keine Erfassung |
| **Nachrichten & E-Mails** | Nein | Nein | Keine Kommunikation zwischen Nutzern |
| **Fotos & Videos** | Nein | Nein | Kein Zugriff auf Medien |
| **Audiodateien** | Nein | Nein | Keine Audioaufnahme |
| **Dateien & Dokumente** | Nein | Nein | Nur sandbox-lokale Spielstände |
| **App-Aktivitäten** | Nein | Nein | Kein Nutzungsverhaltenstracking |
| **Web-Browsing** | Nein | Nein | Kein Browserverlauf |
| **App-Info & Leistung** | Nein | Nein | Diagnoseprotokolle verbleiben lokal (Ringpuffer) |
| **Geräte- oder andere IDs** | Nein | Nein | Keine Werbe-ID / Geräte-ID-Erfassung |

### Datenübertragung bei optionalem KI-Berater:
- **Verschlüsselung bei der Übertragung:** Ja, zwingend HTTPS (TLS 1.2+).
- **Löschung auf Anfrage:** Lokale Daten können jederzeit durch Leeren des App-Speichers oder Deinstallation rückstandslos gelöscht werden.

---

## 4. Lokales Fehlerprotokoll (ARC-04)

Zur Unterstützung bei Supportanfragen hält die App einen lokalen Ringpuffer der letzten 50 technischen Ausnahmen (Fehlermeldung, Kontext, gekürzter Stacktrace).
- Dieses Protokoll wird **niemals automatisch übertragen**.
- Es kann vom Nutzer auf der „Über Commit & Co.“-Seite eingesehen und bei Bedarf manuell in die Zwischenablage kopiert werden.

---

## 5. Kontakt & Verantwortliche Stelle

Fragen zum Datenschutz richten Sie bitte an das Open-Source-Projekt bzw. den Herausgeber im jeweiligen App-Store-Eintrag.
