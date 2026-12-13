# Scheda App Store — testi pronti

Da copiare in App Store Connect. Lingua principale: **Italiano**; in fondo i testi per la localizzazione **inglese** (*Aggiungi lingua → Inglese (Stati Uniti)* e *Inglese (Regno Unito)*). I limiti di caratteri sono quelli di Apple.

## Informazioni sull'app

| Campo | Valore |
|---|---|
| Nome (max 30) | Scheda Palestra |
| Sottotitolo (max 30) | Serie, recupero e progressi |
| Categoria principale | Salute e fitness |
| Categoria secondaria | Sport |
| Classificazione per età | 4+ (nessun contenuto da segnalare nel questionario) |
| Bundle ID | `com.pietroplati.schedaPalestra` |
| Copyright | 2026 Pietro Plati |
| URL privacy | `https://<dominio-della-versione-web>/privacy.html` (inglese: `privacy-en.html`) |
| URL di supporto | `https://<dominio-della-versione-web>/supporto.html` (inglese: `support.html`) |

Se il nome "Scheda Palestra" risultasse già occupato, alternative: "Scheda Palestra – Allenamento", "La mia Scheda Palestra".

## Testo promozionale (max 170, modificabile senza nuova revisione)

> Fotografa la scheda di carta e allenati: premi "Serie fatta" e il recupero parte da solo, anche sulla schermata di blocco. Superserie, piramidali e drop inclusi.

## Descrizione (max 4000)

> Scheda Palestra trasforma la scheda di carta in un'app semplice da usare mentre ti alleni.
>
> LA SCHEDA IN UN MINUTO
> • Fotografa la scheda di carta: esercizi, serie, ripetizioni e recuperi si compilano da soli (il testo viene letto sul telefono)
> • Il tuo personal trainer ti dà un codice QR? Inquadralo con la fotocamera e la scheda si apre nell'app
> • Apri le schede ricevute su WhatsApp, AirDrop o Mail con un tocco
> • Oltre 100 esercizi pronti, con gruppo muscolare, oppure scrivi i tuoi
> • Comoda anche dal computer, con la versione web
>
> SCHEDE VERE, COME QUELLE DELLA PALESTRA
> • Piramidali (12/10/8/6), superserie e circuiti senza recupero tra gli esercizi
> • Serie di riscaldamento e drop set, registrati a parte e fuori dai record
> • Tempo di esecuzione e note per ogni esercizio
>
> IN PALESTRA, SENZA PENSARCI
> • Apri l'esercizio, regola peso e ripetizioni con − e +, premi "Serie fatta"
> • Il timer di recupero parte da solo: vibrazione e suono alla fine
> • Il recupero si vede sulla schermata di blocco e nella Dynamic Island, con +15s e Salta senza sbloccare il telefono
> • Il peso proposto è quello che hai usato l'ultima volta, serie per serie
> • 4 × 10 diventa 3 × 10 mancanti: vedi sempre a che punto sei
> • Gli allenamenti conclusi possono finire in Apple Salute e Fitness
>
> I TUOI PROGRESSI
> • Storico di ogni allenamento con pesi e ripetizioni
> • Grafici per esercizio: peso massimo, massimale stimato e volume
> • Record e miglioramenti dal primo giorno
>
> PRIVACY PRIMA DI TUTTO
> • Nessun account, nessuna pubblicità, nessun dato raccolto
> • Tutto resta sul tuo telefono e funziona anche senza connessione
>
> SCHEDA PALESTRA PRO
> Con un pagamento unico, senza abbonamento: schede illimitate, schede da foto illimitate (la prima è gratis), tutto lo storico, grafici avanzati (massimale stimato e volume), backup completo e colori dell'app. L'allenamento, il timer, il peso proposto, i QR e Apple Salute restano sempre gratis.
>
> Disponibile in italiano e in inglese.

## Parole chiave (max 100, separate da virgola senza spazi)

```
allenamento,timer,pesi,gym,workout,massimale,bodybuilding,fitness,diario,superserie,piramidale,forza
```

(Non ripetere parole già presenti nel nome o nel sottotitolo: Apple le considera comunque.)

## Novità di questa versione (prima pubblicazione)

> Prima versione di Scheda Palestra. Buon allenamento!

## Privacy dell'app (questionario "Privacy dell'app")

- Raccogli dati da questa app? → **No, non raccogliamo dati da questa app.**
- Risultato in etichetta: **Dati non raccolti**.
- Salute, fotocamera e foto restano sul dispositivo (gli allenamenti scritti in Salute li gestisce Apple, le foto vengono lette e scartate): per Apple non sono "dati raccolti", perché non lasciano il dispositivo verso lo sviluppatore o terzi.

Coerente con `ios/Runner/PrivacyInfo.xcprivacy` e con l'informativa (`lib/legal/privacy_policy.dart`).

## Acquisto in-app

