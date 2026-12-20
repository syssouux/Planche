import 'package:flutter/services.dart';

class CbrException implements Exception {
  final String code;
  final String message;
  const CbrException(this.code, this.message);

  @override
  String toString() => message;
}

/// Extraction des CBR/RAR par le code natif (junrar sur Android, UnrarKit sur iOS).
class Cbr {
  Cbr._();

  static const _channel = MethodChannel('app.vignettes/cbr');

  /// Extrait les images de l'archive [archive] dans le dossier [dest] (chemins relatifs conservés).
  static Future<void> extractImages(String archive, String dest) async {
    try {
      await _channel.invokeMethod<void>('extract', <String, String>{'archive': archive, 'dest': dest});
    } on PlatformException catch (e) {
      throw CbrException(e.code, e.message ?? e.code);
    } on MissingPluginException {
      throw const CbrException('absent', 'lecture CBR indisponible sur cette plateforme');
    }
  }
}
