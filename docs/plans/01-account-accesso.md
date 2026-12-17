# Passo 1 — Account e accesso (sotto-piano)

Obiettivo: un utente può registrarsi, accedere, recuperare la password, vedere i propri dati, esportarli e cancellare l'account. **Nessuno entra nell'app senza la dichiarazione 18+ e l'accettazione dei termini, qualunque sia il metodo di accesso.**
Riferimento: PRD v1.3, pagine 3, 12, 15, 18, 19.

## Principi di progetto

1. **Un solo punto di verità per il 18+**: una funzione SQL `accept_legal_and_declare_age(...)` chiamata dopo il primo accesso, con lo stesso percorso per email, Google e Apple. I social login creano l'utente prima di poter mostrare un checkbox, quindi serve comunque un *gate* dopo l'accesso. Per coerenza lo usiamo anche per l'email.
2. **"Account completo" è una regola del database**, non solo dell'app: `app.is_account_complete()` (dichiarazione presente + versioni correnti di termini e privacy accettate). Ogni tabella e funzione dei passi successivi la userà nelle policy RLS. Un client modificato non può aggirare il gate.
3. **Account incompleti vengono eliminati**: un job `pg_cron` giornaliero rimuove gli utenti senza dichiarazione dopo 24 ore. Idempotente.
4. **Esportazione e cancellazione crescono con il prodotto**: ogni nuova tabella con dati personali va aggiunta a `export_my_data()` e a `delete_my_account()`. Un test pgTAP elenca le tabelle con `user_id` e fallisce se una non è coperta.
5. **Logica di dominio separata dall'SDK**: l'app parla con un'interfaccia `AuthRepository`; `supabase_flutter` è solo l'implementazione. Facilita test e migrazione futura.
6. **Codici OTP a 6 cifre** per conferma email e recupero password, al posto dei link. Nessun deep link da configurare adesso e funziona senza il dominio ancora attivo. (Universal Links restano al passo 11, per gli inviti.)

## Modello dati (migrazioni di questo passo)

| Oggetto | Contenuto |
|---|---|
| `app.legal_versions` | `document` ('terms'/'privacy') → `current_version`, `effective_at`. Gestita da migrazione, non dagli utenti. |
| `public.age_declarations` | `user_id` (PK, FK a `auth.users` ON DELETE CASCADE), `declared_at`, `channel` ('email'/'google'/'apple'). Una riga per utente. |
| `public.legal_acceptances` | `user_id`, `document`, `version`, `accepted_at`; PK (`user_id`, `document`, `version`). Storico delle accettazioni. |
| `app.is_account_complete()` | `true` se esiste la dichiarazione e le versioni correnti sono accettate. |
| `public.accept_legal_and_declare_age(terms_version, privacy_version)` | RPC idempotente; rifiuta versioni non correnti. |
| `public.export_my_data()` | JSON con email, provider, dichiarazione, accettazioni e (in futuro) il resto. Solo i dati dell'utente chiamante. |
| `public.delete_my_account()` | Elimina i dati e l'utente in `auth.users`. Per ora nessun controllo di proprietà gruppi; il punto di estensione è documentato (il PRD richiede di trasferire o chiudere i gruppi prima). |
| `app.purge_incomplete_accounts()` | Job giornaliero (vedi principio 3). |

Tutte le funzioni: `security definer`, `set search_path = ''`, `revoke` da `public`/`anon`, `grant` solo ad `authenticated`. RLS attiva su ogni tabella; l'utente legge solo le proprie righe e non scrive direttamente (solo tramite RPC).
Accessi anonimi disabilitati.

## Sottopassi

### 1.1 Database: dichiarazione e termini
Migrazione con le tabelle, `is_account_complete()` e `accept_legal_and_declare_age()`.
Test pgTAP: la dichiarazione è idempotente; versione non corrente rifiutata; senza dichiarazione `is_account_complete()` è `false`; un utente non legge le righe di un altro; `anon` non può chiamare le RPC.

### 1.2 Database: esportazione, cancellazione, pulizia
`export_my_data()`, `delete_my_account()`, `purge_incomplete_accounts()` schedulata. Test del "registro" di copertura delle tabelle (principio 4).
Test pgTAP: l'esportazione contiene solo i dati propri; la cancellazione rimuove ogni riga collegata; la pulizia elimina solo gli utenti incompleti più vecchi di 24 ore.

### 1.3 App: livello di autenticazione e routing
`AuthRepository` (interfaccia) + implementazione Supabase, mappa degli errori in messaggi localizzati, provider Riverpod per sessione e stato account, redirect di `go_router`: non autenticato → accesso; autenticato ma incompleto → gate 18+; completo → home.
Test: widget e unit test con repository finto per tutti e tre gli stati.

