# Scheda App Store — testi pronti

Da copiare in App Store Connect. Lingua principale: **Italiano**. I limiti di caratteri sono quelli di Apple.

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
| URL privacy | `https://<dominio-della-versione-web>/privacy.html` |
| URL di supporto | `https://<dominio-della-versione-web>/supporto.html` |

Se il nome "Scheda Palestra" risultasse già occupato, alternative: "Scheda Palestra – Allenamento", "La mia Scheda Palestra".

## Testo promozionale (max 170, modificabile senza nuova revisione)

> La tua scheda sempre con te: apri l'esercizio, premi "Serie fatta" e il recupero parte da solo, anche sulla schermata di blocco.

## Descrizione (max 4000)

> Scheda Palestra trasforma la scheda di carta in un'app semplice da usare mentre ti alleni.
>
> INSERISCI LA SCHEDA UNA VOLTA SOLA
> • Giorni (A, B, C…) con i loro esercizi: serie, ripetizioni, recupero, peso e note
> • Suggerimenti mentre scrivi il nome degli esercizi
> • Comoda anche dal computer, con la versione web: poi la passi al telefono con un file
>
> IN PALESTRA, SENZA PENSARCI
> • Apri l'esercizio, regola peso e ripetizioni con − e +, premi "Serie fatta"
> • Il timer di recupero parte da solo: vibrazione e suono alla fine
> • Il recupero si vede sulla schermata di blocco e nella Dynamic Island, con +15s e Salta senza sbloccare il telefono
> • Il peso proposto è quello che hai usato l'ultima volta, serie per serie
> • 4 × 10 diventa 3 × 10 mancanti: vedi sempre a che punto sei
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
> Con un pagamento unico, senza abbonamento: schede illimitate, tutto lo storico, grafici avanzati (massimale stimato e volume), backup completo e colori dell'app. L'allenamento, il timer e il peso proposto restano sempre gratis.

## Parole chiave (max 100, separate da virgola senza spazi)

```
allenamento,timer,pesi,gym,workout,massimale,bodybuilding,fitness,diario,esercizi,manubri,forza
```

(Non ripetere parole già presenti nel nome o nel sottotitolo: Apple le considera comunque.)

## Novità di questa versione (prima pubblicazione)

> Prima versione di Scheda Palestra. Buon allenamento!

## Privacy dell'app (questionario "Privacy dell'app")

- Raccogli dati da questa app? → **No, non raccogliamo dati da questa app.**
- Risultato in etichetta: **Dati non raccolti**.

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
| Note per la revisione | Sblocca schede illimitate, storico completo, grafici avanzati, backup completo e colori. Si apre da Impostazioni → Scheda Palestra Pro. |

## Note per la revisione dell'app (App Review)

> L'app non richiede login né account: tutti i dati restano sul dispositivo.
> Per provarla subito: alla prima apertura tocca "Prova con una scheda di esempio", poi apri un giorno, apri un esercizio e premi "Serie fatta": parte il timer di recupero, visibile anche sulla schermata di blocco (Live Activity, pulsanti +15s e Salta da iOS 17).
> L'acquisto in-app non consumabile "Scheda Palestra Pro" si apre da Impostazioni → Scheda Palestra Pro; "Ripristina acquisti" è nella stessa schermata e in Impostazioni.

## Screenshot

Obbligatori per iPhone da 6,9" (1320 × 2868 px). Sequenza consigliata, con una frase breve in alto su ogni immagine:

1. Allenamento con una card aperta e "Serie fatta" — "Apri, regola, Serie fatta"
2. Timer di recupero nell'app — "Il recupero parte da solo"
3. Schermata di blocco con la Live Activity — "Anche a schermo bloccato"
4. Grafico di un esercizio — "Guarda i tuoi progressi"
5. Modifica di un giorno — "La tua scheda in un minuto"
6. Schermata Pro — "Pagamento unico, niente abbonamenti"
