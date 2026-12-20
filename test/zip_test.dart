import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vignettes/book/natural.dart';
import 'package:vignettes/book/zip.dart';

/// Écrit une archive ZIP minimale (entrées stockées ou deflate, CRC non vérifié par le lecteur).
Uint8List buildZip(Map<String, List<int>> files, {required bool deflate}) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  void u16(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF]);
  void u32(BytesBuilder b, int v) => b.add([v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);
  for (final e in files.entries) {
    final name = e.key.codeUnits;
    final data = deflate ? ZLibEncoder(raw: true).convert(e.value) : e.value;
    final offset = out.length;
    u32(out, 0x04034b50);
    u16(out, 20);
    u16(out, 0x800);
    u16(out, deflate ? 8 : 0);
    u16(out, 0);
    u16(out, 0);
    u32(out, 0);
    u32(out, data.length);
    u32(out, e.value.length);
    u16(out, name.length);
    u16(out, 0);
    out.add(name);
    out.add(data);

    u32(central, 0x02014b50);
    u16(central, 20);
    u16(central, 20);
    u16(central, 0x800);
    u16(central, deflate ? 8 : 0);
    u16(central, 0);
    u16(central, 0);
    u32(central, 0);
    u32(central, data.length);
    u32(central, e.value.length);
    u16(central, name.length);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u16(central, 0);
    u32(central, 0);
    u32(central, offset);
    central.add(name);
  }
  final cdOffset = out.length;
  final cd = central.takeBytes();
  out.add(cd);
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, files.length);
  u16(out, files.length);
  u32(out, cd.length);
  u32(out, cdOffset);
  u16(out, 0);
  return out.takeBytes();
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('vignettes_zip'));
  tearDown(() => tmp.deleteSync(recursive: true));

  for (final deflate in [false, true]) {
    test('lecture ZIP (${deflate ? 'deflate' : 'stockée'})', () {
      final files = {
        'BD/page10.jpg': List<int>.generate(5000, (i) => i * 7 & 0xFF),
        'BD/page2.jpg': List<int>.generate(3000, (i) => 42),
        'BD/': <int>[],
        'lisez-moi.txt': 'bonjour'.codeUnits,
      };
      final f = File('${tmp.path}/t.cbz')..writeAsBytesSync(buildZip(files, deflate: deflate));
      final entries = ZipArchive.readEntries(f.path);
      expect(entries.map((e) => e.name).toSet(), files.keys.toSet());
      final images = entries.where((e) => !e.isDirectory && isImageName(e.name)).toList()
        ..sort((a, b) => naturalCompare(a.name, b.name));
      expect(images.map((e) => e.name).toList(), ['BD/page2.jpg', 'BD/page10.jpg']);
      for (final e in images) {
        expect(ZipArchive.readEntry(f.path, e), files[e.name]);
      }
    });
  }

  test('tri naturel et noms d\'images', () {
    final names = ['p10.png', 'P2.png', 'p1.png', 'p02b.png'];
    names.sort(naturalCompare);
    expect(names, ['p1.png', 'P2.png', 'p02b.png', 'p10.png']);
    expect(isImageName('a/b/IMG.JPEG'), isTrue);
    expect(isImageName('__MACOSX/a/._x.jpg'), isFalse);
    expect(isImageName('notes.txt'), isFalse);
  });
}
