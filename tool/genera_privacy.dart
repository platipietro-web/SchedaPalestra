// Genera web/privacy.html (dall'informativa in lib/legal/privacy_policy.dart)
// e web/supporto.html. Uso: dart run tool/genera_privacy.dart
//
// Le pagine vengono pubblicate insieme alla versione web (flutter build web
// le copia in build/web/): i loro indirizzi sono quelli da indicare su App
// Store Connect come "URL della politica sulla privacy" e "URL di supporto".

import 'dart:io';

import 'package:scheda_palestra/legal/privacy_policy.dart';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _rich(String text) => splitBold(text)
    .map((p) => p.$2 ? '<strong>${_esc(p.$1)}</strong>' : _esc(p.$1))
    .join()
    .replaceAll(
      _esc(kContactEmail),
      '<a href="mailto:${_esc(kContactEmail)}">${_esc(kContactEmail)}</a>',
    )
    .replaceAll(
      'www.garanteprivacy.it',
      '<a href="https://www.garanteprivacy.it">www.garanteprivacy.it</a>',
    );

void main() {
  for (final lang in ['it', 'en']) {
    final it = lang == 'it';
    final policy = privacyPolicyFor(lang);
    final privacyFile = it ? 'privacy.html' : 'privacy-en.html';
    final supportFile = it ? 'supporto.html' : 'support.html';
    File('web/$privacyFile').writeAsStringSync(
      _page(
        lang: lang,
        title: 'Privacy · $kAppName',
        description: it
            ? "Informativa sulla privacy dell'app $kAppName."
            : 'Privacy policy of the $kAppName app.',
        heading: policy.title,
        intro:
            '<p class="updated">${_esc(policy.lastUpdateLabel)}: ${_esc(policy.lastUpdate)}</p>\n    <p class="summary">${_rich(policy.summary)}</p>',
        body: _policyBody(policy),
      ),
    );
    File('web/$supportFile').writeAsStringSync(
      _page(
        lang: lang,
        title: '${it ? 'Supporto' : 'Support'} · $kAppName',
        description: it
            ? 'Assistenza e domande frequenti su $kAppName.'
            : 'Help and frequently asked questions about $kAppName.',
        heading: it ? 'Supporto' : 'Support',
        intro: it
            ? '<p class="summary">Hai un problema o un suggerimento? Scrivi a ${_rich(kContactEmail)}: rispondo personalmente.</p>'
            : '<p class="summary">Having a problem or a suggestion? Write to ${_rich(kContactEmail)}: I answer personally.</p>',
        body: _supportBody(it ? _faqIt : _faqEn),
      ),
    );
    stdout.writeln('Scritti web/$privacyFile e web/$supportFile');
  }
  if (kContactEmail.contains('example.com')) {
    stderr.writeln(
      'ATTENZIONE: kContactEmail è ancora un segnaposto. Impostalo in '
      'lib/legal/privacy_policy.dart prima di pubblicare.',
    );
  }
}

String _policyBody(PrivacyPolicy policy) {
  final body = StringBuffer();
  for (final section in policy.sections) {
    body.writeln('    <h2>${_esc(section.title)}</h2>');
    var inList = false;
    for (final p in section.paragraphs) {
      final bullet = p.startsWith('• ');
      if (bullet && !inList) body.writeln('    <ul>');
      if (!bullet && inList) body.writeln('    </ul>');
      inList = bullet;
      body.writeln(
        bullet
            ? '      <li>${_rich(p.substring(2))}</li>'
            : '    <p>${_rich(p)}</p>',
      );
    }
    if (inList) body.writeln('    </ul>');
  }
  return body.toString().trimRight();
}

String _page({
  required String lang,
  required String title,
  required String description,
  required String heading,
  required String intro,
  required String body,
}) =>
    '''<!DOCTYPE html>
<html lang="$lang">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${_esc(title)}</title>
  <meta name="description" content="${_esc(description)}">
  <link rel="icon" type="image/png" href="favicon.png">
  <style>
    :root {
      --bg: #fffaf7; --text: #231a15; --muted: #6b5a51;
      --accent: #c2410c; --card: #f6ebe4;
    }
    @media (prefers-color-scheme: dark) {
      :root {
        --bg: #17110e; --text: #f3e9e3; --muted: #b8a69c;
        --accent: #ff8a4c; --card: #2a201b;
      }
    }
    * { box-sizing: border-box; }
    body {
      margin: 0; background: var(--bg); color: var(--text);
      font: 17px/1.6 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto,
        "Helvetica Neue", Arial, sans-serif;
    }
    main { max-width: 720px; margin: 0 auto; padding: 40px 20px 64px; }
    header { display: flex; align-items: center; gap: 14px; margin-bottom: 8px; }
    header img { width: 56px; height: 56px; border-radius: 13px; }
    h1 { font-size: 1.7rem; line-height: 1.25; margin: 0; }
    .updated { color: var(--muted); font-size: .9rem; margin: 4px 0 24px; }
    .summary { background: var(--card); border-radius: 16px; padding: 16px 18px; }
    h2 { font-size: 1.15rem; margin: 32px 0 8px; }
    ul { padding-left: 1.3em; }
    li { margin: 4px 0; }
    a { color: var(--accent); }
    footer { color: var(--muted); font-size: .85rem; margin-top: 40px; }
  </style>
</head>
<body>
  <main>
    <header>
      <img src="icons/Icon-192.png" alt="">
      <h1>${_esc(heading)}<br><span style="font-weight:500">${_esc(kAppName)}</span></h1>
    </header>
    $intro
$body
    <footer>© ${_esc(kOwnerName)} · ${_esc(kAppName)} · ${lang == 'it' ? '<a href="privacy.html">Privacy</a> · <a href="supporto.html">Supporto</a> · <a href="privacy-en.html">English</a>' : '<a href="privacy-en.html">Privacy</a> · <a href="support.html">Support</a> · <a href="privacy.html">Italiano</a>'}</footer>
  </main>
</body>
</html>
''';

