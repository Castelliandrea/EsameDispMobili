# Gestionale Calcistico

**Andrea Castelli** · matricola **351276** · appello dell'**11/01/2027**

Un'app Flutter per allenatori e staff di una squadra di calcio. Tiene in un solo posto la rosa, le partite, gli allenamenti e la preparazione tattica, così nessuno deve più rincorrere fogli di calcolo e messaggi. È provata su **Android** e **Web**.

## Indice

- [Perché esiste](#perché-esiste)
- [Come provarla](#come-provarla)
- [Guida all'uso](#guida-alluso)
- [Il percorso di una partita](#il-percorso-di-una-partita)
- [Scelte e tecnologie](#scelte-e-tecnologie)
- [Cose da sapere](#cose-da-sapere)

## Perché esiste

In una squadra giovanile o dilettantistica le informazioni sono spesso sparse: la lista dei convocati su un file, la formazione su un altro, le presenze agli allenamenti su un quaderno, il risultato in una chat. Questa app mette tutto in un unico archivio condiviso. Lo staff vede gli stessi dati e solo chi ha un incarico di gestione può modificarli. Chi ha un altro incarico può consultarli.

L'app ha sei aree: **Rosa**, **Partite**, **Allenamenti**, **Ruoli tattici**, **Moduli tattici** e **Profilo**, più le impostazioni.

![Rosa su schermo largo](DOCS/screenshots/rosa-web.png)
![Elenco delle partite](DOCS/screenshots/partite-mobile.png)
![Capitano e piazzati](DOCS/screenshots/piazzati-mobile.png)

## Come provarla

Servono Flutter (Dart 3.13 o superiore) e un telefono, un emulatore Android o Chrome.

```bash
git clone https://github.com/Castelliandrea/EsameDispMobili.git
cd EsameDispMobili
cp .env.example .env      # su Windows: copy .env.example .env
```

Apri `.env` e inserisci l'indirizzo e la chiave pubblica del progetto Supabase di prova, che ho indicato **nella mail di consegna**, insieme all'account per il docente (società di prova, con permessi di modifica). I dati sono di prova e si possono modificare liberamente. Poi:

```bash
flutter pub get
flutter run              # per il web: flutter run -d chrome
```

Se non vuoi installare Flutter, puoi scaricare l'APK per Android dalla pagina [Releases](https://github.com/Castelliandrea/EsameDispMobili/releases). Per installarlo, il telefono deve permettere le app da fonti sconosciute.

La struttura del database è in [`DOCS/schema_public.sql`](DOCS/schema_public.sql) e il diagramma delle relazioni in [`DOCS/diagramma_er.pdf`](DOCS/diagramma_er.pdf).

## Guida all'uso

### Accesso

Si entra con email e password. Se il tuo account appartiene a più società, gruppi o stagioni, subito dopo l'accesso scegli quella con cui lavorare. Potrai cambiare scelta in qualsiasi momento dal **Profilo**. La home mostra le aree a cui hai accesso.

Chi ha un incarico di gestione (amministratore, direttore tecnico o allenatore capo) può creare e modificare. Gli altri incarichi dello staff possono consultare tutto, ma i pulsanti di salvataggio non compaiono.

### Rosa

L'elenco dei giocatori della stagione. Puoi:
- cercare per nome o cognome e filtrare per ruolo e per stato (attivo, infortunato, squalificato, prestito, uscito);
- vedere per ogni giocatore presenze, gol, assist, ammonizioni, espulsioni, media voto e percentuale di partecipazione agli allenamenti;
- aprire la scheda di un giocatore toccando la sua riga: anagrafica, numero di maglia, piede preferito, ruolo primario e secondario, istruzioni individuali, foto;
- creare un nuovo giocatore con **Nuovo giocatore**, oppure aggiungere alla stagione un giocatore che la società ha già, cercandolo per nome.

Su telefono i giocatori sono schede raggruppate per reparto (portieri, difensori, centrocampisti, attaccanti). Su schermi larghi diventano una tabella.

### Partite

Scegli il periodo, filtra per stato o per competizione e tocca una partita per aprirla. Ogni partita mostra il risultato se è conclusa, oppure "Da giocare". Con **Nuova partita** inserisci avversario, data e ora, casa o trasferta, luogo, durata dei tempi, competizione e note. Le competizioni (per esempio campionato o coppa) si creano dalla stessa schermata.

Il dettaglio è diviso in schede:
- **Informazioni**: dati della partita e stato (programmata, giocata, rinviata, annullata).
- **Convocati**: scegli i giocatori, assegna il numero di maglia e indica data, ora e luogo del ritrovo. Si vede anche lo storico dei salvataggi.
- **Formazione**: scegli il modulo e tocca le posizioni sul campo per assegnare i titolari. Chi non è titolare resta in panchina. Puoi salvare anche una bozza incompleta.
- **Capitano e piazzati**: capitano e vice, rigoristi, punizioni a favore e contro, angoli a favore (battitori, saltatori in area, uno al limite, quelli che restano dietro) e angoli contro (marcatura, palo, vertice, limite, alti), più le note tattiche. Se un giocatore ha già un compito, non compare più negli altri compiti dello stesso tipo di angolo.
- **Gol**: autore, assist, tipo (normale, rigore, autogol), minuto e zona del campo da cui è partito il tiro.
- **Cartellini**: giallo, rosso o seconda ammonizione, con il minuto e chi lo ha dato.
- **Sostituzioni**: chi esce, chi entra e quando. In "Entra" compaiono solo i giocatori partiti dalla panchina.
- **Ordine degli eventi**: se più eventi cadono nello stesso minuto, si decide in che ordine sono successi.
- **Presenze e minuti**: l'app calcola quanti minuti ha giocato ciascuno, tenendo conto di cambi, espulsioni e recuperi effettivi.
- **Risultato**: si conferma il punteggio, si chiude la partita e, se serve, si riapre. Qui si inseriscono anche i voti e le valutazioni sulla squadra e sui singoli.

### Allenamenti

Le sedute sono in elenco per periodo, con filtro per stato (programmata, svolta, annullata).
- **Nuova seduta**: titolo, data, orari, luogo, obiettivo e note interne.
- **Esercizi**: nel dettaglio costruisci il programma aggiungendo esercizi con durata, finalità, numero di giocatori, materiali e spazio. Si possono riordinare, modificare e rimuovere. L'app avvisa se la durata totale supera quella della seduta.
- **Libreria**: gli esercizi che ti servono più volte si salvano nella libreria della società e si riusano in altre sedute.
- **Registro presenze**: lo si prepara con i giocatori previsti in quella data, poi per ognuno si sceglie presente, in ritardo, assente, giustificato o infortunato, con una motivazione facoltativa (senza dettagli sanitari). Salvi la bozza, chiudi il registro e, se ti accorgi di un errore, lo riapri indicando il motivo. Le chiusure alimentano la percentuale di partecipazione nella Rosa.

### Ruoli tattici

Il catalogo dei ruoli, con quelli predefiniti e quelli creati dalla società. Ogni ruolo ha un reparto, una descrizione e istruzioni per quattro fasi: possesso, non possesso, transizioni e palle inattive. Con **Nuovo ruolo** lo staff aggiunge i propri. I ruoli si assegnano ai giocatori dalla scheda in Rosa.

### Moduli tattici

Il catalogo dei moduli (4-3-3, 4-4-2…) mostrati su un campo disegnato. Per averne uno personalizzato parti da una copia di un modulo esistente, trascini le posizioni, cambi codice ed etichetta e salvi. Un modulo ha da 5 a 11 posizioni e un solo portiere. I moduli si usano poi nelle formazioni delle partite.

### Profilo e impostazioni

Il profilo mostra l'account e il contesto attivo (società, gruppo, stagione) e permette di ricaricare gli incarichi e di uscire. Nelle impostazioni scegli tema chiaro, scuro o di sistema e il colore d'accento. Le preferenze restano sul tuo dispositivo.

## Il percorso di una partita

Per capire come si usano insieme le schede, ecco la sequenza tipica:

1. **Crei la partita** da Partite, con avversario, data e ora.
2. **Prepari** nei giorni prima: salvi i convocati e il ritrovo, poi la formazione e infine capitano e piazzati. Finché la partita è programmata puoi cambiare tutto.
3. **Dopo la gara** apri la partita e avvii il consuntivo. L'app lo permette solo quando la fine teorica della partita è passata e la formazione ha tutti i titolari. In quel momento fotografa convocati e formazione, che da lì non cambiano più.
4. **Registri** gol, cartellini e sostituzioni. L'app segnala le incoerenze, per esempio un cambio che coinvolge un giocatore espulso.
5. **Controlli** minuti e presenze e, se serve, l'ordine degli eventi.
6. **Confermi il risultato** e **chiudi la partita**. Da questo momento gol, assist e cartellini entrano nelle statistiche della Rosa.
7. **Aggiungi voti e valutazioni**, se vuoi.

Se scopri un errore dopo la chiusura, puoi riaprire la partita indicando un motivo. Le statistiche vengono ritirate, correggi e richiudi.

## Scelte e tecnologie

**Un server condiviso.** I dati stanno su **Supabase** (database Postgres, accessi e archivio delle foto). Serve un server perché lo staff lavora sugli stessi dati da dispositivi diversi, con permessi diversi.

**Il database decide, l'app guida.** L'app non scrive mai direttamente nelle tabelle: chiama funzioni del database, che controllano chi sei, che incarico hai e se i dati sono validi. Tutte le tabelle hanno la sicurezza a livello di riga (RLS), quindi senza un incarico valido non si legge nulla. Le regole importanti, come un solo portiere per modulo o nessun giocatore con due compiti incompatibili su un angolo, vivono nel database e valgono per qualunque client. L'interfaccia le anticipa nascondendo le scelte non valide, così gli errori si vedono prima di salvare.

**Pacchetti principali**
- `supabase_flutter`: accesso e comunicazione con il server;
- `flutter_riverpod`: stato condiviso tra schermate (profilo, impostazioni). Filtri e ricerche, che interessano una sola schermata, restano nei widget;
- `go_router`: navigazione, con reindirizzamento in base alla sessione e ai permessi;
- `shared_preferences`: tema e colore salvati sul dispositivo;
- `flutter_dotenv`: tiene l'indirizzo del server fuori dal codice;
- `file_picker`: scelta delle foto dei giocatori;
- `uuid`: un identificativo per ogni richiesta di creazione;
- `intl` e `flutter_localizations`: interfaccia in italiano, date e ora a 24 ore.

**Scelte che fanno la differenza**
- **Niente sovrascritture.** Ogni salvataggio porta con sé la versione che l'utente ha letto. Se nel frattempo un collega ha salvato, l'app lo segnala invece di cancellare il suo lavoro.
- **Niente duplicati.** Ogni creazione ha un identificativo: se la risposta si perde e l'utente riprova, la partita non viene creata due volte.
- **Bozze protette.** Se lasci una scheda con modifiche non salvate, l'app chiede cosa fare. Succede per le schede di una partita e per le presenze degli allenamenti.
- **Storico e fotografie.** Distinta, formazione, piano tattico, cambi, valutazioni e chiusure dei registri sono salvati come versioni. All'avvio del consuntivo l'app fotografa convocati e formazione, così ciò che è successo in campo non cambia se poi si modifica la rosa.
- **Layout adattivo.** Su telefono si naviga a schermo intero, su schermi larghi si affiancano elenco e dettaglio.
- **Attese ed errori gestiti.** Ogni caricamento mostra l'attesa, ogni errore ha un messaggio chiaro con la possibilità di riprovare, e durante un salvataggio i controlli si disattivano.

## Cose da sapere

- **Dati di prova.** La società di prova contiene giocatori, partite già giocate e da giocare e sedute di allenamento, così puoi vedere ogni funzione senza partire da zero.
- **Modifiche e fasi.** Convocati, formazione e piano si modificano solo prima della gara. Dopo l'avvio del consuntivo si lavora su gol, cartellini e cambi. Dopo la chiusura servono una riapertura e un motivo.
- **Test.** `flutter test` verifica la logica locale: filtri e ricerca della Rosa, controllo delle bozze, funzioni di supporto delle partite e dialogo di uscita. Non coprono il database.
- **Piattaforme.** Provata su Android e Web. Le cartelle per iOS, macOS, Windows e Linux sono quelle generate da Flutter e non sono state verificate.
