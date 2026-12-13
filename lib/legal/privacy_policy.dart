// Informativa sulla privacy: unica fonte per la schermata nell'app e per le
// pagine web (web/privacy.html e web/privacy-en.html, generate con
// `dart run tool/genera_privacy.dart`).
//
// Solo Dart puro (niente Flutter), così lo script può importarlo.
// Formattazione: **grassetto**; i paragrafi che iniziano con "• " diventano
// elenchi puntati.

const String kAppName = 'Scheda Palestra';
const String kOwnerName = 'Pietro Plati';

/// Email di contatto per privacy e assistenza.
// TODO(pietro): sostituire con l'indirizzo dedicato all'app.
const String kContactEmail = 'INDIRIZZO-DA-DEFINIRE@example.com';

class PolicySection {
  const PolicySection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

class PrivacyPolicy {
  const PrivacyPolicy({
    required this.title,
    required this.lastUpdateLabel,
    required this.lastUpdate,
    required this.summary,
    required this.sections,
  });

  final String title;
  final String lastUpdateLabel;
  final String lastUpdate;
  final String summary;
  final List<PolicySection> sections;
}

/// Informativa nella lingua indicata ('it' o 'en').
PrivacyPolicy privacyPolicyFor(String language) =>
    language == 'en' ? kPrivacyPolicyEn : kPrivacyPolicyIt;

const PrivacyPolicy kPrivacyPolicyIt = PrivacyPolicy(
  title: 'Informativa sulla privacy',
  lastUpdateLabel: 'Ultimo aggiornamento',
  lastUpdate: '26 novembre 2026',
  summary:
      '**In breve:** $kAppName non ha account, non raccoglie dati personali e '
      'non li invia allo sviluppatore né a terzi. Tutto quello che inserisci '
      '(schede, pesi, storico degli allenamenti) resta sul tuo dispositivo.',
  sections: [
    PolicySection('Chi siamo e a cosa si applica', [
      "Questa informativa descrive come l'app $kAppName per iPhone e la sua "
          'versione web trattano i dati di chi le usa, ai sensi del Regolamento '
          '(UE) 2016/679 ("GDPR") e del D.Lgs. 196/2003 (Codice in materia di '
          'protezione dei dati personali).',
      "**Titolare del trattamento:** $kOwnerName, sviluppatore dell'app. "
          'Contatto: $kContactEmail.',
    ]),
    PolicySection("Quali dati gestisce l'app e dove restano", [
      "L'app gestisce solo i dati che inserisci tu:",
      '• schede di allenamento, giorni ed esercizi;',
      '• pesi e ripetizioni delle serie, storico degli allenamenti e '
          'statistiche calcolate su di esso;',
      '• allenamento e recupero in corso;',
      '• impostazioni (lingua, aspetto, colore, Salute) e stato della '
          'versione Pro.',
      "Questi dati sono salvati **solo sul tuo dispositivo**: sull'iPhone "
          "nella memoria riservata all'app, nella versione web nella memoria "
          "del browser. Non esistono server dell'app né copie online: lo "
          'sviluppatore non può vederli, modificarli o recuperarli.',
      'Restano finché non li cancelli: eliminando schede o allenamenti '
          "dall'app, disinstallando l'app o cancellando i dati del sito dal "
          'browser.',
    ]),
    PolicySection("Cosa l'app non fa", [
      '• Non richiede account, registrazione, nome o email.',
      "• Non raccoglie statistiche d'uso e non contiene pubblicità.",
      '• Non effettua profilazione né tracciamento tra app e siti di altre '
          'aziende e non usa strumenti di terze parti per questi scopi.',
      '• Non accede a posizione, contatti o microfono.',
      "• Non legge nessun dato dall'app Salute.",
      '• La versione web non usa cookie.',
    ]),
    PolicySection('Funzioni che coinvolgono il sistema o altri servizi', [
      "**Notifiche.** L'avviso di fine recupero è una notifica locale, "
          'programmata sul dispositivo: non passa da alcun server. Puoi '
          'disattivarla nelle Impostazioni di iOS.',
      '**Attività in tempo reale.** Il recupero mostrato sulla schermata di '
          'blocco e nella Dynamic Island è generato sul dispositivo. Puoi '
          'disattivarlo nelle Impostazioni di iOS.',
      '**Scheda da foto.** Se scegli di importare una scheda da una foto, '
          "l'app ti chiede di usare la fotocamera o di scegliere le foto che "
          "vuoi. Il testo viene riconosciuto **sul dispositivo** (con le "
          'funzioni di iOS) e serve solo a compilare la scheda: le foto non '
          "vengono salvate dall'app né inviate a nessuno. L'app vede solo le "
          'foto che selezioni.',
      "**Apple Salute.** Solo se lo attivi nelle Impostazioni dell'app, alla "
          'fine di ogni allenamento viene scritto in Salute un allenamento di '
          'tipo "Allenamento funzionale/forza" con orario di inizio e fine. '
          "L'app non legge nessun dato da Salute. I dati di Salute non sono "
          'usati per pubblicità né condivisi con terzi. Puoi revocare il '
          'permesso in Impostazioni di iOS > Salute > Accesso ai dati e '
          'dispositivi.',
      '**Esportazione, codici QR e importazione.** Quando esporti una scheda '
          'o un backup, il file viene creato sul dispositivo e sei tu a '
          'scegliere con quale app o servizio condividerlo (ad esempio AirDrop, '
          "File, Mail, WhatsApp): da quel momento si applica l'informativa del "
          'servizio scelto. Il codice QR di una scheda contiene la scheda '
          'stessa ed è generato sul dispositivo: chi lo inquadra la riceve. I '
          'file, i link e i codici QR importati vengono letti solo sul '
          'dispositivo.',
      "**Backup di iCloud.** Se lo hai attivato, iOS può includere i dati "
          "dell'app nel backup del dispositivo, gestito da Apple secondo la "
          'propria informativa.',
      "**Acquisto di Pro.** Il pagamento avviene interamente tramite l'App "
          'Store di Apple. Lo sviluppatore non riceve i dati di pagamento né '
          "l'identità di chi acquista: l'app verifica sul dispositivo che "
          "l'acquisto sia valido e Apple fornisce allo sviluppatore solo "
          "resoconti di vendita aggregati. Si applica l'informativa di Apple.",
      '**Rapporti sugli arresti anomali.** Se nelle impostazioni di iOS hai '
          'scelto di condividere le analisi con gli sviluppatori, Apple può '
          'fornire allo sviluppatore rapporti tecnici anonimi su arresti '
          'anomali e prestazioni (ad esempio modello del dispositivo e versione '
          'di iOS). Non contengono i tuoi dati di allenamento. Puoi disattivarli '
          'in Impostazioni > Privacy e sicurezza > Analisi e miglioramenti.',
      "**Versione web.** Tutto ciò che serve all'app (motore grafico, caratteri "
          'tipografici, icone) viene caricato dal sito che la ospita, senza '
          'richieste a servizi di terzi. Come per qualsiasi sito, il servizio che '
          'ospita le pagine registra dati tecnici della connessione (indirizzo IP, '
          'data e ora, tipo di browser) per sicurezza e funzionamento.',
    ]),
    PolicySection('Finalità e basi giuridiche', [
      "Lo sviluppatore non tratta i dati che inserisci nell'app. I soli "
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
    PolicySection("Trasferimenti fuori dall'Unione europea", [
      'Lo sviluppatore non trasferisce dati. I servizi di terzi eventualmente '
          'coinvolti (Apple, il servizio che ospita la versione web, il servizio '
          'con cui scegli di condividere un file, il fornitore di posta '
          'elettronica) '
          "possono trattare dati anche fuori dall'Unione europea, con le "
          'garanzie previste dal GDPR (ad esempio decisioni di adeguatezza come '
          "l'EU-US Data Privacy Framework o clausole contrattuali standard).",
    ]),
    PolicySection('Minori', [
      "L'app non è rivolta a minori di 14 anni. In ogni caso non raccoglie "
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
          "direttamente: li vedi e li modifichi nell'app, li cancelli "
          "eliminandoli o disinstallando l'app, li porti altrove con "
          "l'esportazione in file.",
      'Per qualsiasi domanda o richiesta scrivi a $kContactEmail. Hai inoltre '
          'il diritto di proporre reclamo al Garante per la protezione dei dati '
          'personali (www.garanteprivacy.it).',
    ]),
    PolicySection('Modifiche a questa informativa', [
      "Se l'informativa cambia, ad esempio per nuove funzioni, la versione "
          "aggiornata viene pubblicata nell'app e su questa pagina con la nuova "
          'data. Eventuali cambiamenti sostanziali, come l\'introduzione di una '
          "raccolta di dati, verranno segnalati nell'app prima di applicarsi.",
    ]),
  ],
);

const PrivacyPolicy kPrivacyPolicyEn = PrivacyPolicy(
  title: 'Privacy policy',
  lastUpdateLabel: 'Last updated',
  lastUpdate: 'November 26, 2026',
  summary:
      '**In short:** $kAppName has no accounts, collects no personal data and '
      'sends nothing to the developer or to third parties. Everything you '
      'enter (plans, weights, workout history) stays on your device.',
  sections: [
    PolicySection('Who we are and what this covers', [
      'This policy describes how the $kAppName iPhone app and its web version '
          'handle the data of the people who use them, under Regulation (EU) '
          '2016/679 ("GDPR") and Italian Legislative Decree 196/2003.',
      '**Data controller:** $kOwnerName, developer of the app. Contact: '
          '$kContactEmail.',
    ]),
    PolicySection('What data the app handles and where it stays', [
      'The app only handles the data you enter:',
      '• workout plans, days and exercises;',
      '• weights and reps of your sets, workout history and the statistics '
          'calculated from it;',
      '• the workout and rest timer in progress;',
      '• settings (language, appearance, color, Health) and Pro status.',
      'This data is stored **only on your device**: on the iPhone in the '
          "app's private storage, in the web version in the browser's storage. "
          'There are no app servers and no online copies: the developer cannot '
          'see, change or recover it.',
      'It stays until you delete it: by deleting plans or workouts in the '
          "app, uninstalling the app or clearing the site's data in your "
          'browser.',
    ]),
    PolicySection("What the app doesn't do", [
      "• It doesn't require an account, sign-up, name or email.",
      "• It doesn't collect usage statistics and contains no ads.",
      "• It doesn't profile you or track you across other companies' apps "
          "and websites, and doesn't use third-party tools for these purposes.",
      "• It doesn't access your location, contacts or microphone.",
      "• It doesn't read any data from the Health app.",
      "• The web version doesn't use cookies.",
    ]),
    PolicySection('Features involving the system or other services', [
      '**Notifications.** The end-of-rest alert is a local notification '
          'scheduled on the device: it does not go through any server. You can '
          'turn it off in iOS Settings.',
      '**Live Activities.** The rest timer shown on the lock screen and in '
          'the Dynamic Island is generated on the device. You can turn it off '
          'in iOS Settings.',
      '**Plans from photos.** If you choose to import a plan from a photo, '
          'the app asks to use the camera or lets you pick the photos you '
          'want. Text is recognized **on the device** (using iOS features) and '
          'only used to fill in the plan: photos are not saved by the app or '
          'sent to anyone. The app only sees the photos you select.',
      "**Apple Health.** Only if you turn it on in the app's Settings, a "
          '"Strength training" workout with its start and end time is written '
          "to Health at the end of each workout. The app doesn't read any "
          'Health data. Health data is not used for advertising or shared with '
          'third parties. You can revoke permission in iOS Settings > Health > '
          'Data Access & Devices.',
      '**Export, QR codes and import.** When you export a plan or a backup, '
          'the file is created on the device and you choose which app or '
          'service to share it with (for example AirDrop, Files, Mail, '
          "WhatsApp): from then on, that service's privacy policy applies. A "
          "plan's QR code contains the plan itself and is generated on the "
          'device: whoever scans it receives the plan. Imported files, links '
          'and QR codes are read only on the device.',
      "**iCloud Backup.** If you have turned it on, iOS may include the app's "
          "data in the device backup, managed by Apple under its own policy.",
      '**Pro purchase.** Payment happens entirely through the Apple App '
          "Store. The developer doesn't receive payment details or the "
          "buyer's identity: the app checks on the device that the purchase "
          'is valid and Apple only gives the developer aggregated sales '
          "reports. Apple's privacy policy applies.",
      '**Crash reports.** If in iOS settings you chose to share analytics '
          'with developers, Apple may give the developer anonymous technical '
          'reports about crashes and performance (for example device model and '
          "iOS version). They don't contain your workout data. You can turn "
          'them off in Settings > Privacy & Security > Analytics & Improvements.',
      '**Web version.** Everything the app needs (graphics engine, fonts, '
          'icons) is loaded from the site hosting it, with no requests to third '
          'parties. As with any website, the hosting service logs technical '
          'connection data (IP address, date and time, browser type) for '
          'security and operation.',
    ]),
    PolicySection('Purposes and legal bases', [
      "The developer doesn't process the data you enter in the app. The only "
          'remaining processing is:',
      '• technical connection data for the web version, to serve the site '
          'securely: legitimate interest (Art. 6(1)(f) GDPR);',
      '• messages you send to the developer, to answer you: performance of '
          'your request and legitimate interest (Art. 6(1)(b) and (f) GDPR).',
      'Purchases are processed by Apple as an independent controller.',
    ]),
    PolicySection('If you write to the developer', [
      'If you contact the developer by email, your address and the content '
          'of your message are used only to answer you and kept as long as '
          'needed to handle the request, and in any case no longer than 24 '
          'months. They are not shared with anyone.',
    ]),
    PolicySection('Transfers outside the European Union', [
      "The developer doesn't transfer data. Third-party services that may be "
          'involved (Apple, the web hosting service, the service you choose to '
          'share a file with, your email provider) may process data outside '
          'the European Union, with the safeguards required by the GDPR (for '
          'example adequacy decisions such as the EU-US Data Privacy Framework, '
          'or standard contractual clauses).',
    ]),
    PolicySection('Children', [
      "The app is not intended for children under 14. In any case it doesn't "
          "collect anyone's personal data.",
    ]),
    PolicySection('Security', [
      "Data is protected by the device's security, such as the passcode and "
          'iOS encryption. We recommend protecting your device with a passcode '
          'and making regular backups (iCloud Backup or the app\'s "Full backup" '
          'feature): since data is not stored online, it cannot be recovered '
          'if the device is lost without a backup.',
    ]),
    PolicySection('Your rights', [
      'You have the right of access, rectification, erasure, restriction of '
          'processing, objection and data portability (Arts. 15–22 GDPR). Since '
          'the data stays on your device, you can exercise them directly: you '
          'see and edit it in the app, delete it by removing it or '
          'uninstalling the app, and take it elsewhere by exporting a file.',
      'For any question or request write to $kContactEmail. You also have the '
          'right to lodge a complaint with a supervisory authority, such as the '
          'Italian Garante per la protezione dei dati personali '
          '(www.garanteprivacy.it).',
    ]),
    PolicySection('Changes to this policy', [
      'If this policy changes, for example because of new features, the '
          'updated version is published in the app and on this page with the '
          'new date. Substantial changes, such as starting to collect data, '
          'will be announced in the app before they apply.',
    ]),
  ],
);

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
