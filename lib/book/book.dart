// Sources de pages : PDF (pdfx), CBZ/ZIP/EPUB (lecteur ZIP maison), CBR/RAR (plugin cbr),
// dossier d'images. Chaque page est rendue en ui.Image à la taille utile seulement.

import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cbr/cbr.dart';
import 'package:pdfx/pdfx.dart' as pdf;

import 'natural.dart';
import 'zip.dart';

/// Erreurs de lecture d'un livre ; le texte affiché est traduit par l'interface (l10n.dart).
enum BookError {
  cannotOpen,
  emptyFile,
  sevenZip,
  unknownFormat,
  image,
  pdf,
  pdfPage,
  zip,
  noImagesInArchive,
  noImagesInFolder,
  rarEncrypted,
  rar,
  render,
}

class BookException implements Exception {
  final BookError code;

  /// détail technique (message de la bibliothèque sous-jacente), non traduit
  final String? detail;
  const BookException(this.code, [this.detail]);

  @override
  String toString() => detail == null ? code.name : '${code.name}: $detail';
}

abstract class Book {
  int get pageCount;

  /// Page [index] (à partir de 0), au plus [maxSide] px de grand côté.
  Future<ui.Image> render(int index, int maxSide);

  Future<void> close();
}

enum BookKind { pdf, zip, rar, sevenZip, image, unknown }

class Books {
  Books._();

  /// Ouvre un fichier (le format est reconnu par son contenu) ou un dossier d'images.
  static Future<Book> open(String path, {required Directory cacheDir}) async {
    if (await FileSystemEntity.isDirectory(path)) return ImageListBook.fromDirectory(Directory(path));
    var head = Uint8List(0);
    try {
      final raf = await File(path).open();
      try {
        head = await raf.read(16);
      } finally {
        await raf.close();
      }
    } on FileSystemException {
      throw const BookException(BookError.cannotOpen);
    }
    if (head.length < 4) throw const BookException(BookError.emptyFile);
    final kind = sniff(head);
    if (kind == BookKind.pdf) return PdfBook.open(path);
    if (kind == BookKind.zip) return ZipBook.open(path);
    if (kind == BookKind.rar) return RarBook.open(path, cacheDir);
    if (kind == BookKind.image) return ImageListBook([path]);
    if (kind == BookKind.sevenZip) {
      throw const BookException(BookError.sevenZip);
    }
    throw const BookException(BookError.unknownFormat);
  }

  static BookKind sniff(Uint8List h) {
    int at(int i) => i < h.length ? h[i] : -1;
    bool ascii(int i, String s) {
      for (var k = 0; k < s.length; k++) {
        if (at(i + k) != s.codeUnitAt(k)) return false;
      }
      return true;
    }

    if (ascii(0, '%PDF')) return BookKind.pdf;
    if (at(0) == 0x50 && at(1) == 0x4B && (at(2) == 3 || at(2) == 5 || at(2) == 7)) return BookKind.zip;
    if (ascii(0, 'Rar!')) return BookKind.rar;
    if (at(0) == 0x37 && at(1) == 0x7A && at(2) == 0xBC && at(3) == 0xAF) return BookKind.sevenZip;
    if (at(0) == 0xFF && at(1) == 0xD8) return BookKind.image; // JPEG
    if (at(0) == 0x89 && ascii(1, 'PNG')) return BookKind.image;
    if (ascii(0, 'GIF8')) return BookKind.image;
    if (ascii(0, 'RIFF') && ascii(8, 'WEBP')) return BookKind.image;
    if (ascii(0, 'BM')) return BookKind.image;
    return BookKind.unknown;
  }
}

/// Décodage d'une image encodée, réduite au décodage si elle dépasse [maxSide].
class ImageDecode {
  ImageDecode._();

  static Future<ui.Image> decode(Uint8List bytes, int maxSide) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? desc;
    ui.Codec? codec;
    try {
      desc = await ui.ImageDescriptor.encoded(buffer);
      final w = desc.width, h = desc.height;
      if (w <= 0 || h <= 0) throw const BookException(BookError.image);
      final s = math.min(maxSide / w, maxSide / h);
      int? tw, th;
      if (s < 1) {
        tw = math.max<int>(1, (w * s).round());
        th = math.max<int>(1, (h * s).round());
      }
      codec = await desc.instantiateCodec(targetWidth: tw, targetHeight: th);
      final frame = await codec.getNextFrame();
      return frame.image;
    } on BookException {
      rethrow;
    } catch (e) {
      throw BookException(BookError.image, '$e');
    } finally {
      codec?.dispose();
      desc?.dispose();
      buffer.dispose();
    }
  }
}

// ---------------------------------------------------------------- PDF

class PdfBook implements Book {
  PdfBook._(this._doc);

  final pdf.PdfDocument _doc;
  Future<void> _lock = Future<void>.value();

