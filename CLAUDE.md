# Sottoghiaccio · note per Claude Code

Gioco Android in Flutter, puzzle a blocchi originale: si fanno cadere macerie
per aprire la strada a una palombara che cammina da sola verso il fondale, mentre il ghiaccio
scende dall'alto. Lingua del progetto: **italiano** (commenti, commit, testi). L'utente parla italiano.

## Comandi

```bash
./tool/android.sh        # prima volta: genera android/ (NON è nel repo) e lo adatta
flutter pub get
flutter analyze
flutter test             # include il bilanciamento: l'IA gioca tutti i livelli
flutter run
```

`tool/android.sh` lancia `flutter create`, poi: nome app, icona (`tool/icon`), minSdk 23
(Firebase), permesso INTERNET, targetSdk 36 (Google Play), lint di release spento (crasha su
firebase_core), firma "upload" letta da variabili d'ambiente. Se si rigenera android/ va rilanciato.

CI: `.github/workflows/build.yml` a ogni push compila, testa, e pubblica l'APK nella release
`prova` del repo (pre-release, sovrascritta ogni volta) + artifact `sottoghiaccio-aab`.
Firma AAB: segreti `UPLOAD_KEYSTORE_BASE64`, `UPLOAD_STORE_PASSWORD`, `UPLOAD_KEY_ALIAS`,
`UPLOAD_KEY_PASSWORD` (vedi `tool/crea_chiave.md`). Finché mancano firma con chiave di prova.

## Struttura

- `lib/core/` regole pure, senza Flutter (testabili):
  - `game.dart` motore: griglia 8×15, pezzi propri (2/3/5 quadretti, **mai i 7 tetramini**,
    e nessun nome o riferimento a giochi con marchio, né nel codice né nei testi), palombara (`step`/`path`), ghiaccio, ossigeno, speciali,
    creature (`Critter`: granchio, medusa), anguilla, corrente, piovra, combo, undo (`_Saved`)
  - `levels.dart` 20 livelli a mano + `Cell` (anche id 20–24 solo per la guida) e simboli mappa:
    `#` roccia `v` vetro `a` cassa d'aria `i` cassa calda `p` piccone `b` bolla `c` corallo
    `x` cassa esplosiva (piovra) `k` granchio
  - `bot.dart` IA (versus e test), `floors.dart` piani generati della Discesa (validati con l'IA),
    `daily.dart` sfida del giorno, `stars.dart` stelle e par, `perks.dart`, `level_code.dart`
    (codici `SG1.` dell'editor)
- `lib/ui/` schermate: `game_screen.dart` (tutte le modalità), `board_painter.dart`, `art.dart`
  (disegni), `home_screen.dart`, editor, negozio, trofei, guida, opzioni, online
- `lib/online.dart` versus online su Firebase Realtime Database (accesso anonimo, coda per partita
  veloce, stanze con codice di 5 lettere, stato del campo come stringa ogni 250 ms, `hits` per gli
  attacchi). Config in `FirebaseOptions` nel codice (niente google-services.json né plugin gradle).
  Regole del database: `tool/database.rules.json`, si pubblicano con
  `firebase deploy --only database --project sottoghiaccio` (vedi `firebase.json`). DB: europe-west1.
  Ogni modifica alle regole va provata prima con `tool/prova_regole.py` sugli emulatori
  (comando nel README): se cambia un passaggio di `online.dart`, aggiorna anche lo script.
  Classifiche (`Rankings` in `online.dart`, punteggi in `core/ranking.dart`, schermata
  `ui/ranking_screen.dart`): `daily/<aaaammgg>/<uid>` un solo invio al giorno, `descent/<uid>`
  solo se il record sale. Facoltative: si entra scegliendo un nome (`Store.ranked`).
- `lib/i18n.dart` italiano/inglese: ogni testo è `tr('italiano', 'english')` accanto al codice.
  Attenzione: `tr(...)` non è const, quindi niente `const` sui widget che lo contengono.
- `lib/store.dart` salvataggi (shared_preferences), `lib/music.dart`, `lib/audio.dart`
- `assets/sounds`, `assets/music`: generati con script Python, nessun file di terzi
- `docs/prototipo.html` prototipo web originale (regole vecchie, non più allineato)
- `store/scheda.md` testi Play Store, risposte sicurezza dati e IARC
- Repo pensato per essere pubblico (licenza MIT): niente segreti, email personali o chiavi nei
  file; le email dei commit sono quelle impostate nel repo (gmail).

## Regole di lavoro

- Dopo modifiche a regole o livelli guarda il test "ogni livello si può vincere": stampa vittorie e
  cause di sconfitta. Soglia: >10/40 (piovra >3/40). Nessuna riga di mappa deve partire piena.
- Il versus (IA e online) usa `versusLevels`: niente livelli della piovra.
- Regole di gioco già decise con l'utente (come l'originale): il pezzo può sporgere nel ghiaccio e
  posandolo la parte sopra viene tagliata; se un pezzo non ha spazio si distrugge (non si perde);
  si perde solo se il ghiaccio prende la palombara o finisce l'ossigeno. Versus: 2/3/4 righe
  mandano 1/2/4 righe di roccia sul fondo dell'avversaria.
- Comandi in stile console (croce + bottoni tondi Ruota/Cala), opzioni per mancini e scambio
  Ruota/Cala, "Vieni qui" = tocca il pulsante poi una colonna.

## Stato e prossimi passi

- Fatto: 20 livelli, stelle, trofei, sfida del giorno, perle e negozio, creature e piovra,
  editor, musica, tutorial, versus IA, versus online (da collaudare su due telefoni),
  classifiche (sfida di oggi e Discesa; regole del database da pubblicare con firebase deploy).
- Play Store: il vecchio account sviluppatore dell'utente è stato chiuso per inattività; serve un
  account personale nuovo (test chiuso 12 tester × 14 giorni). Mancano: chiave di firma, schermate,
  immagine in evidenza 1024×500, verifica marchio "Sottoghiaccio" su EUIPO/UIBM.
- Informativa privacy: documento Claude "Sottoghiaccio · Informativa sulla privacy"
  (contatto dadokkio@gmail.com), da rendere pubblico per il link.
- Idee non fatte: accesso con Google (serve SHA-1 su Firebase), chat/amici online, classifica settimanale
  o del versus.
