// Remplace le test généré par « flutter create » (qui vise une appli d'exemple).
import 'package:flutter_test/flutter_test.dart';
import 'package:vignettes/book/book.dart';
import 'dart:typed_data';

void main() {
  test('reconnaissance du format par le contenu', () {
    expect(Books.sniff(Uint8List.fromList('%PDF-1.7'.codeUnits)), BookKind.pdf);
    expect(Books.sniff(Uint8List.fromList([0x50, 0x4B, 3, 4, 0, 0])), BookKind.zip);
    expect(Books.sniff(Uint8List.fromList('Rar!\x1a\x07\x01\x00'.codeUnits)), BookKind.rar);
    expect(Books.sniff(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])), BookKind.image);
    expect(Books.sniff(Uint8List.fromList([0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C])), BookKind.sevenZip);
    expect(Books.sniff(Uint8List.fromList('hello world'.codeUnits)), BookKind.unknown);
  });
}
