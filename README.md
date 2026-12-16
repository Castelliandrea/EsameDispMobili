# Gestionale Calcistico

**Andrea Castelli** · matricola **351276** · appello del **11/01/2027**

Un'app Flutter per lo staff tecnico di una squadra di calcio: la rosa, le partite, gli allenamenti e la preparazione tattica in un unico posto. Provata su **Android** e **Web**.

## L'idea

Chi allena una squadra giovanile o dilettantistica di solito si arrangia con fogli di calcolo e messaggi sparsi: la lista dei convocati su un file, la formazione su un altro, le presenze agli allenamenti su un quaderno. Ho provato a mettere tutto in un'unica app condivisa dallo staff, dove ognuno vede gli stessi dati e solo chi ha l'incarico giusto può modificarli.

L'app ha sei aree: **Rosa**, **Partite**, **Allenamenti**, **Ruoli tattici**, **Moduli tattici** e **Profilo**, più le impostazioni.

## Cosa fa

**Rosa.** L'elenco dei giocatori della stagione, con ricerca per nome e filtri per ruolo e stato. Per ognuno si vedono presenze, gol, assist, cartellini, media voto e partecipazione agli allenamenti. Si può creare un nuovo giocatore o aggiungerne uno già presente nella società. La scheda raccoglie anagrafica, ruolo primario e secondario, istruzioni individuali e foto.

**Partite.** L'elenco per periodo, con filtri per stato e competizione. Ogni partita mostra il risultato finale, oppure "Da giocare". Nel dettaglio, diviso in schede, si può:
- preparare la distinta dei convocati, con numeri di maglia e ritrovo;
- scegliere il modulo e disporre i titolari sul campo;
- assegnare capitano e vice, rigoristi, punizioni e angoli (a favore e contro), senza dare due compiti incompatibili allo stesso giocatore;
- registrare gol (con assist e zona del campo), cartellini e sostituzioni, dove "Entra" propone solo chi parte in panchina;
- riordinare gli eventi, controllare minuti e presenze, confermare il risultato, finalizzare la partita e riaprirla con una motivazione.

**Allenamenti.** Le sedute per periodo, ognuna con data, orario, luogo, obiettivo e stato. Dentro ogni seduta si costruisce il programma con gli esercizi (riordinabili, con un avviso se superano la durata) e si compila il registro presenze: lo si prepara con i giocatori previsti, lo si segna, lo si chiude e, se serve, lo si riapre con una motivazione. Gli esercizi si possono salvare in una libreria della società e riusare. Le presenze chiuse alimentano la percentuale mostrata in Rosa.

**Ruoli e moduli tattici.** Due cataloghi, uno con i ruoli (portiere, terzino, regista…) con istruzioni per le quattro fasi di gioco, l'altro con i moduli (4-3-3, 3-4-3…) mostrati su un campo disegnato. Lo staff può creare ruoli nuovi e copie personalizzate dei moduli, trascinando le posizioni. Ruoli e moduli si usano poi nelle schede dei giocatori e nelle formazioni.

**Profilo e impostazioni.** Il profilo mostra l'account e il contesto attivo (società, gruppo, stagione) e permette di ricaricare gli incarichi e uscire. Nelle impostazioni si sceglie tema chiaro, scuro o di sistema e il colore d'accento; le preferenze restano sul dispositivo.

## Come si usa

Si entra con email e password e si sceglie società, gruppo e stagione. Dalla home si apre l'area che serve. In Rosa si cerca un giocatore, si filtra e si tocca una riga per aprire la scheda. In Partite si sceglie il periodo, si apre una partita e si passa da una scheda all'altra: ogni scheda ha il suo pulsante di salvataggio e mostra gli errori subito sotto. Se si cambia scheda o schermata con modifiche non salvate, l'app chiede cosa fare invece di perderle in silenzio.

![Rosa su schermo largo](DOCS/screenshots/rosa-web.png)
![Elenco delle partite](DOCS/screenshots/partite-mobile.png)
![Capitano e piazzati](DOCS/screenshots/piazzati-mobile.png)

