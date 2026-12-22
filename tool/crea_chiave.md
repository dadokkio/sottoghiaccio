# Chiave di caricamento per Google Play

Da fare una volta sola, sul tuo computer (serve Java, che c'è con Android Studio).

```bash
keytool -genkeypair -v -keystore upload.jks -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000
```

Ti chiede una password e qualche dato (nome, città): scrivili come vuoi.
**Conserva `upload.jks` e la password in un posto sicuro** (per esempio un gestore di password).
Non va mai nel repository.

Poi la passi a GitHub come segreti del repo:

```bash
gh secret set UPLOAD_KEYSTORE_BASE64 --repo dadokkio/sottoghiaccio < <(base64 -w0 upload.jks)
gh secret set UPLOAD_STORE_PASSWORD --repo dadokkio/sottoghiaccio
gh secret set UPLOAD_KEY_PASSWORD --repo dadokkio/sottoghiaccio
gh secret set UPLOAD_KEY_ALIAS --repo dadokkio/sottoghiaccio --body upload
```

Su Mac usa `base64 -i upload.jks` al posto di `base64 -w0 upload.jks`.
Le due password sono quella scelta sopra (se non ne hai data una diversa per la chiave, è la stessa).

Da quel momento ogni build produce `sottoghiaccio-aab` tra gli artifact dell'esecuzione,
firmato e pronto da caricare in Play Console. Con "Firma delle app di Google Play"
la chiave finale la tiene Google: se perdi `upload.jks` si può chiedere di sostituirla.
