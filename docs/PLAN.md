# PadelRiff — Piano di sviluppo bottom-up

Riferimento funzionale: `PadelRiff_Specifiche_Funzionali_v1.3.pdf` (stessa cartella).
Stack di partenza: Flutter + Supabase (Postgres/PostGIS, regione UE) + FCM/APNs.
Lancio gratuito, senza pubblicità né pagamenti.

## Regole del metodo

1. **Raccogli presto ciò che è costoso da recuperare dopo.** Un campo chiesto oggi costa una riga di UI; chiederlo a migliaia di utenti più avanti non si fa.
2. **Crea le tabelle solo quando la funzione arriva**, ma disegna le relazioni in anticipo (es. `groups.locality_id` esiste dal passo 3, la ricerca per area è solo una query nel passo 14).
3. **Ogni passo è rilasciabile e testabile.** I casi di accettazione del PRD diventano test SQL (pgTAP) quando riguardano il database.
4. **Migrazioni SQL versionate**, una (o più) per passo. Mai modifiche manuali al database.
5. **Vincoli del PRD da rispettare**: nessun punteggio di affidabilità o conteggio di rinunce tardive; nessun GPS preciso del giocatore salvato; nessun paywall né SDK pubblicitario nel MVP.

## Decisioni prese che divergono dal PRD v1.3

- **La lingua è solo la lingua dell'app** (it/en/es). Rimosse: lingue del gruppo, lingue parlate dal profilo, filtro per lingua nella ricerca gruppi.
  Punti del PRD da aggiornare: tabella "Dati del profilo" (lingue parlate), "Identità e impostazioni" del gruppo (lingua/e), filtri di ricerca (lingua).
- Le notifiche e le email sono generate nella lingua di ciascun destinatario.

## Dati da raccogliere subito per le funzioni future

| Funzione futura | Campo da raccogliere ora | Dove |
|---|---|---|
| Ricerca gruppi per area (14) | `locality_id` del gruppo (paese, regione, comune dal catalogo ISTAT), `visibility` (nascosto/ricercabile), `accepting_new_members` | creazione gruppo |
| Filtri di ricerca (14) | tipologia di gioco, livello consigliato min–max | creazione gruppo |
| Suggerimenti e disponibilità (16) | slot ricorrenti giorno/inizio/fine con fuso IANA | profilo |
| Ricerca "vicino a me" (14, 16) | `locality_id` del giocatore (mai il GPS preciso) | onboarding |
| Statistiche e ranking (17) | `match_type` (amichevole/competitiva) obbligatorio, presenze effettive, `played_at` | partita |
| Ranking per coppie (17) | `match_participants.team` (A/B) opzionale, vuoto per ora | partita |
| Circoli (15) | `venue_id` nullable, `venue_name` libero, `locality_id` della partita | partita |
| Piani Pro (19) | `group_entitlements` con il solo piano Free e capienza configurabile | gruppo |
| Domanda di funzioni (9) | `feature_interest(user_id, feature_key, created_at)` | impostazioni |
| Conformità (1) | `age_declared_at`, versione di termini e privacy accettate | registrazione |
| Internazionalizzazione | lingua app, fuso IANA per partita | profilo e partita |
| Profilo sportivo (2, 16) | livello 0–9, mano dominante, posizione, tipo di partita preferito, circoli preferiti | profilo |

**Da non raccogliere**: GPS preciso del giocatore, rinunce tardive/assenze come punteggio, documenti d'identità.

## Fase A — MVP gratuito

### 0. Fondamenta
Repository (`/app` Flutter, `/supabase/migrations`, `/site`, `/docs`), CLAUDE.md del progetto, Supabase UE + Supabase CLI locale, CI con test e `pg_dump` settimanale su R2, i18n it/en/es, ambienti (locale, produzione), gestione errori.
**Fatto quando:** l'app vuota parte su iOS e Android e le migrazioni si applicano da zero.

### 1. Account e accesso
Email/password con conferma, Google, Accedi con Apple, recupero credenziali, dichiarazione 18+ obbligatoria su ogni canale (social login inclusi), accettazione versionata di termini e privacy, eliminazione ed esportazione account.
**Fatto quando:** senza dichiarazione 18+ la registrazione non si completa.

