# Scheda Palestra

App per gestire la scheda di allenamento e seguire i propri progressi. **Funziona tutta offline**: niente account, niente cloud, nessun dato raccolto.

- **iPhone** (uso principale): in palestra apri l'esercizio, regoli peso e ripetizioni e premi **Serie fatta** (4 × 10 → **3 × 10 mancanti**, anello 0/4 → 1/4); il **timer di recupero parte da solo** e lo vedi anche a **schermo bloccato e nella Dynamic Island**, con i pulsanti +15s e Salta.
- **Web nel browser** (comodo dal PC): crei e modifichi le schede con tastiera e schermo grande.
- **Progressi**: storico di ogni allenamento e grafici per esercizio (peso massimo, massimale stimato, volume).

Per passare dati tra dispositivi si usano file `.json`: una **scheda** (PC → telefono, o trainer → cliente) oppure un **backup completo** (schede + storico).

## Gratis e Pro

L'esperienza in palestra è **sempre gratis e completa**. Pro (acquisto in-app **una tantum**, nessun abbonamento) aggiunge:

| Gratis | Pro |
|---|---|
| Allenamento, timer, notifica, peso proposto | — |
| Fino a **2 schede** (aggiornare una scheda già presente con un file è sempre possibile) | Schede illimitate |
| Storico e grafici degli **ultimi 30 giorni** | Tutto lo storico |
| Grafico del peso massimo (o ripetizioni) | Anche massimale stimato e volume |
| Esporta/importa schede, **ripristina** un backup | **Crea** il backup completo |
| Tema chiaro/scuro | Colori dell'app (blu, viola, rosa, grafite) |

Regole seguite: gli allenamenti più vecchi **non vengono mai cancellati** (sono solo nascosti, con Pro tornano tutti); la schermata Pro si apre solo quando tocchi una funzione Pro o dal menu, **mai durante l'allenamento** e mai all'avvio; il ripristino di un backup è sempre gratis.

Codice: `lib/services/pro.dart` (limiti in `FreeLimits`, id prodotto in `kProProductId`), `lib/services/pro_store_appstore.dart` (StoreKit tramite il plugin ufficiale `in_app_purchase`), `lib/ui/pro_screen.dart`. L'acquisto viene ricordato sul dispositivo, quindi Pro funziona anche offline. Sul web Pro non si può comprare (gli acquisti Apple esistono solo nell'app iPhone).

Nelle build di sviluppo (debug) c'è "Simula Pro" in Impostazioni e "Simula acquisto" nella schermata Pro, per provare tutto senza App Store; nelle build pubblicate non esistono.

## Funzioni

