# Sottoghiaccio

Puzzle di blocchi per Android. Una palombara cammina da sola tra le macerie: aprile la strada fino al fondale prima che il ghiaccio la raggiunga o che finisca l'ossigeno.

## Installarlo sul telefono

A ogni push su `main`, GitHub compila l'app e mette `sottoghiaccio.apk` nella release **prova**. Aprila dal telefono, scarica l'APK e consenti l'installazione dal browser.

## Compilarlo sul computer

```bash
./tool/android.sh      # solo la prima volta: genera android/
flutter run
flutter test
```

La cartella `android/` non è nel repo: la genera lo script con la versione di Flutter installata.

## Com'è fatto

- `lib/core/`: regole, livelli e IA, senza dipendenze da Flutter
- `lib/ui/`: schermate e disegni
- `lib/i18n.dart`: italiano e inglese, con `tr('italiano', 'english')` accanto a ogni scritta
- `assets/sounds/`: suoni generati, nessun file di terzi
- `docs/prototipo.html`: il prototipo web da cui è partito

I livelli stanno in `lib/core/levels.dart`: `#` roccia, `v` vetro, `a` cassa d'aria, `i` cassa calda, `p` piccone, `b` bolla, `c` corallo.

## Da fare

- [x] Discesa roguelike: piani generati e un potenziamento a scelta tra tre ogni tre piani
- [x] Impostazioni (lingua, suoni, vibrazione, anteprima passi, comandi per mancini) e pagina dei blocchi speciali
- [x] Stelle, trofei, sfida del giorno, perle e negozio, creature e piovra, editor, musica, tutorial
- [x] Versus online con Firebase: partita veloce e stanze con codice (regole del database in `tool/database.rules.json`)
- [x] Icona dell’app (`tool/icon`, copiata da `tool/android.sh`)
- [ ] Prima del Play Store: pezzi diversi dai sette classici, chiave di firma propria