### 2. Catalogo geografico e profilo
Import ISTAT dei comuni con punto rappresentativo (PostGIS), profilo completo (nome, località, livello, mano, posizione, tipo di partita, lingua app), disponibilità settimanale, impostazioni notifiche (struttura).
**Fatto quando:** ogni utente ha un `locality_id` e può modificare il profilo dopo l'onboarding.

### 3. Gruppi
Creazione con nome, immagine, descrizione, `locality_id`, visibilità, tipologia, livelli consigliati; limite di un gruppo di proprietà; capienza configurabile (30); ruoli proprietario/admin/membro; `group_entitlements` con piano Free.
**Fatto quando:** la creazione di un secondo gruppo di proprietà è negata e la RLS non espone gruppi nascosti.

### 4. Membership e inviti
Link di invito a 7 giorni con revoca, richieste di ingresso, approvazione/rifiuto, uscita, rimozione, trasferimento di proprietà.
**Fatto quando:** due ingressi concorrenti sull'ultimo posto: il secondo è respinto.

### 5. Partite base
Creazione (4 posti, orario, durata, tipo, luogo libero, note), risposte "Ci sono / Non posso / Rinuncio", ospiti, vincolo `EXCLUDE` (btree_gist) anti-sovrapposizione anche tra gruppi, partite private su invito.
**Fatto quando:** due clic sull'ultimo posto danno un solo confermato.

### 6. Lista d'attesa e scadenze
Coda cronologica, priorità dinamica (30/15/5 minuti, da validare), scadenza lato server con `pg_cron`, ricontrollo conflitti alla conferma.
**Fatto quando:** la scadenza avviene con l'app chiusa e l'offerta passa alla riserva successiva.

### 7. Modifiche, annullamento e presenze
Cambio data/luogo con riconferma, annullamento con notifica a partecipanti e riserve, sezione "Da completare", registrazione dei presenti.
**Fatto quando:** un cambio d'orario non produce sovrapposizioni.

### 8. Notifiche
In-app, push FCM/APNs, preferenza globale, mute per gruppo, ore silenziose, promemoria multipli, esportazione evento nel calendario.
**Fatto quando:** un'offerta a una riserva arriva in-app anche durante le ore silenziose senza bloccare la coda.

### 9. Home, calendario, archivio, "Avvisami"
Home aggregata, calendario, storico, statistiche base, card "Pro in arrivo" con pulsante Avvisami (senza prezzi, senza link di acquisto).
**Fatto quando:** l'interesse è registrato una sola volta per utente e funzione.

### 10. Sicurezza e qualità
Segnalazione e blocco utenti, rate limiting, log di sicurezza, test di carico sulle operazioni concorrenti, prova di ripristino del backup.

### 11. Sito, link e store
Landing, privacy, termini, richiesta cancellazione account, Universal Links/App Links, beta su dispositivi reali, invio agli store.

### 12. Lancio e validazione
Gruppi attivi, partite a settimana, tasso di completamento, tempo per trovare quattro giocatori, costi reali. Decisione se passare a Supabase Pro.

## Fase B — Dopo la validazione

13. **Sondaggi** con chiusura automatica idempotente.
14. **Ricerca gruppi per area**: nessun nuovo campo, solo `ST_DWithin` su dati già raccolti. Filtri: tipologia, livello, accettazione nuovi membri.
15. **Catalogo circoli** con proposte, moderazione e pannello admin.
16. **Partite ricorrenti, SOS quarto giocatore, suggerimenti** dalla disponibilità già salvata.
17. **Risultati e ranking Elo** (Pro).
18. **Tornei, Americano, Mexicano.**
19. **Pro e monetizzazione**: partita IVA, RevenueCat, `group_entitlements` già pronta.

## Decisioni aperte

- Soglie della priorità (30/15/5 minuti) e gestione del silenzio.
- Capienza di 30 membri e come contare i membri.
- Comportamento di ospiti e partite private.
- Politica di retention dei dati.
- Esattezza dei limiti del piano Free Supabase (pg_cron, Edge Functions, storage): da verificare prima del passo 6.