| | |
|---|---|
| Schede | più schede, una "in uso"; crea, rinomina, duplica, elimina, scheda di esempio |
| Giorni | A/B/C…, riordino trascinando ≡, duplica giorno; sulla home "Ultima volta: …" per ogni giorno |
| Esercizi | nome (con suggerimenti), serie, ripetizioni (`10`, `8-12`, `45 s`), recupero, peso di partenza, **incremento pesi** (Auto: 0,5 kg sotto i 10 kg, 1 kg fino a 25, poi 2,5; oppure fisso 0,5/1/1,25/2/2,5/5), note; "Salva e aggiungi un altro" |
| Allenamento | tocco sulla card = la apre (peso e ripetizioni proposti, −/+); **Serie fatta** = registra e fa partire il recupero; la card aperta si porta da sola in vista; "Annulla" subito dopo; **⋮** (o pressione lunga) per correggere una serie, toglierla, azzerare, segnare tutto o avviare solo il recupero |
| Schermata di blocco | Live Activity (iOS 16.1+), anche nella Dynamic Island. **Tra una serie e l'altra**: esercizio, "Serie 3 di 4 · 10 rip.", **− peso +** e **Fatta**. **Durante il recupero**: conto alla rovescia con barra, **+15s** e **Salta**, e cosa viene dopo. I pulsanti (iOS 17+) funzionano senza sbloccare e con l'app chiusa; segue l'esercizio aperto nell'app; riaprendo l'app si ritrova tutto allineato |
| Peso proposto | quello della **stessa serie dell'ultimo allenamento** con quell'esercizio (riconosciuto per nome, anche in un'altra scheda); se cambi il peso durante l'allenamento, le serie successive lo mantengono; la prima volta, quello della scheda |
| Timer | conto alla rovescia, −15 s / +15 s, Salta; notifica a schermo bloccato; riprende se l'app viene chiusa |
| Storico | ogni allenamento concluso viene salvato (anche se interrotto o dimenticato aperto per più di 6 ore); dettaglio con serie, durata, volume; eliminabile con "Annulla" |
| Grafici | per esercizio: peso massimo, massimale stimato (Epley), volume (o ripetizioni per gli esercizi a corpo libero); record, ultima volta, progresso |
| Backup | file con tutte le schede e lo storico; il ripristino **aggiunge** ciò che manca e non cancella niente |
| Impostazioni | aspetto automatico/chiaro/scuro, colore, backup, importa, ripristina acquisti |
| Aspetto | carattere Inter incluso nell'app, card chiare con bordo sottile su sfondo grigio caldo, tema chiaro/scuro automatico, layout centrato sul PC |

## Avvio

Serve Flutter (testato con 3.47.5).

```bash
flutter pub get
flutter test                 # 55 test (+3 saltati: generatore icone)
flutter run -d chrome        # versione web su http://localhost:3100
```

La porta web è fissa (`web_dev_config.yaml`): i dati della versione web stanno nel browser e sono legati all'indirizzo, quindi con una porta diversa sembrerebbero spariti.

### Sul tuo iPhone (installazione rapida)

```bash
./tool/installa_iphone.sh          # versione release, si apre anche senza cavo
./tool/installa_iphone.sh --pro    # idem, con Pro sbloccato (solo per il tuo telefono)
```

`--pro` usa `--dart-define=PRO_SVILUPPATORE=true`: **non usarlo mai** per le build destinate a TestFlight o all'App Store (`flutter build ipa` senza opzioni).

### Sul tuo iPhone (da Xcode, la prima volta)

1. Apri `ios/Runner.xcworkspace` in Xcode → target *Runner* → *Signing & Capabilities* → scegli il tuo *Team* (va bene anche un Apple ID gratuito).
2. Collega l'iPhone e attiva la *Modalità sviluppatore* (Impostazioni → Privacy e sicurezza).
3. `flutter run --release -d <iPhone>` (la lista dei dispositivi si vede con `flutter devices`).

`flutter run` senza `--release` installa la versione di debug, che su iPhone si apre **solo collegata al Mac**: per averla sempre sul telefono serve `--release`.

Con un Apple ID gratuito l'app installata scade dopo 7 giorni (poi va reinstallata, i dati restano); con l'Apple Developer Program (99 €/anno) dura un anno, si può usare TestFlight e si può pubblicare.

## Spostare i dati

**Una scheda dal PC al telefono**
1. Sul PC (web): menu ⋮ → **Esporta scheda (file)** → viene scaricato `scheda-….json`.
2. Mandalo all'iPhone: AirDrop, iCloud Drive, mail, WhatsApp…
3. Sull'iPhone: menu ⋮ → **Importa da file**. Se la scheda c'è già puoi **sostituirla** (aggiornamento) o **tenerle entrambe**.

**Tutto (schede + storico)**: menu ⋮ → **Backup completo**, poi sull'altro dispositivo **Importa da file** con lo stesso file. Consigliato ogni tanto come copia di sicurezza: i dati stanno solo sul dispositivo (sull'iPhone sono inclusi anche nel backup iCloud del telefono).

## Struttura del codice