| Campo | Valore |
|---|---|
| Tipo | Non consumabile |
| Nome di riferimento | Pro |
| ID prodotto | `com.pietroplati.schedaPalestra.pro` (deve coincidere con `kProProductId`) |
| Prezzo | a scelta (es. 9,99 €) |
| Nome visualizzato | Scheda Palestra Pro |
| Descrizione (max 45) | Schede illimitate, storico e grafici completi |
| Screenshot per la revisione | la schermata "Scheda Palestra Pro" dell'app |
| Note per la revisione | Sblocca schede illimitate, schede da foto illimitate, storico completo, grafici avanzati, backup completo e colori. Si apre da Impostazioni → Scheda Palestra Pro. |

## Note per la revisione dell'app (App Review)

> L'app non richiede login né account: tutti i dati restano sul dispositivo.
> Per provarla subito: alla prima apertura tocca "Prova con una scheda di esempio", poi apri un giorno, apri un esercizio e premi "Serie fatta": parte il timer di recupero, visibile anche sulla schermata di blocco (Live Activity, pulsanti +15s e Salta da iOS 17).
> L'acquisto in-app non consumabile "Scheda Palestra Pro" si apre da Impostazioni → Scheda Palestra Pro; "Ripristina acquisti" è nella stessa schermata e in Impostazioni.
> HealthKit: solo scrittura. Se l'utente attiva Impostazioni → "Salva gli allenamenti in Salute", a fine allenamento l'app salva un HKWorkout di tipo "traditional strength training" con orario di inizio e fine. Non legge nessun dato di Salute; nulla lascia il dispositivo.
> Fotocamera e foto: usate solo da "Fotografa la scheda di carta" / menu ⋮ → "Importa da foto"; il testo è riconosciuto sul dispositivo con Vision e le foto non vengono salvate.
> Codici QR: "Condividi con QR" mostra un link schedapalestra:// che contiene la scheda; inquadrandolo con la Fotocamera di iOS la scheda si importa.

## Screenshot

Obbligatori per iPhone da 6,9" (1320 × 2868 px). Sequenza consigliata, con una frase breve in alto su ogni immagine:

1. Allenamento con una card aperta e "Serie fatta" — "Apri, regola, Serie fatta"
2. Timer di recupero nell'app — "Il recupero parte da solo"
3. Schermata di blocco con la Live Activity — "Anche a schermo bloccato"
4. Grafico di un esercizio — "Guarda i tuoi progressi"
5. Revisione della scheda da foto — "Fotografa la scheda di carta"
6. Superserie nell'allenamento — "Superserie, piramidali e drop"
7. Codice QR — "Dal trainer al telefono con un QR"
8. Schermata Pro — "Pagamento unico, niente abbonamenti"

Per la versione inglese gli stessi screenshot con l'app in inglese (Impostazioni → Lingua → English).

---

# English localization

| Field | Value |
|---|---|
| Name (max 30) | Scheda Palestra – Gym Log |
| Subtitle (max 30) | Sets, rest timer & progress |
| Privacy URL | `https://<web-version-domain>/privacy-en.html` |
| Support URL | `https://<web-version-domain>/support.html` |

## Promotional text (max 170)

> Snap your paper workout plan and train: tap "Set done" and the rest timer starts by itself, even on the lock screen. Supersets, pyramids and drop sets included.

## Description (max 4000)

> Scheda Palestra turns your paper workout plan into an app that is simple to use while you train.
>
> YOUR PLAN IN A MINUTE
> • Take a photo of your paper plan: exercises, sets, reps and rest fill in by themselves (text is read on your phone)
> • Got a QR code from your trainer? Point the camera at it and the plan opens in the app
> • Open plans you receive on WhatsApp, AirDrop or Mail with one tap
> • Over 100 ready-made exercises with muscle groups, or write your own
> • Handy on your computer too, with the web version
>
> REAL GYM PLANS
> • Pyramids (12/10/8/6), supersets and circuits with no rest between exercises
> • Warm-up sets and drop sets, logged separately and kept out of your records
> • Tempo and notes for every exercise
>
> AT THE GYM, WITHOUT THINKING
> • Open the exercise, adjust weight and reps with − and +, tap "Set done"
> • The rest timer starts by itself, with sound at the end
> • See the rest timer on the lock screen and in the Dynamic Island, with +15s and Skip without unlocking
> • The suggested weight is the one you used last time, set by set
> • Finished workouts can be saved to Apple Health and Fitness
>
> YOUR PROGRESS
> • History of every workout with weights and reps
> • Charts per exercise: max weight, estimated 1RM and volume
>
> PRIVACY FIRST
> • No account, no ads, no data collected
> • Everything stays on your phone and works offline
>
> SCHEDA PALESTRA PRO
> One-time payment, no subscription: unlimited plans, unlimited plans from photos (the first is free), full history, advanced charts, full backup and app colors. Workouts, rest timer, suggested weight, QR codes and Apple Health are always free.
>
> Available in English and Italian.

## Keywords (max 100)

```
workout,gym,log,tracker,rest,timer,weightlifting,superset,strength,bodybuilding,routine,1rm
```

## What's new

> First release of Scheda Palestra. Enjoy your workouts!

## In-app purchase (English display name)

| Field | Value |
|---|---|
| Display name | Scheda Palestra Pro |
| Description (max 45) | Unlimited plans, full history and charts |