### 1.4 Testi legali e versioni
Bozze di termini e informativa privacy in it/en/es, con numero di versione e data. Mostrati nell'app (asset Markdown) e poi pubblicati su `padelriff.com` al passo 11.
**Non sono un parere legale**: vanno riviste da un professionista prima del lancio pubblico (titolare del trattamento, base giuridica, conservazione, contatti).

### 1.5 App: schermate email e gate
Accesso, registrazione (con checkbox 18+ e termini), inserimento OTP, "password dimenticata", nuova password, gate 18+ (per social login e per nuove versioni dei termini). Regole password e messaggi d'errore localizzati.
Configurazione Auth locale (`config.jsonc`): conferma email obbligatoria, template email con codice, limiti di frequenza. Si leggono le email in locale su Mailpit.
Test: percorso completo registrazione → OTP → gate → home sul simulatore, in locale.

### 1.6 App: schermata Account
Uscita, esportazione dati (condivisione di un file JSON), cancellazione con doppia conferma. Cambio lingua dell'app (it/en/es) nelle impostazioni.

### 1.7 Progetto cloud e email di produzione
Creare il progetto Supabase (regione UE, Francoforte), collegare la CLI, applicare le migrazioni. Configurare un SMTP (Resend) con il dominio `padelriff.com`: record SPF e DKIM su Namecheap. Template email localizzati con le condizioni Go sui metadati utente (da verificare che il campo lingua sia disponibile nei template).
Il servizio email di default di Supabase ha limiti molto bassi (da verificare): non basta nemmeno per una beta.
**Azioni tue**: creare l'account Supabase e il progetto, creare l'account Resend, aggiungere i record DNS.

### 1.8 Accesso con Google
Progetto Google Cloud (gratuito), schermata di consenso OAuth, client ID Web, iOS e Android (con SHA-1 di debug e di rilascio). Accesso nativo con `google_sign_in` e `signInWithIdToken`. Dopo l'accesso si passa dal gate 18+.
**Azioni tue**: creare il progetto Google Cloud e i client ID, che ti guido a configurare.

### 1.9 Accesso con Apple
Obbligatorio su iOS se esiste il login con Google. Richiede l'**Apple Developer Program (99 $/anno)** per la capability *Sign in with Apple* e per provare su dispositivo reale. Con `sign_in_with_apple` e `signInWithIdToken`. Gestire: nome disponibile solo al primo accesso, email privata (relay) di Apple, che richiede la registrazione del dominio mittente per ricevere le nostre email.
**Azione tua**: iscriverti al programma Apple Developer **subito**, perché l'approvazione può richiedere giorni.

### 1.10 Verifica finale
Tabella di accettazione qui sotto, provata su iOS e Android, con account di prova.

## Criteri di accettazione

| Scenario | Esito atteso |
|---|---|
| Registrazione email senza spuntare 18+ | Bottone disabilitato; nessun account creato. |
| Accesso Google/Apple senza accettare il gate | Nessun accesso ai dati; con l'uscita l'account incompleto viene eliminato entro 24 ore. |
| Client modificato che salta il gate | Le tabelle future restituiscono zero righe (RLS con `is_account_complete()`). |
| Nuova versione dei termini | Al successivo avvio compare il gate di riaccettazione. |
| Email non confermata | Accesso negato finché non si inserisce il codice. |
| Recupero password | Codice via email, nuova password, vecchie sessioni invalidate. |
| Esportazione | File JSON con i soli dati dell'utente. |
| Cancellazione account | Utente e righe collegate eliminati; l'app torna alla schermata di accesso. |
| `anon` che chiama le RPC | Negato. |

## Decisioni da prendere

1. **OTP o link** per conferma e recupero: raccomando OTP (principio 6).
2. **Quando creare il progetto cloud**: raccomando al sottopasso 1.7, non prima.
3. **Apple Developer Program**: iscriversi ora o al passo 11? Il login Apple lo richiede già dal 1.9.
4. **Indirizzo di contatto per la privacy** (es. `privacy@padelriff.com`): serve una casella o un inoltro email sul dominio.
5. **Chi rivede i testi legali** prima del lancio pubblico.
6. **Regole password** (raccomando minimo 8 caratteri, senza altre complicazioni).

## Fuori da questo passo

Profilo e preferenze (passo 2), gruppi (passo 3), Universal Links e App Links (passo 11), verifica documentale dell'età (il PRD la esclude), blocco dei controlli di proprietà dei gruppi nella cancellazione (arriva con il passo 3).
