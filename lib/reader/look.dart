/// Rendu pour encre électronique couleur (Kaleido & co : couleurs ternes et sombres).
class Look {
  final double saturation;
  final double contrast;

  /// < 1 éclaircit les tons moyens
  final double gamma;

  /// couleur ARGB du fond autour des cases
  final int background;

  const Look({
    this.saturation = 1.5,
    this.contrast = 1.15,
    this.gamma = 0.9,
    this.background = 0xFFFFFFFF,
  });

  bool get neutral => saturation == 1 && contrast == 1 && gamma == 1;

  /// Ce qui change les pixels des pages (le fond n'en fait pas partie).
  String get signature => '$saturation|$contrast|$gamma';
}
