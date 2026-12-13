# Push nach GitHub

## Kurzfassung

Läuft `git push` in einen TLS-Fehler wie

```
fatal: unable to access 'https://github.com/...': server verification failed:
certificate signer not trusted. (CAfile: /etc/ssl/certs/ca-certificates.crt ...)
```

dann ist **nicht der Token kaputt**, sondern die Verbindung läuft über den
Egress-Proxy der Umgebung. Proxy-Variablen unsetzen, dann geht der Push:

```bash
cd <repo>
unset HTTP_PROXY HTTPS_PROXY http_proxy https_proxy ALL_PROXY all_proxy NODE_USE_ENV_PROXY
git push origin HEAD
```

## Warum das verwirrt

Die beiden Werkzeuge verhalten sich **unterschiedlich**, und daraus entsteht
der Fehlschluss:

| Werkzeug | Wie es den Proxy sieht | Ergebnis |
| --- | --- | --- |
| `curl` | nutzt `CURL_CA_BUNDLE` / `SSL_CERT_FILE` → Proxy-CA bekannt | `200 OK` |
| `git` | nutzt die System-CA-Datei → Proxy-Signatur unbekannt | TLS-Fehler |

Ein `curl`-Test gegen die API kann also `200` liefern, **während git
gleichzeitig scheitert**. Der Token ist dann in Ordnung, und die Suche nach
einem neuen Token ist verschwendete Zeit.

## Diagnose in dieser Reihenfolge

1. **Lebt der Token überhaupt?**

   ```bash
   curl -s -o /dev/null -w "%{http_code}\n" \
     -H "Authorization: token $GITHUB_TOKEN" https://api.github.com/user
   ```

   `200` = Token gültig. Kein Grund, nach einem neuen zu fragen.

2. **Sind Proxy-Variablen gesetzt?**

   ```bash
   env | grep -i proxy
   ```

   Erwartet: `HTTP_PROXY`, `HTTPS_PROXY`, `NODE_USE_ENV_PROXY=1` sowie
   `CURL_CA_BUNDLE` / `SSL_CERT_FILE` / `NODE_EXTRA_CA_CERTS` auf einen
   `trust-bundle.pem`.

3. **Kommt git ohne Proxy durch?**

   ```bash
   unset HTTP_PROXY HTTPS_PROXY http_proxy https_proxy ALL_PROXY all_proxy NODE_USE_ENV_PROXY
   git ls-remote origin HEAD
   ```

   Gibt das den Commit-Hash zurück, ist die Verbindung in Ordnung und der
   Push kann direkt folgen.

## Was NICHT zu tun ist

- **Nicht** `http.sslVerify=false` als Dauerlösung setzen. Das schaltet die
  Zertifikatsprüfung ab, statt das Vertrauen herzustellen, und ist eine
  Sicherheitslücke. Der Proxy ist nur der Transportweg — git soll ihn
  verlassen, nicht ihm blind vertrauen.
- **Nicht** den Token neu erzeugen, bevor Schritt 1 gelaufen ist. Ein
  TLS-Fehler ist kein Authentifizierungsfehler.
- **Nicht** `GIT_SSL_NO_VERIFY=1` in die Umgebung schreiben.

## Wenn der Proxy wirklich gebraucht wird

Dann muss git die Proxy-CA kennen, statt sie zu ignorieren:

```bash
git config --global http.sslCAInfo "$SSL_CERT_FILE"
```

Das ist die eigentliche Lösung für eine Umgebung, in der aller Verkehr über
den Proxy läuft. `unset` funktioniert nur, weil der direkte Weg hier offen ist.