const _faqIt = <(String, String)>[
  (
    'Come passo una scheda dal PC al telefono?',
    'Sul PC, nella versione web: menu ⋮ → **Esporta scheda (file)**. Manda il file all\'iPhone (AirDrop, iCloud Drive, Mail…), poi nell\'app: menu ⋮ → **Importa da file**. Se la scheda c\'è già puoi sostituirla o tenerle entrambe.',
  ),
  (
    'Cambio telefono: come non perdo i dati?',
    'I dati restano solo sul dispositivo. Usa il backup di iCloud del telefono, oppure, con Pro, **Backup completo** (Impostazioni dell\'app) e importa il file sul nuovo telefono con **Importa da file**: il ripristino aggiunge ciò che manca e non cancella nulla.',
  ),
  (
    'Ho comprato Pro, come lo riattivo su un altro iPhone?',
    'Nell\'app: Impostazioni → **Ripristina acquisti**, con lo stesso ID Apple usato per l\'acquisto. Pro è un pagamento unico, senza abbonamento.',
  ),
  (
    'Non sento la fine del recupero a schermo bloccato.',
    'Controlla in Impostazioni di iOS → Notifiche → $kAppName che le notifiche siano consentite, e che la modalità Full immersion non le silenzi.',
  ),
  (
    'Non vedo il recupero sulla schermata di blocco.',
    'Controlla in Impostazioni di iOS → $kAppName che **Attività in tempo reale** sia attivo. I pulsanti +15s e Salta richiedono iOS 17 o successivo.',
  ),
  (
    'I miei allenamenti più vecchi sono spariti?',
    'No: con la versione gratuita storico e grafici mostrano gli ultimi 30 giorni, ma tutti gli allenamenti restano salvati. Con Pro li rivedi tutti.',
  ),
  (
    'Come passo la scheda a un cliente (o dal PC al telefono) con un QR?',
    'Menu ⋮ → **Condividi con QR**. Chi riceve la scheda inquadra il codice con la fotocamera dell\'iPhone e tocca il link: la scheda si apre nell\'app. Funziona anche dallo schermo del PC.',
  ),
  (
    'Posso fotografare la scheda di carta della palestra?',
    'Sì: **Fotografa la scheda di carta** (all\'inizio) o menu ⋮ → **Importa da foto**. Il testo viene letto sul telefono, poi controlli esercizi, serie e ripetizioni prima di salvare. La prima scheda da foto è gratis, poi fa parte di Pro.',
  ),
  (
    'Come salvo gli allenamenti in Apple Salute?',
    'Impostazioni dell\'app → **Salva gli allenamenti in Salute**. Ogni allenamento concluso compare in Salute e in Fitness con durata e orario.',
  ),
];

const _faqEn = <(String, String)>[
  (
    'How do I move a plan from my PC to my phone?',
    'On the PC, in the web version: ⋮ menu → **Export plan (file)**. Send the file to the iPhone (AirDrop, iCloud Drive, Mail…), then in the app: ⋮ menu → **Import from file**. If the plan is already there you can replace it or keep both. Or use **Share with QR code** and scan the code from the screen with the iPhone camera.',
  ),
  (
    'I am switching phones: how do I keep my data?',
    'Data stays only on the device. Use the phone\'s iCloud Backup or, with Pro, **Full backup** (app Settings) and import the file on the new phone with **Import from file**: restoring adds what is missing and deletes nothing.',
  ),
  (
    'I bought Pro: how do I get it on another iPhone?',
    'In the app: Settings → **Restore purchases**, with the same Apple ID used to buy it. Pro is a one-time payment, no subscription.',
  ),
  (
    "I don't hear the end of the rest timer on the lock screen.",
    'Check in iOS Settings → Notifications → $kAppName that notifications are allowed, and that a Focus mode is not silencing them.',
  ),
  (
    "I don't see the rest timer on the lock screen.",
    'Check in iOS Settings → $kAppName that **Live Activities** is on. The +15s and Skip buttons need iOS 17 or later.',
  ),
  (
    'Did my older workouts disappear?',
    'No: in the free version history and charts show the last 30 days, but all workouts stay saved. With Pro you see them all.',
  ),
  (
    'Can I take a photo of my paper gym plan?',
    'Yes: **Scan a paper plan** (at the start) or ⋮ menu → **Import from photo**. Text is read on the phone, then you check exercises, sets and reps before saving. The first plan from a photo is free, then it is part of Pro.',
  ),
  (
    'How do I save workouts to Apple Health?',
    'App Settings → **Save workouts to Health**. Every finished workout appears in Health and Fitness with its duration and time.',
  ),
];

String _supportBody(List<(String, String)> faq) => [
  for (final (q, a) in faq) '    <h2>${_esc(q)}</h2>\n    <p>${_rich(a)}</p>',
].join('\n');