```
lib/
  models/models.dart           Scheda, Giorno, Esercizio, Serie, Allenamento in corso, Storico
  data/app_state.dart          stato, peso proposto, storico, salvataggio locale
  data/plan_file.dart          file .json di una scheda (formato v2; legge anche v1)
  data/backup_file.dart        file di backup completo
  services/rest_timer.dart     timer di recupero (basato sull'orario di fine)
  services/notifications.dart  notifica di fine recupero (iOS)
  services/file_transfer.dart  esporta/importa file (web e iPhone)
  services/live_activity.dart  stato inviato alla Live Activity
  ui/                          schermate (allenamento, modifica, progressi)
ios/RestActivity/              estensione Live Activity (SwiftUI): aspetto e pulsanti
ios/Runner/RestActivityController.swift  Live Activity: coda delle serie, Fatta, −/+ peso, +15s, Salta (anche ad app chiusa)
```

## Pubblicazione: cosa manca

**App Store**
- [ ] Apple Developer Program (99 €/anno).
- [ ] App Store Connect → *Accordi, imposte e banche*: firmare l'accordo **App a pagamento** e inserire dati bancari e fiscali (senza questo gli acquisti in-app non funzionano).
- [ ] Iscriversi all'**App Store Small Business Program** (commissione 15% invece del 30%).
- [ ] Creare l'acquisto in-app: *Monetizzazione → Acquisti in-app → +* → tipo **Non consumabile**, ID prodotto `com.pietroplati.schedaPalestra.pro` (deve coincidere con `kProProductId`), prezzo (es. 9,99 €), nome e descrizione in italiano, screenshot della schermata Pro per la revisione.
- [ ] Prova acquisti: in App Store Connect → *Utenti e accesso → Sandbox* crea un tester, poi sull'iPhone *Impostazioni → Sviluppatore → Account sandbox*. In alternativa, in Xcode: *File → New → StoreKit Configuration File*, aggiungi il prodotto con lo stesso ID e selezionalo in *Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration* (funziona avviando l'app da Xcode).
- [ ] Dichiarazione di "operatore commerciale" (DSA) per vendere nell'UE; sentire un commercialista per la parte fiscale.
- [ ] Nome definitivo e bundle id (ora `com.pietroplati.schedaPalestra`), da cambiare in Xcode prima del primo invio.
- [x] Icona dell'app: marchio disegnato in codice (`lib/ui/widgets/app_logo.dart`), varianti chiara/scura/tinta per iOS; si rigenera con `./tool/genera_icone.sh`.
- [x] Privacy policy completa: nell'app (Impostazioni → Privacy) e come pagina web `web/privacy.html`; pagina di supporto `web/supporto.html`. Unica fonte: `lib/legal/privacy_policy.dart`, pagine rigenerate con `dart run tool/genera_privacy.dart`.
- [ ] **Email di contatto**: impostare `kContactEmail` in `lib/legal/privacy_policy.dart` (ora c'è un segnaposto) e rigenerare le pagine.
- [x] Manifest privacy (`ios/Runner/PrivacyInfo.xcprivacy`), dichiarazione crittografia (`ITSAppUsesNonExemptEncryption = NO`), schermata di avvio col logo.
- [x] Testi della scheda App Store, risposte al questionario privacy e note per la revisione: `docs/app_store.md`.
- [ ] Screenshot per iPhone 6,9" (sequenza consigliata in `docs/app_store.md`).
- [ ] Prova su un iPhone vero (le notifiche a schermo bloccato non si possono verificare nel simulatore).

**Web**
- [ ] `./tool/build_web.sh` (non `flutter build web` da solo: lo script carica motore grafico e caratteri dal tuo sito invece che da Google, come dichiarato nella privacy) e pubblicazione della cartella `build/web` su un hosting statico gratuito (GitHub Pages, Netlify, Cloudflare Pages). Così diventano pubbliche anche `privacy.html` e `supporto.html`, i cui indirizzi vanno inseriti su App Store Connect.

**Possibili aggiunte dopo**
- Inglese (adesso l'app è solo in italiano).
- Aprire un file `.json` toccandolo direttamente da AirDrop/File.
- Schermo sempre acceso durante l'allenamento.
- Sincronizzazione automatica online (account + database): non serve per nessuna funzione attuale, solo per evitare il passaggio tramite file.
- Altre funzioni Pro: widget, Apple Watch.
- Android (il codice è già compatibile).
