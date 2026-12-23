# Chiave di caricamento

Una chiave sola firma l'APK di prova e l'AAB per Google Play. Si crea una volta sola, sul tuo
computer (serve Java).

## 1. Creare la chiave

Tienila fuori dal repository, per esempio in `~/.android/`:

```bash
keytool -genkeypair -v -keystore ~/.android/sottoghiaccio-upload.jks -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=Sottoghiaccio"
```

Ti chiede una password: sceglila lunga e salvala subito in un gestore di password.
**Conserva il file `.jks` e la password**: fai una copia del file fuori dal computer (per esempio
nel gestore di password, come allegato). Non va mai nel repository (`*.jks` è già in `.gitignore`).

## 2. Passarla a GitHub

```bash
gh secret set UPLOAD_KEYSTORE_BASE64 --repo dadokkio/sottoghiaccio < <(base64 -w0 ~/.android/sottoghiaccio-upload.jks)
gh secret set UPLOAD_STORE_PASSWORD --repo dadokkio/sottoghiaccio
gh secret set UPLOAD_KEY_PASSWORD --repo dadokkio/sottoghiaccio
gh secret set UPLOAD_KEY_ALIAS --repo dadokkio/sottoghiaccio --body upload
```

I due comandi delle password te la chiedono senza mostrarla. È la stessa per entrambi, se a
`keytool` non ne hai data una diversa per la chiave. Su Mac usa `base64 -i` al posto di `base64 -w0`.

Dalla build successiva APK (release `prova`) e AAB (artifact `sottoghiaccio-aab`) sono firmati
con questa chiave. **La prima volta l'APK nuovo non si installa sopra quello vecchio**, firmato con
la chiave di prova: disinstalla l'app dal telefono (perdi i progressi) e installa quella nuova.

## 3. Limitare la chiave Firebase

L'impronta SHA-1 della chiave:

```bash
keytool -list -v -keystore ~/.android/sottoghiaccio-upload.jks -alias upload | grep SHA1
```

1. [Google Cloud](https://console.cloud.google.com) → progetto **sottoghiaccio** → API e servizi →
   Credenziali → la chiave che finisce con `…bl_w4Q`.
2. **Limitazioni delle applicazioni → App Android → Aggiungi**: nome pacchetto
   `io.github.dadokkio.sottoghiaccio` e l'impronta SHA-1 qui sopra.
3. **Limitazioni delle API → Limita chiave**: Identity Toolkit API, Token Service API,
   Firebase Installations API. Salva.
4. Prova dopo qualche minuto con l'APK nuovo: Sfida online e Classifiche devono collegarsi.
   Se dicono "Collegamento non riuscito", ricontrolla pacchetto e impronta.

Quando l'app sarà su Google Play con "Firma delle app di Google Play", Google firma con una sua
chiave: aggiungi allo stesso punto anche lo SHA-1 che trovi in Play Console → Configurazione →
Integrità dell'app → Firma dell'app. Se perdi la chiave di caricamento, da lì si può chiedere
di sostituirla.
