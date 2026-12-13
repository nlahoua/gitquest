# Contributing to Commit & Co. (`gitquest`)

Thank you for contributing to **Commit & Co.** (`gitquest`). Every change is held to strict determinism, layered architecture, and quantitative verification standards.

---

## 1. Toolchain & Environment Setup

| Tool | Required Version | Source |
| --- | --- | --- |
| **Flutter SDK** | `3.47.7` | [.fvmrc](.fvmrc) |
| **Dart SDK** | `3.13.5` | Bundled with Flutter `3.47.7` |
| **Python** | `>= 3.10` (`Pillow>=10.0.0`) | [analysis/requirements.txt](analysis/requirements.txt) |

Enable the repository pre-commit hook so Dart formatting is checked automatically before every commit:

```bash
git config core.hooksPath .githooks
flutter pub get
pip install -r analysis/requirements.txt
```

---

## 2. Engineering Invariants

1. **Strict Layer Separation (`ARC-02`):**
   - `lib/core/` must remain pure Dart (no Flutter UI imports, except the two documented ports `barrierefreiheit.dart` and `feedback_kanal.dart`).
   - Do **not** introduce `FLUTTER_TEST` environment checks inside `lib/`.
2. **Deterministic Simulation (`SIM-01`):**
   - Never call `DateTime.now()` or unseeded `Random()` inside `lib/core/`. All seeds, schedules, and puzzle selections must remain reproducible.
3. **Formatting & Static Analysis:**
   - Run `dart format --set-exit-if-changed .` and `flutter analyze lib test tool`.
   - Keep `lib/` and `test/` free of `print()` calls (`avoid_print` is relaxed only in `tool/` CLI scripts).
4. **Hygiene & Link Integrity:**
   - Never commit private keys, API tokens, machine hostnames, or local `C:` user paths.

---

## 3. Verification Commands

Run the full quality gate locally before opening a pull request:

```bash
# 1. Dart formatting & static analysis
dart format --set-exit-if-changed .
flutter analyze lib test tool

# 2. Code-puzzle execution & Flutter test suite
dart run tool/pruefe_raetsel.dart
flutter test

# 3. Python evaluation suite unit tests
python -m unittest discover -s tests/python -v

# 4. Documentation link & repository hygiene checks
python tools/check_links.py
python tools/check_brand_and_secrets.py
```

### Local Web / WASM Preview

To test a compiled Flutter Web build locally with strict `no-cache` headers and proper `.wasm` MIME types:

```bash
python tool/serve_web.py --port 8080 --dir build/web
```

---

## 4. Quantitative Analysis Contributions

If your change modifies economy balancing (`lib/core/economy.dart`), capacity (`lib/core/kapazitaet.dart`), or backlog scheduling (`lib/core/backlog.dart`), re-run the evaluation pipeline documented in [analysis/README.md](analysis/README.md) and ensure all 5 automated plausibility checks pass (`exit 0`).

---

*See also: [PM Mathematical Transfer](docs/pm-transfer.md) · [Architecture Decision Records](docs/design-decisions.md) · [Empirical Lessons Learned](docs/lessons-learned.md)*
