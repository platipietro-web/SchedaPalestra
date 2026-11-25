// Informativa sulla privacy: unica fonte per la schermata nell'app e per la
// pagina web (web/privacy.html, generata con `dart run tool/genera_privacy.dart`).
//
// Solo Dart puro (niente Flutter), così lo script può importarlo.
// Formattazione: **grassetto**; i paragrafi che iniziano con "• " diventano
// elenchi puntati.

const String kAppName = 'Scheda Palestra';
const String kOwnerName = 'Pietro Plati';

/// Email di contatto per privacy e assistenza.
// TODO(pietro): sostituire con l'indirizzo dedicato all'app.
const String kContactEmail = 'INDIRIZZO-DA-DEFINIRE@example.com';

const String kPrivacyLastUpdate = '20 novembre 2026';

class PolicySection {
  const PolicySection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

const String kPrivacyTitle = 'Informativa sulla privacy';

const String kPrivacySummary =
    '**In breve:** $kAppName non ha account, non raccoglie dati personali e '
    'non li invia allo sviluppatore né a terzi. Tutto quello che inserisci '
    '(schede, pesi, storico degli allenamenti) resta sul tuo dispositivo.';

const List<PolicySection> kPrivacyPolicy = [
  PolicySection('Chi siamo e a cosa si applica', [
    'Questa informativa descrive come l\'app $kAppName per iPhone e la sua '
        'versione web trattano i dati di chi le usa, ai sensi del Regolamento '
        '(UE) 2016/679 ("GDPR") e del D.Lgs. 196/2003 (Codice in materia di '
        'protezione dei dati personali).',
    '**Titolare del trattamento:** $kOwnerName, sviluppatore dell\'app. '
        'Contatto: $kContactEmail.',
  ]),
  PolicySection('Quali dati gestisce l\'app e dove restano', [
    'L\'app gestisce solo i dati che inserisci tu:',
    '• schede di allenamento, giorni ed esercizi;',
    '• pesi e ripetizioni delle serie, storico degli allenamenti e '
        'statistiche calcolate su di esso;',
    '• allenamento e recupero in corso;',
    '• impostazioni (aspetto, colore) e stato della versione Pro.',
    'Questi dati sono salvati **solo sul tuo dispositivo**: sull\'iPhone '
        'nella memoria riservata all\'app, nella versione web nella memoria '
        'del browser. Non esistono server dell\'app né copie online: lo '
        'sviluppatore non può vederli, modificarli o recuperarli.',
    'Restano finché non li cancelli: eliminando schede o allenamenti '
        'dall\'app, disinstallando l\'app o cancellando i dati del sito dal '
        'browser.',
  ]),
  PolicySection('Cosa l\'app non fa', [
    '• Non richiede account, registrazione, nome o email.',
    '• Non raccoglie statistiche d\'uso e non contiene pubblicità.',
    '• Non effettua profilazione né tracciamento tra app e siti di altre '
        'aziende e non usa strumenti di terze parti per questi scopi.',
    '• Non accede a posizione, contatti, foto, fotocamera, microfono o dati '
        'dell\'app Salute.',
    '• La versione web non usa cookie.',
  ]),
  PolicySection('Funzioni che coinvolgono il sistema o altri servizi', [
    '**Notifiche.** L\'avviso di fine recupero è una notifica locale, '
        'programmata sul dispositivo: non passa da alcun server. Puoi '
        'disattivarla nelle Impostazioni di iOS.',
    '**Attività in tempo reale.** Il recupero mostrato sulla schermata di '
        'blocco e nella Dynamic Island è generato sul dispositivo. Puoi '
        'disattivarlo nelle Impostazioni di iOS.',
    '**Esportazione e importazione di file.** Quando esporti una scheda o un '
        'backup, il file viene creato sul dispositivo e sei tu a scegliere con '
        'quale app o servizio condividerlo (ad esempio AirDrop, File, Mail, '
        'WhatsApp): da quel momento si applica l\'informativa del servizio '
        'scelto. I file importati vengono letti solo sul dispositivo.',
    '**Backup di iCloud.** Se lo hai attivato, iOS può includere i dati '
        'dell\'app nel backup del dispositivo, gestito da Apple secondo la '
        'propria informativa.',
    '**Acquisto di Pro.** Il pagamento avviene interamente tramite l\'App '
        'Store di Apple. Lo sviluppatore non riceve i dati di pagamento né '
        'l\'identità di chi acquista: l\'app verifica sul dispositivo che '
        'l\'acquisto sia valido e Apple fornisce allo sviluppatore solo '
        'resoconti di vendita aggregati. Si applica l\'informativa di Apple.',
    '**Rapporti sugli arresti anomali.** Se nelle impostazioni di iOS hai '
        'scelto di condividere le analisi con gli sviluppatori, Apple può '
        'fornire allo sviluppatore rapporti tecnici anonimi su arresti '
        'anomali e prestazioni (ad esempio modello del dispositivo e versione '
        'di iOS). Non contengono i tuoi dati di allenamento. Puoi disattivarli '
        'in Impostazioni > Privacy e sicurezza > Analisi e miglioramenti.',
    '**Versione web.** Per funzionare, il browser scarica alcuni componenti '
        'tecnici (motore grafico e caratteri tipografici) dai server di Google '
        '(gstatic.com), che in quel momento ricevono l\'indirizzo IP. Inoltre, '
        'come per qualsiasi sito, il servizio che ospita le pagine registra '
        'dati tecnici della connessione (indirizzo IP, data e ora, tipo di '
        'browser) per sicurezza e funzionamento.',
  ]),
  PolicySection('Finalità e basi giuridiche', [
    'Lo sviluppatore non tratta i dati che inserisci nell\'app. I soli '
        'trattamenti residui sono:',
    '• dati tecnici della connessione alla versione web, per fornire il sito '
        'in modo sicuro: legittimo interesse (art. 6, par. 1, lett. f GDPR);',
    '• messaggi che invii allo sviluppatore, per risponderti: esecuzione '
        'della tua richiesta e legittimo interesse (art. 6, par. 1, lett. b '
        'e f GDPR).',
    'Gli acquisti sono trattati da Apple come titolare autonomo.',
  ]),
  PolicySection('Se scrivi allo sviluppatore', [
    'Se contatti lo sviluppatore via email, il tuo indirizzo e il contenuto '
        'del messaggio vengono usati solo per risponderti e conservati per il '
        'tempo necessario a gestire la richiesta, e comunque non oltre 24 '
        'mesi. Non vengono ceduti a nessuno.',
  ]),
  PolicySection('Trasferimenti fuori dall\'Unione europea', [
    'Lo sviluppatore non trasferisce dati. I servizi di terzi eventualmente '
        'coinvolti (Apple, Google per la versione web, il servizio con cui '
        'scegli di condividere un file, il fornitore di posta elettronica) '
        'possono trattare dati anche fuori dall\'Unione europea, con le '
        'garanzie previste dal GDPR (ad esempio decisioni di adeguatezza come '
        'l\'EU-US Data Privacy Framework o clausole contrattuali standard).',
  ]),
  PolicySection('Minori', [
    'L\'app non è rivolta a minori di 14 anni. In ogni caso non raccoglie '
        'dati personali di nessuno.',
  ]),
  PolicySection('Sicurezza', [
    'I dati sono protetti dalle misure di sicurezza del dispositivo, come il '
        'codice di sblocco e la crittografia di iOS. Ti consigliamo di '
        'proteggere il dispositivo con un codice e di fare periodicamente un '
        'backup (backup di iCloud o funzione "Backup completo" dell\'app): '
        'poiché i dati non sono salvati online, se il dispositivo va perso '
        'senza backup non possono essere recuperati.',
  ]),
  PolicySection('I tuoi diritti', [
    'Hai diritto di accesso, rettifica, cancellazione, limitazione del '
        'trattamento, opposizione e portabilità dei dati (artt. 15–22 GDPR). '
        'Poiché i dati restano sul tuo dispositivo, puoi esercitarli '
        'direttamente: li vedi e li modifichi nell\'app, li cancelli '
        'eliminandoli o disinstallando l\'app, li porti altrove con '
        'l\'esportazione in file.',
    'Per qualsiasi domanda o richiesta scrivi a $kContactEmail. Hai inoltre '
        'il diritto di proporre reclamo al Garante per la protezione dei dati '
        'personali (www.garanteprivacy.it).',
  ]),
  PolicySection('Modifiche a questa informativa', [
    'Se l\'informativa cambia, ad esempio per nuove funzioni, la versione '
        'aggiornata viene pubblicata nell\'app e su questa pagina con la nuova '
        'data. Eventuali cambiamenti sostanziali, come l\'introduzione di una '
        'raccolta di dati, verranno segnalati nell\'app prima di applicarsi.',
  ]),
];

/// Divide un testo in parti normali e in **grassetto**: (testo, grassetto?).
List<(String, bool)> splitBold(String text) {
  final parts = <(String, bool)>[];
  final re = RegExp(r'\*\*(.+?)\*\*');
  var last = 0;
  for (final m in re.allMatches(text)) {
    if (m.start > last) parts.add((text.substring(last, m.start), false));
    parts.add((m.group(1)!, true));
    last = m.end;
  }
  if (last < text.length) parts.add((text.substring(last), false));
  return parts;
}
