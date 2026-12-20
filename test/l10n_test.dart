import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planche/book/book.dart';
import 'package:planche/l10n/l10n.dart';

Future<AppLocalizations> _load(WidgetTester tester, Locale locale) async {
  late AppLocalizations t;
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Builder(builder: (context) {
      t = context.t;
      return const SizedBox();
    }),
  ));
  return t;
}

void main() {
  test('les deux langues ont les mêmes chaînes', () {
    Set<String> keys(String f) =>
        (jsonDecode(File('lib/l10n/$f').readAsStringSync()) as Map<String, dynamic>).keys.where((k) => !k.startsWith('@')).toSet();
    expect(keys('app_fr.arb'), keys('app_en.arb'));
  });

  testWidgets('anglais et français', (tester) async {
    final en = await _load(tester, const Locale('en'));
    expect(en.importFile, 'Import a file');
    expect(en.overviewHint(3, 40, 6), 'Page 3 / 40 · 6 panels · tap a panel');
    expect(bookErrorText(en, const BookException(BookError.zip, 'bad header')), 'Unreadable ZIP archive (bad header)');

    final fr = await _load(tester, const Locale('fr'));
    expect(fr.importFile, 'Importer un fichier');
    expect(bookErrorText(fr, const BookException(BookError.rarEncrypted)), 'Archive RAR chiffrée : non prise en charge');
  });

  testWidgets('langue non prise en charge : anglais', (tester) async {
    final t = await _load(tester, const Locale('de'));
    expect(t.settings, 'Settings');
  });
}
