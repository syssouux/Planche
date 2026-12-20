// Ajuste les dossiers android/ et ios/ générés par « flutter create ».
// Usage, depuis la racine du projet :  dart run tool/setup.dart
// Sans effet si c'est déjà fait ; signale ce qu'il n'a pas trouvé.

import 'dart:io';

/// Nom affiché de l'appli (Android et iOS).
const appName = 'Planche';

var _problems = 0;

void main() {
  _android();
  _ios();
  stdout.writeln(_problems == 0
      ? '\nTerminé. Lancez : flutter run'
      : '\nTerminé avec $_problems point(s) à régler à la main (voir ci-dessus et le README).');
}

void _android() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  if (kts.existsSync()) {
    _patch(kts, 'minSdk 26 (junrar)', [
      _Rule(RegExp(r'minSdk\s*=\s*flutter\.minSdkVersion'), 'minSdk = 26'),
      _Rule(RegExp(r'minSdk\s*=\s*(2[0-5]|1\d)\b'), 'minSdk = 26'),
    ], done: RegExp(r'minSdk\s*=\s*(2[6-9]|[3-9]\d)\b'));
  } else if (groovy.existsSync()) {
    _patch(groovy, 'minSdk 26 (junrar)', [
      _Rule(RegExp(r'minSdk(Version)?\s*=?\s*flutter\.minSdkVersion'), 'minSdkVersion 26'),
    ], done: RegExp(r'minSdk(Version)?\s*=?\s*(2[6-9]|[3-9]\d)\b'));
  } else {
    _warn('android/app/build.gradle(.kts) introuvable : lancez d\'abord « flutter create » (voir README).');
  }

  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (manifest.existsSync()) {
    _patch(manifest, 'nom « $appName »', [
      _Rule(RegExp(r'android:label="(?!' + appName + r'")[^"]*"'), 'android:label="$appName"'),
    ], done: RegExp('android:label="$appName"'));
  }
}

void _ios() {
  final plist = File('ios/Runner/Info.plist');
  if (!plist.existsSync()) {
    stdout.writeln('ios/ absent : étape iOS ignorée.');
    return;
  }
  var s = plist.readAsStringSync();
  final add = StringBuffer();
  void key(String k, String v) {
    if (!s.contains('<key>$k</key>')) add.write('\t<key>$k</key>\n\t$v\n');
  }

  // dossier Documents visible dans l'app Fichiers (pour y déposer des BD)
  key('UIFileSharingEnabled', '<true/>');
  key('LSSupportsOpeningDocumentsInPlace', '<true/>');
  // langues de l'interface : sans cette liste, iOS ne donne pas le français à l'appli
  key('CFBundleLocalizations', '<array>\n\t\t<string>en</string>\n\t\t<string>fr</string>\n\t</array>');
  if (add.isNotEmpty) {
    final end = s.lastIndexOf('</dict>');
    if (end < 0) {
      _warn('Info.plist : structure inattendue, ajoutez UIFileSharingEnabled et '
          'LSSupportsOpeningDocumentsInPlace (booléens à YES) et CFBundleLocalizations (en, fr) à la main.');
    } else {
      s = s.substring(0, end) + add.toString() + s.substring(end);
      plist.writeAsStringSync(s);
      stdout.writeln('ios/Runner/Info.plist : partage de fichiers et langues activés');
    }
  } else {
    stdout.writeln('ios/Runner/Info.plist : partage de fichiers et langues déjà activés');
  }
  final nameRe = RegExp(r'(<key>CFBundle(?:Display)?Name</key>\s*<string>)([^<]*)(</string>)');
  final cur = plist.readAsStringSync();
  final renamed = cur.replaceAllMapped(nameRe, (m) => '${m[1]}$appName${m[3]}');
  if (renamed != cur) {
    plist.writeAsStringSync(renamed);
    stdout.writeln('ios/Runner/Info.plist : nom « $appName »');
  } else if (nameRe.hasMatch(cur)) {
    stdout.writeln('ios/Runner/Info.plist : déjà à jour (nom « $appName »)');
  } else {
    _warn('Info.plist : CFBundleDisplayName introuvable, nommez l\'appli « $appName » dans Xcode.');
  }

  // file_picker 13 demande iOS 14
  final pbx = File('ios/Runner.xcodeproj/project.pbxproj');
  if (pbx.existsSync()) {
    _patch(pbx, 'iOS 14 minimum', [
      _Rule(RegExp(r'IPHONEOS_DEPLOYMENT_TARGET = (9|1[0-3])\.\d+;'), 'IPHONEOS_DEPLOYMENT_TARGET = 14.0;'),
    ], done: RegExp(r'IPHONEOS_DEPLOYMENT_TARGET = (1[4-9]|[2-9]\d)\.'), all: true);
  }
  final podfile = File('ios/Podfile');
  if (podfile.existsSync()) {
    _patch(podfile, 'plateforme iOS 14', [
      _Rule(RegExp(r"^#?\s*platform :ios, '[\d.]+'", multiLine: true), "platform :ios, '14.0'"),
    ], done: RegExp(r"^platform :ios, '(1[4-9]|[2-9]\d)", multiLine: true));
  }
}

class _Rule {
  final RegExp from;
  final String to;
  _Rule(this.from, this.to);
}

void _patch(File f, String what, List<_Rule> rules, {required RegExp done, bool all = false}) {
  var s = f.readAsStringSync();
  var changed = false;
  for (final r in rules) {
    if (r.from.hasMatch(s)) {
      s = all ? s.replaceAll(r.from, r.to) : s.replaceFirst(r.from, r.to);
      changed = true;
    }
  }
  if (changed) {
    f.writeAsStringSync(s);
    stdout.writeln('${f.path} : $what');
  } else if (done.hasMatch(s)) {
    stdout.writeln('${f.path} : déjà à jour ($what)');
  } else {
    _warn('${f.path} : motif non trouvé pour « $what », à faire à la main.');
  }
}

void _warn(String s) {
  _problems++;
  stderr.writeln('À FAIRE : $s');
}
