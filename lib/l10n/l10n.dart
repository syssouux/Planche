import 'package:flutter/widgets.dart';

import '../book/book.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// Chaînes de l'interface dans la langue courante (anglais ou français).
  AppLocalizations get t => AppLocalizations.of(this);
}

/// Message d'erreur lisible pour une exception de lecture de livre.
String bookErrorText(AppLocalizations t, BookException e) {
  final String m;
  switch (e.code) {
    case BookError.cannotOpen:
      m = t.errCannotOpen;
    case BookError.emptyFile:
      m = t.errEmptyFile;
    case BookError.sevenZip:
      m = t.errSevenZip;
    case BookError.unknownFormat:
      m = t.errUnknownFormat;
    case BookError.image:
      m = t.errImage;
    case BookError.pdf:
      m = t.errPdf;
    case BookError.pdfPage:
      m = t.errPdfPage;
    case BookError.zip:
      m = t.errZip;
    case BookError.noImagesInArchive:
      m = t.errNoImagesInArchive;
    case BookError.noImagesInFolder:
      m = t.errNoImagesInFolder;
    case BookError.rarEncrypted:
      m = t.errRarEncrypted;
    case BookError.rar:
      m = t.errRar;
    case BookError.render:
      m = t.errRender;
  }
  final d = e.detail;
  return d == null || d.isEmpty ? m : t.errWithDetail(m, d);
}

/// Texte d'une erreur quelconque (exception de livre traduite, sinon brute).
String errorText(AppLocalizations t, Object e) => e is BookException ? bookErrorText(t, e) : '$e';
