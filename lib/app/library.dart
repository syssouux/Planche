import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../book/natural.dart';
import 'prefs.dart';

const _bookExt = {'pdf', 'cbz', 'zip', 'cbr', 'rar', 'epub', 'cb7'};

class LibraryItem {
  final String path;

  /// nom relatif dans la bibliothèque (sert de clé aux positions de lecture)
  final String name;
  final bool isDir;
  final int size;
  final DateTime modified;

  const LibraryItem(this.path, this.name, this.isDir, this.size, this.modified);

  String get key => name;
  String get title => isDir ? name : stripExtension(name);

  /// Clé du cache des cases : change si le fichier est remplacé.
  String get cacheKey => stableHash('$name|$size|${modified.millisecondsSinceEpoch}');
}

/// Bibliothèque = un dossier de l'appli.
///  - Android : Android/data/<appli>/files/BD (accessible en USB depuis un ordinateur) ;
///  - iOS : le dossier Documents, visible dans l'app Fichiers › Sur mon iPhone › Planche.
/// On y importe des fichiers avec le sélecteur, ou on y dépose directement des BD.
class Library {
  Library._(this.dir, this.cacheDir, this.supportDir);

  final Directory dir;
  final Directory cacheDir;
  final Directory supportDir;

  static late final Library instance;

  static Future<void> init() async {
    Directory base;
    if (Platform.isAndroid) {
      final ext = await getExternalStorageDirectory();
      base = Directory('${(ext ?? await getApplicationDocumentsDirectory()).path}/BD');
    } else {
      base = await getApplicationDocumentsDirectory();
    }
    await base.create(recursive: true);
    final cache = await getApplicationCacheDirectory();
    final support = await getApplicationSupportDirectory();
    instance = Library._(base, cache, support);
  }

  /// Chemin du dossier, tel qu'on le voit depuis un ordinateur (Android).
  String get androidLocation => dir.path.replaceFirst(RegExp(r'^/storage/emulated/0/'), '');

  Future<List<LibraryItem>> list() async {
    final items = <LibraryItem>[];
    await for (final ent in dir.list(followLinks: false)) {
      final name = ent.path.substring(ent.path.lastIndexOf('/') + 1);
      if (name.startsWith('.') || name == 'Inbox') continue;
      if (ent is Directory) {
        final st = await ent.stat();
        items.add(LibraryItem(ent.path, name, true, 0, st.modified));
      } else if (ent is File) {
        final dot = name.lastIndexOf('.');
        final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
        if (!_bookExt.contains(ext)) continue;
        final st = await ent.stat();
        items.add(LibraryItem(ent.path, name, false, st.size, st.modified));
      }
    }
    // les plus récemment lus d'abord, puis par nom
    final prefs = Prefs.instance;
    int opened(LibraryItem i) => prefs.position(i.key)?.opened ?? 0;
    items.sort((a, b) {
      final c = opened(b).compareTo(opened(a));
      return c != 0 ? c : naturalCompare(a.name, b.name);
    });
    return items;
  }

  /// Copie un fichier choisi dans la bibliothèque. Renvoie son chemin.
  Future<String> importFile(PlatformFile f) async {
    final target = await _freeName(dir, _sanitize(f.name));
    final file = File(target);
    final sink = file.openWrite();
    try {
      await sink.addStream(f.readAsByteStream());
      await sink.close();
    } catch (_) {
      try {
        await sink.close();
      } catch (_) {}
      try {
        await file.delete();
      } catch (_) {}
      rethrow;
    }
    return target;
  }

  /// Crée un livre (dossier) à partir d'images choisies.
  Future<String> importImages(List<PlatformFile> files) async {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final base = 'Images ${now.year}-${two(now.month)}-${two(now.day)} ${two(now.hour)}h${two(now.minute)}';
    final folder = Directory(await _freeName(dir, base));
    await folder.create(recursive: true);
    for (final f in files) {
      final target = await _freeName(folder, _sanitize(f.name));
      final sink = File(target).openWrite();
      try {
        await sink.addStream(f.readAsByteStream());
      } finally {
        await sink.close();
      }
    }
    return folder.path;
  }

  Future<void> delete(LibraryItem item) async {
    if (item.isDir) {
      await Directory(item.path).delete(recursive: true);
    } else {
      await File(item.path).delete();
    }
    await Prefs.instance.forgetPosition(item.key);
    final cases = File('${supportDir.path}/cases/${item.cacheKey}.json');
    if (await cases.exists()) await cases.delete();
  }

  static String _sanitize(String name) {
    final s = name.replaceAll(RegExp(r'[/\\:*?"<>|]'), '_').trim();
    return s.isEmpty ? 'livre' : s;
  }

  static Future<String> _freeName(Directory parent, String name) async {
    final dot = name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final ext = dot > 0 ? name.substring(dot) : '';
    var candidate = '${parent.path}/$name';
    var k = 2;
    while (await FileSystemEntity.type(candidate) != FileSystemEntityType.notFound) {
      candidate = '${parent.path}/$stem ($k)$ext';
      k++;
    }
    return candidate;
  }
}