  static Future<PdfBook> open(String path) async {
    try {
      return PdfBook._(await pdf.PdfDocument.openFile(path));
    } catch (e) {
      throw BookException(BookError.pdf, '$e');
    }
  }

  @override
  int get pageCount => _doc.pagesCount;

  /// Une page à la fois : Android refuse d'ouvrir une page tant que la précédente est ouverte.
  @override
  Future<ui.Image> render(int index, int maxSide) {
    final f = _lock.then((_) => _render(index, maxSide));
    _lock = f.then<void>((_) {}, onError: (Object _) {});
    return f;
  }

  Future<ui.Image> _render(int index, int maxSide) async {
    final page = await _doc.getPage(index + 1);
    var bytes = Uint8List(0);
    try {
      final s = math.min(maxSide / page.width, maxSide / page.height);
      final img = await page.render(
        width: (page.width * s).roundToDouble(),
        height: (page.height * s).roundToDouble(),
        format: pdf.PdfPageImageFormat.jpeg,
        backgroundColor: '#FFFFFF',
        quality: 95,
      );
      if (img == null) throw const BookException(BookError.pdfPage);
      bytes = img.bytes;
    } finally {
      await page.close();
    }
    return ImageDecode.decode(bytes, maxSide + 8);
  }

  @override
  Future<void> close() => _lock.then((_) => _doc.close());
}

// ---------------------------------------------------------------- CBZ / ZIP / EPUB

class ZipBook implements Book {
  ZipBook._(this.path, this.entries);

  final String path;
  final List<ZipEntry> entries;

  static Future<ZipBook> open(String path) async {
    var all = const <ZipEntry>[];
    try {
      all = await _entries(path);
    } catch (e) {
      throw BookException(BookError.zip, '$e');
    }
    final images = all.where((e) => !e.isDirectory && isImageName(e.name)).toList()
      ..sort((a, b) => naturalCompare(a.name, b.name));
    if (images.isEmpty) throw const BookException(BookError.noImagesInArchive);
    return ZipBook._(path, images);
  }

  static Future<List<ZipEntry>> _entries(String path) => Isolate.run(() => ZipArchive.readEntries(path));

  static Future<Uint8List> _read(String path, ZipEntry e) => Isolate.run(() => ZipArchive.readEntry(path, e));

  @override
  int get pageCount => entries.length;

  @override
  Future<ui.Image> render(int index, int maxSide) async {
    final bytes = await _read(path, entries[index]);
    return ImageDecode.decode(bytes, maxSide);
  }

  @override
  Future<void> close() async {}
}

// ---------------------------------------------------------------- images (dossier, CBR extrait)

class ImageListBook implements Book {
  ImageListBook(this.files);

  final List<String> files;

  static Future<ImageListBook> fromDirectory(Directory dir) async {
    final found = await listImages(dir);
    if (found.isEmpty) throw const BookException(BookError.noImagesInFolder);
    return ImageListBook(found);
  }

  /// Images du dossier et de ses sous-dossiers, triées par chemin relatif (tri naturel).
  static Future<List<String>> listImages(Directory dir) async {
    final out = <String>[];
    await for (final ent in dir.list(recursive: true, followLinks: false)) {
      if (ent is File && isImageName(ent.path)) out.add(ent.path);
    }
    final rootLen = dir.path.length + 1;
    String rel(String p) => p.length > rootLen ? p.substring(rootLen) : p;
    out.sort((a, b) => naturalCompare(rel(a), rel(b)));
    return out;
  }

  @override
  int get pageCount => files.length;

  @override
  Future<ui.Image> render(int index, int maxSide) async {
    final bytes = await File(files[index]).readAsBytes();
    return ImageDecode.decode(bytes, maxSide);
  }

  @override
  Future<void> close() async {}
}

/// CBR : extrait une fois les images dans le cache (une seule archive gardée), puis lit le dossier.
class RarBook {
  RarBook._();

  static Future<Book> open(String path, Directory cacheDir) async {
    final stat = await File(path).stat();
    final key = stableHash('$path|${stat.size}|${stat.modified.millisecondsSinceEpoch}');
    final root = Directory('${cacheDir.path}/rar');
    final dir = Directory('${root.path}/$key');
    final done = File('${dir.path}/.complet');
    if (!await done.exists()) {
      if (await root.exists()) {
        await for (final d in root.list()) {
          if (d.path != dir.path) {
            try {
              await d.delete(recursive: true);
            } catch (_) {}
          }
        }
      }
      if (await dir.exists()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      try {
        await Cbr.extractImages(path, dir.path);
      } on CbrException catch (e) {
        throw e.code == 'encrypted'
            ? const BookException(BookError.rarEncrypted)
            : BookException(BookError.rar, e.message);
      }
      await done.writeAsString('ok');
    }
    return ImageListBook.fromDirectory(dir);
  }
}