L'interfaccia si adatta allo spazio. Su telefono la rosa è un elenco di schede raggruppate per reparto e il dettaglio di una partita occupa lo schermo intero. Su schermi larghi la rosa diventa una tabella e le partite hanno l'elenco a sinistra e il dettaglio a destra.

## Tecnologie e scelte

I dati stanno su **Supabase** (Postgres). Serve un server perché lo staff condivide le stesse informazioni e ognuno ha permessi diversi. L'app non scrive mai direttamente nelle tabelle: chiama funzioni del database che controllano chi sei, che incarico hai e se i dati sono validi. Tutte le tabelle hanno la sicurezza a livello di riga, quindi senza un incarico valido non si legge nulla.

Pacchetti principali:
- `supabase_flutter` per accesso e dati;
- `flutter_riverpod` per lo stato condiviso tra schermate (profilo, impostazioni), mentre filtri e ricerche restano nei singoli widget;
- `go_router` per la navigazione, con reindirizzamento in base alla sessione;
- `shared_preferences` per tema e colore, salvati sul dispositivo;
- `flutter_dotenv` per tenere l'indirizzo del server fuori dal codice;
- `file_picker` per le foto dei giocatori;
- `uuid` per dare a ogni richiesta di creazione un identificativo;
- `intl` e `flutter_localizations` per italiano, date e ora a 24 ore.

Alcune scelte a cui tengo:
- **Conflitti di modifica.** Ogni salvataggio porta con sé la versione letta dall'utente. Se nel frattempo un collega ha salvato, l'app lo segnala invece di sovrascrivere il suo lavoro.
- **Niente duplicati.** Ogni creazione ha un identificativo: se la risposta del server si perde e si riprova, la partita non viene creata due volte.
- **Bozze protette.** Un controller condiviso tra le schede di una partita sa quali hanno modifiche non salvate e blocca il cambio finché l'utente non decide. Lo stesso vale per le presenze degli allenamenti.
- **Storico.** Distinta, formazione, piano tattico, cambi, valutazioni e chiusure dei registri sono salvati come versioni, quindi ogni correzione lascia una traccia.
- **Regole nel database.** I controlli di fondo, per esempio un solo portiere in un modulo o nessun giocatore con due compiti incompatibili su un angolo, li fa il database. L'interfaccia li anticipa nascondendo le scelte non valide.

Un problema che mi ha fatto perdere un po' di tempo: provando i conflitti di modifica, la richiesta restava sospesa all'infinito. Il codice di errore scelto per il conflitto viene trattato dal livello REST come un errore temporaneo da ritentare. L'ho sostituito con un codice personalizzato (`PT409`, che diventa un normale errore HTTP 409) nelle funzioni e nell'app.

I test (`flutter test`) coprono la logica locale: filtri e ricerca della Rosa, controllo delle bozze, funzioni di supporto delle partite e dialogo di uscita. Non coprono il database.

## Come provarla

Servono Flutter (Dart 3.13 o superiore) e un telefono, un emulatore Android o Chrome.

```bash
git clone [https://github.com/Castelliandrea/EsameDispMobili.git](https://github.com/Castelliandrea/EsameDispMobili.git)
cd EsameDispMobili
cp .env.example .env      # su Windows: copy .env.example .env
```

Nel file `.env` vanno l'indirizzo e la chiave pubblica del progetto Supabase di prova, che ho indicato **nella mail di consegna** insieme all'account per il docente (società di prova, con permessi di modifica). I dati sono di prova e si possono modificare liberamente. Poi:

```bash
flutter pub get
flutter run
```

Per la versione web: `flutter run -d chrome`.

La struttura del database è in [`DOCS/schema_public.sql`](DOCS/schema_public.sql) e il diagramma delle relazioni in [`DOCS/diagramma_er.pdf`](DOCS/diagramma_er.pdf).
