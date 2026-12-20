// Lecteur ZIP minimal à accès direct (CBZ, ZIP, EPUB) : lit le répertoire central,
// puis une entrée à la fois. Méthodes « stockée » et « deflate », ZIP64 compris.
// Synchrone : à appeler dans un isolate (voir ZipBook).

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

class ZipEntry {
  final String name;
  final int method;
  final int compressedSize;
  final int size;
  final int localHeaderOffset;
  final bool encrypted;

  const ZipEntry(this.name, this.method, this.compressedSize, this.size, this.localHeaderOffset, this.encrypted);

  bool get isDirectory => name.endsWith('/');
}

class ZipArchive {
  ZipArchive._();

  static const _le = Endian.little;

  static List<ZipEntry> readEntries(String path) {
    final raf = File(path).openSync();
    try {
      final len = raf.lengthSync();
      if (len < 22) throw const FormatException('archive ZIP trop courte');
      final tailLen = math.min(len, 22 + 0xFFFF);
      raf.setPositionSync(len - tailLen);
      final tail = raf.readSync(tailLen);
      var eocd = -1;
      for (var i = tail.length - 22; i >= 0; i--) {
        if (tail[i] == 0x50 && tail[i + 1] == 0x4b && tail[i + 2] == 0x05 && tail[i + 3] == 0x06) {
          eocd = i;
          break;
        }
      }
      if (eocd < 0) throw const FormatException('fin d\'archive ZIP introuvable');
      final t = ByteData.sublistView(tail);
      var count = t.getUint16(eocd + 10, _le);
      var cdSize = t.getUint32(eocd + 12, _le);
      var cdOffset = t.getUint32(eocd + 16, _le);

      // ZIP64
      if (count == 0xFFFF || cdSize == 0xFFFFFFFF || cdOffset == 0xFFFFFFFF) {
        final loc = eocd - 20;
        if (loc >= 0 && t.getUint32(loc, _le) == 0x07064b50) {
          raf.setPositionSync(t.getUint64(loc + 8, _le));
          final z = ByteData.sublistView(raf.readSync(56));
          if (z.lengthInBytes >= 56 && z.getUint32(0, _le) == 0x06064b50) {
            count = z.getUint64(32, _le);
            cdSize = z.getUint64(40, _le);
            cdOffset = z.getUint64(48, _le);
          }
        }
      }

      raf.setPositionSync(cdOffset);
      final cd = raf.readSync(cdSize);
      final c = ByteData.sublistView(cd);
      final entries = <ZipEntry>[];
      var p = 0;
      for (var k = 0; k < count && p + 46 <= cd.length; k++) {
        if (c.getUint32(p, _le) != 0x02014b50) break;
        final flags = c.getUint16(p + 8, _le);
        final method = c.getUint16(p + 10, _le);
        var comp = c.getUint32(p + 20, _le);
        var size = c.getUint32(p + 24, _le);
        final nameLen = c.getUint16(p + 28, _le);
        final extraLen = c.getUint16(p + 30, _le);
        final commentLen = c.getUint16(p + 32, _le);
        var offset = c.getUint32(p + 42, _le);
        if (p + 46 + nameLen + extraLen > cd.length) break;
        final nameBytes = Uint8List.sublistView(cd, p + 46, p + 46 + nameLen);

        // champ supplémentaire ZIP64 (0x0001) : tailles et position sur 64 bits
        var e = p + 46 + nameLen;
        final eEnd = e + extraLen;
        while (e + 4 <= eEnd) {
          final id = c.getUint16(e, _le);
          final sz = c.getUint16(e + 2, _le);
          if (id == 0x0001) {
            var q = e + 4;
            final qEnd = math.min(eEnd, e + 4 + sz);
            if (size == 0xFFFFFFFF && q + 8 <= qEnd) {
              size = c.getUint64(q, _le);
              q += 8;
            }
            if (comp == 0xFFFFFFFF && q + 8 <= qEnd) {
              comp = c.getUint64(q, _le);
              q += 8;
            }
            if (offset == 0xFFFFFFFF && q + 8 <= qEnd) {
              offset = c.getUint64(q, _le);
              q += 8;
            }
          }
          e += 4 + sz;
        }

        final name = (flags & 0x800) != 0 ? utf8.decode(nameBytes, allowMalformed: true) : _decodeName(nameBytes);
        entries.add(ZipEntry(name, method, comp, size, offset, (flags & 1) != 0));
        p += 46 + nameLen + extraLen + commentLen;
      }
      return entries;
    } finally {
      raf.closeSync();
    }
  }

  /// Noms sans drapeau UTF-8 : UTF-8 s'il est valide, sinon Latin-1 (approximation de CP437).
  static String _decodeName(List<int> b) {
    try {
      return utf8.decode(b);
    } on FormatException {
      return latin1.decode(b);
    }
  }

  static Uint8List readEntry(String path, ZipEntry entry) {
    if (entry.encrypted) throw const FormatException('entrée ZIP chiffrée');
    final raf = File(path).openSync();
    try {
      raf.setPositionSync(entry.localHeaderOffset);
      final head = raf.readSync(30);
      if (head.length < 30) throw const FormatException('entrée ZIP tronquée');
      final h = ByteData.sublistView(head);
      if (h.getUint32(0, _le) != 0x04034b50) throw const FormatException('en-tête ZIP invalide');
      final n = h.getUint16(26, _le);
      final x = h.getUint16(28, _le);
      raf.setPositionSync(entry.localHeaderOffset + 30 + n + x);
      final data = raf.readSync(entry.compressedSize);
      switch (entry.method) {
        case 0:
          return data;
        case 8:
          final out = ZLibDecoder(raw: true).convert(data);
          return out is Uint8List ? out : Uint8List.fromList(out);
        default:
          throw FormatException('compression ZIP ${entry.method} non prise en charge');
      }
    } finally {
      raf.closeSync();
    }
  }
}
