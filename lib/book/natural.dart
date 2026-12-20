// Tri naturel, reconnaissance des images, hachage stable : utilitaires sans dépendance.

const _imageExt = {'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp', 'jfif'};

/// Vrai pour un nom (ou chemin) d'image, hors fichiers cachés et ressources macOS.
bool isImageName(String path) {
  final p = path.replaceAll('\\', '/');
  final name = p.substring(p.lastIndexOf('/') + 1);
  if (name.startsWith('.') || p.contains('__MACOSX/')) return false;
  final dot = name.lastIndexOf('.');
  if (dot < 0) return false;
  return _imageExt.contains(name.substring(dot + 1).toLowerCase());
}

/// Comparaison « naturelle » : page2 < page10, insensible à la casse.
int naturalCompare(String a, String b) {
  final ca = _chunks(a.toLowerCase());
  final cb = _chunks(b.toLowerCase());
  final n = ca.length < cb.length ? ca.length : cb.length;
  for (var k = 0; k < n; k++) {
    final x = ca[k], y = cb[k];
    int c;
    if (_isDigit(x.codeUnitAt(0)) && _isDigit(y.codeUnitAt(0))) {
      final nx = _trimZeros(x), ny = _trimZeros(y);
      c = nx.length != ny.length ? nx.length - ny.length : nx.compareTo(ny);
    } else {
      c = x.compareTo(y);
    }
    if (c != 0) return c;
  }
  return ca.length - cb.length;
}

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

String _trimZeros(String s) {
  var i = 0;
  while (i < s.length - 1 && s.codeUnitAt(i) == 0x30) {
    i++;
  }
  return s.substring(i);
}

List<String> _chunks(String s) {
  final out = <String>[];
  var k = 0;
  while (k < s.length) {
    final digit = _isDigit(s.codeUnitAt(k));
    final st = k;
    while (k < s.length && _isDigit(s.codeUnitAt(k)) == digit) {
      k++;
    }
    out.add(s.substring(st, k));
  }
  return out;
}

/// Hachage stable (2 × FNV-1a 32 bits) en 16 caractères hexadécimaux.
String stableHash(String s) {
  var h1 = 0x811c9dc5;
  var h2 = 0x050c5d1f;
  for (final c in s.codeUnits) {
    h1 = ((h1 ^ c) * 0x01000193) & 0xFFFFFFFF;
    h2 = ((h2 ^ c) * 0x01000193) & 0xFFFFFFFF;
    h2 = ((h2 << 5) | (h2 >> 27)) & 0xFFFFFFFF;
  }
  return h1.toRadixString(16).padLeft(8, '0') + h2.toRadixString(16).padLeft(8, '0');
}

/// Nom de fichier sans extension (pour l'affichage).
String stripExtension(String name) {
  final dot = name.lastIndexOf('.');
  return (dot > 0 && name.length - dot <= 5) ? name.substring(0, dot) : name;
}
