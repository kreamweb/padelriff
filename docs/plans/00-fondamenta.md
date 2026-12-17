# Passo 0 — Fondamenta (sotto-piano)

Obiettivo: l'app vuota parte su iOS e Android, Supabase gira in locale, le migrazioni si applicano da zero, la CI è verde.
Nessuna funzione di prodotto in questo passo.

## Stato dell'ambiente (17 dic 2026)

| Strumento | Stato | Azione |
|---|---|---|
| git, gh, node 22 | installati | nessuna |
| Homebrew | installato | usato per le installazioni |
| Docker Desktop | app presente, **daemon non attivo** | avviarlo |
| Xcode | app presente, ma `xcode-select` punta ai Command Line Tools | `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` (serve la password dell'utente) |
| Android SDK | presente in `~/Library/Android/sdk` | verificare con `flutter doctor` |
| Java (JDK) | non trovato | installare un JDK 17 (Temurin) |
| Flutter / Dart | **non installati** | `brew install --cask flutter` |
| Supabase CLI | **non installato** | `brew install supabase/tap/supabase` |

## Passi

### 0.1 Struttura della repository
```
padelriff/
├── app/                 # Flutter (iOS + Android)
├── supabase/
│   ├── migrations/      # SQL versionato, un file per passo
│   ├── tests/           # pgTAP
│   └── seed/            # dati di sviluppo
├── site/                # sito statico (passo 11)
├── docs/                # PRD, PLAN.md, plans/
├── .github/workflows/   # CI
├── CLAUDE.md
└── README.md
```
**Fatto quando:** le cartelle esistono, `.gitignore` copre Flutter, Supabase locale e segreti.

### 0.2 CLAUDE.md del progetto
Convenzioni, comandi di build/test, architettura, regole del PRD che non si possono violare (niente punteggi di affidabilità, niente GPS preciso, niente SDK pubblicitari/paywall nel MVP).

### 0.3 Strumenti locali
Installare Flutter, Supabase CLI e JDK; attivare Docker; correggere `xcode-select`. Verificare con `flutter doctor`.
**Fatto quando:** `flutter doctor` non segnala errori bloccanti per iOS e Android.

### 0.4 Progetto Flutter
- `flutter create` in `app/` con bundle id definitivo (da decidere, vedi sotto).
- Architettura: feature-first, `lib/features/<feature>/{data,domain,presentation}`, `lib/core/` per tema, routing, errori.
- Pacchetti base: `supabase_flutter`, router dichiarativo (`go_router`), gestione stato (`riverpod`), `flutter_localizations` + `intl`.
- **i18n it/en/es** con file ARB; la lingua è solo quella dell'app (nessuna lingua del gruppo).
- Ambienti: `--dart-define` per URL e chiave anon Supabase (mai nel repository).
**Fatto quando:** l'app mostra una schermata vuota localizzata e parte su simulatore iOS ed emulatore Android.

**Stato (17 dic 2026):** progetto creato in `app/`; `flutter analyze` senza errori, `flutter test` verde, `flutter build apk --debug` riuscito. Verificato anche su iOS: `flutter build ios --simulator` riuscito e app avviata su iPhone 15 Pro (iOS 17.4), testo italiano visibile. Il runtime iOS 27.3 del simulatore non è installato (Xcode > Settings > Components). Nota: Flutter 3.50 segnala come deprecato `package:flutter/material.dart` a favore di `material_ui`; migrazione rimandata.

### 0.5 Supabase locale
- `supabase init`, `supabase start`.
- Prima migrazione: estensioni (`postgis`, `btree_gist`, `pg_cron`, `pgtap`), funzione `updated_at`, schema `app` per le funzioni di dominio.
- Un test pgTAP di prova.
- Collegamento a un progetto Supabase UE (Francoforte) **solo quando serve**: fino ad allora si lavora in locale.
**Fatto quando:** `supabase db reset` applica tutto da zero e `supabase test db` passa.

**Stato (17 dic 2026): FATTO.** Migrazione `20261217000000_foundations.sql` (postgis, btree_gist, pg_cron, schema `app`, `app.set_updated_at()`), test pgTAP 6/6 verdi. La CLI 3.6.0 genera `supabase/config.jsonc` (non `config.toml`) e propone uno stack locale sperimentale: non attivato.

### 0.6 CI e backup
- GitHub Actions: `flutter analyze` + `flutter test`; `supabase start` + `supabase test db`.
- Workflow settimanale `pg_dump` verso R2 (si attiva quando esiste il progetto cloud; segreti in GitHub Secrets).
**Fatto quando:** la CI è verde su una PR di prova.

**Stato (17 dic 2026): workflow scritti, NON ancora verificati su GitHub** (nessun push fatto). `ci.yml`: analyze + test Flutter, migrazioni + pgTAP. `db-backup.yml`: dump settimanale cifrato (gpg) su R2, disattivato finché `BACKUP_ENABLED` non vale `true`; richiede l'URL del *session pooler* perché i runner GitHub sono solo IPv4 (da verificare). Segreti elencati nell'intestazione del file.

## Decisioni da prendere prima di 0.4

1. ~~Bundle id~~ **deciso: `com.padelriff.app`** (iOS e Android).
2. ~~Dominio~~ **deciso: `padelriff.com`** (Namecheap, registrato il 2026-12-17).
3. **Account**: Apple Developer e Google Play intestati a persona fisica; non bloccano il passo 0.

## Fuori da questo passo

Account utente, schermate, notifiche, store: arrivano dal passo 1.
