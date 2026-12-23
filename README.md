# Sottoghiaccio

Puzzle a blocchi per Android. Una palombara cammina da sola tra le macerie: fai cadere i pezzi
per aprirle la strada fino al fondale, prima che il ghiaccio la raggiunga o che finisca l'ossigeno.

<p align="center">
  <img src="docs/img/partita.gif" width="270" alt="Una partita: i pezzi cadono, le righe piene si cancellano e la palombara scende fino alla cassa sul fondale">
</p>

<p align="center">
  <img src="docs/img/home.png" width="250" alt="Schermata iniziale con la sfida del giorno e le tre modalità">
  <img src="docs/img/partita.png" width="250" alt="Una partita: campo, pezzi in arrivo, ossigeno e comandi">
  <img src="docs/img/sfida.png" width="250" alt="Sfida contro l'IA: a destra il campo dell'avversaria">
</p>

- **Avventura**: 20 livelli fatti a mano, con stelle e blocchi speciali (vetro, casse d'aria,
  piccone, bolle, corallo…), creature e la piovra
- **Discesa**: piani generati sempre più profondi, con un potenziamento ogni tre piani
- **Sfida del giorno**: un piano uguale per tutti, un solo tentativo
- **Sfida**: contro l'IA o online contro un'altra persona (partita veloce o stanza con codice)
- **Classifiche** facoltative per la sfida del giorno e la Discesa
- Editor di livelli condivisibili, negozio con le perle, trofei, tutorial
- Italiano e inglese

Musica e suoni sono generati da script: nessun file di terzi.

## Installarlo sul telefono

A ogni push su `main` GitHub Actions compila l'app e pubblica `sottoghiaccio.apk` nella
release [**prova**](https://github.com/dadokkio/sottoghiaccio/releases/tag/prova).

1. Dal telefono apri la release e scarica `sottoghiaccio.apk`.
2. Aprilo: Android chiede di consentire l'installazione di app dal browser (o dal gestore file).
   Consentila solo per questa installazione.
3. Gli aggiornamenti successivi si installano sopra, senza perdere i progressi.

Serve Android 6.0 o successivo. È una build di prova: la versione per il Play Store arriverà più avanti.

## Compilarlo sul computer

### Cosa serve

- [Flutter](https://docs.flutter.dev/get-started/install) canale stable, versione recente
  (3.32 o successiva)
- JDK 17
- Android SDK (con Android Studio, oppure solo gli strumenti da riga di comando)

Controlla che sia tutto a posto con `flutter doctor`.

### Primi passi

La cartella `android/` non è nel repo: la genera lo script con la versione di Flutter installata
e la adatta (nome, icona, Android minimo 6, permesso di rete, Android 16 per Google Play).

```bash
./tool/android.sh
```

```bash
flutter pub get
```

Se si aggiorna Flutter e qualcosa non compila, cancella `android/` e rilancia lo script.

### Provare, testare, compilare

Con un telefono collegato via USB (debug USB attivo) o un emulatore acceso:

```bash
flutter run
```

I test includono il bilanciamento: l'IA gioca tutti i livelli e controlla che si possano vincere.

```bash
flutter test
```

Per l'APK da installare a mano:

```bash
flutter build apk --release
```

Il file è in `build/app/outputs/flutter-apk/app-release.apk`. Si installa con:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Senza chiave di firma la build è firmata con la chiave di debug del computer: va bene per provarla,
non per il Play Store. Per il pacchetto del Play Store (`flutter build appbundle`) e la chiave di
caricamento vedi [tool/crea_chiave.md](tool/crea_chiave.md).

## Online

Sfida online e classifiche usano Firebase (accesso anonimo e Realtime Database). La configurazione
del progetto è in `FirebaseOptions` dentro [lib/online.dart](lib/online.dart): sono identificativi
pubblici dell'app, non segreti. La sicurezza la fanno le regole del database,
in [tool/database.rules.json](tool/database.rules.json).

Per pubblicare le regole (serve la [CLI di Firebase](https://firebase.google.com/docs/cli)):

```bash
firebase deploy --only database --project sottoghiaccio
```

Prima di pubblicarle si possono provare sugli emulatori locali di Firebase (serve Java):
lo script simula ogni passaggio del versus e delle classifiche, più una serie di abusi che
devono essere rifiutati.

```bash
firebase emulators:exec --only auth,database --project sottoghiaccio "python3 tool/prova_regole.py"
```

In un fork usa un tuo progetto Firebase: abilita l'accesso anonimo e il Realtime Database,
sostituisci `FirebaseOptions` in `lib/online.dart` e pubblica le regole con `--project <il-tuo-progetto>`.

## Com'è fatto

- `lib/core/`: regole del gioco, livelli, IA, piani generati, punteggi. Niente Flutter, si testa da solo
- `lib/ui/`: schermate e disegni (tutto disegnato in codice, nessuna immagine)
- `lib/online.dart`: versus online e classifiche
- `lib/i18n.dart`: italiano e inglese, con `tr('italiano', 'english')` accanto a ogni scritta
- `assets/`: suoni e musica generati
- `tool/`: script per `android/`, icona, regole del database, istruzioni per la chiave di firma
- `store/`: testi e icona per il Play Store
- `docs/prototipo.html`: il prototipo web da cui è partito (regole vecchie)

I livelli stanno in `lib/core/levels.dart`, disegnati a caratteri: `#` roccia, `v` vetro,
`a` cassa d'aria, `i` cassa calda, `p` piccone, `b` bolla, `c` corallo, `x` cassa esplosiva,
`k` granchio.

## Licenza

Rilasciato con licenza [MIT](LICENSE). La licenza non dà diritti sul nome "Sottoghiaccio":
se pubblichi una tua versione, dalle un nome e un'icona diversi, così nessuno la confonde con questa.
