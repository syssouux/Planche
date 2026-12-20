// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get importFile => 'Importer un fichier';

  @override
  String get importImages => 'Importer des images';

  @override
  String importingFile(String name) {
    return 'Import de « $name »…';
  }

  @override
  String importingImages(int count) {
    return 'Import de $count images…';
  }

  @override
  String importFailed(String error) {
    return 'Import impossible : $error';
  }

  @override
  String get deleteBookQuestion =>
      'Supprimer ce livre de la bibliothèque ? Le fichier sera effacé de l\'appareil.';

  @override
  String get cancel => 'Annuler';

  @override
  String get delete => 'Supprimer';

  @override
  String deleteFailed(String error) {
    return 'Suppression impossible : $error';
  }

  @override
  String get kindFolder => 'dossier';

  @override
  String notOpenedYet(String kind) {
    return '$kind · pas encore ouvert';
  }

  @override
  String bookProgress(String kind, int page, int pages, String date) {
    return '$kind · page $page / $pages · $date';
  }

  @override
  String get refresh => 'Actualiser';

  @override
  String get settings => 'Réglages';

  @override
  String get emptyLibrary =>
      'Aucun livre pour l\'instant.\n\nPDF, CBZ, CBR, EPUB d\'images ou dossier d\'images : importez-les avec les boutons ci-dessus, ou copiez-les directement dans le dossier de la bibliothèque :';

  @override
  String get locationIos => 'App Fichiers › Sur mon iPhone › Planche';

  @override
  String get panelsDetectedAuto =>
      'Les cases sont détectées automatiquement à la lecture.';

  @override
  String get opening => 'Ouverture…';

  @override
  String openFailed(String error) {
    return 'Ouverture impossible : $error';
  }

  @override
  String loadingPage(int page) {
    return 'Page $page…';
  }

  @override
  String pageUnreadable(int page, String error) {
    return 'Page $page illisible\n$error';
  }

  @override
  String get endOfBook => 'Fin';

  @override
  String get startOfBook => 'Début';

  @override
  String get goToPage => 'Aller à la page';

  @override
  String pageRange(int count) {
    return '1 à $count';
  }

  @override
  String get go => 'Aller';

  @override
  String get prevPage => '‹ Page';

  @override
  String get nextPage => 'Page ›';

  @override
  String get page => 'Page';

  @override
  String pageOf(int page, int count) {
    return 'Page $page / $count';
  }

  @override
  String get modePage => 'Mode : page';

  @override
  String get modePanels => 'Mode : cases';

  @override
  String get overview => 'Vue d\'ensemble';

  @override
  String get detectAgain => 'Re-détecter';

  @override
  String get wholePageHere => 'Page entière ici';

  @override
  String get refreshScreen => 'Rafraîchir';

  @override
  String get close => 'Fermer';

  @override
  String overviewHint(int page, int count, int panels) {
    return 'Page $page / $count · $panels cases · touchez une case';
  }

  @override
  String settingValue(String label, String value) {
    return '$label : $value';
  }

  @override
  String get sectionReading => 'Lecture';

  @override
  String get language => 'Langue';

  @override
  String get languageAuto => 'Téléphone';

  @override
  String get readingDirection => 'Sens de lecture';

  @override
  String get leftToRight => 'Gauche → droite';

  @override
  String get manga => 'Manga';

  @override
  String get orientation => 'Orientation';

  @override
  String get orientationAuto => 'Auto';

  @override
  String get portrait => 'Portrait';

  @override
  String get landscape => 'Paysage';

  @override
  String get pairInLandscape => 'Paysage : 2 cases côte à côte';

  @override
  String get smartPairing => '… sauf les cases larges (appairage intelligent)';

  @override
  String get hideNeighbors => 'Masquer les morceaux des cases voisines';

  @override
  String get pagePreview => 'Montrer la page entière avant ses cases';

  @override
  String get showProgress => 'Afficher la progression';

  @override
  String get tapInvert => 'Inverser les zones de tap';

  @override
  String get volumeKeys => 'Touches de volume pour tourner';

  @override
  String get volumeInvert => 'Inverser les touches de volume';

  @override
  String get sectionEink => 'Écran couleur e-ink';

  @override
  String get saturation => 'Saturation';

  @override
  String get contrast => 'Contraste';

  @override
  String get lighten => 'Éclaircissement des tons moyens';

  @override
  String get blackBackground => 'Fond noir autour des cases';

  @override
  String get flash => 'Flash anti-rémanence';

  @override
  String get flashNever => 'jamais';

  @override
  String flashEvery(int count) {
    return 'tous les $count écrans';
  }

  @override
  String get flashColor => 'Couleur du flash';

  @override
  String get white => 'Blanc';

  @override
  String get black => 'Noir';

  @override
  String get einkHint =>
      'Saturation 0 % = noir et blanc. Sur Kaleido, 140–180 % redonne des aplats lisibles. Mettez 100 % / 100 % / 0 sur un écran classique. Le flash noir nettoie mieux la rémanence, le blanc est plus doux à l\'œil.';

  @override
  String get sectionDetection => 'Détection des cases';

  @override
  String get tolerance => 'Tolérance de la couleur de gouttière';

  @override
  String get minPanel => 'Taille minimale d\'une case';

  @override
  String percentOfPage(String value) {
    return '$value % de la page';
  }

  @override
  String get margin => 'Marge autour des cases';

  @override
  String get sharedBorders => 'Séparer les cases jointives (filet noir commun)';

  @override
  String get detectionHint =>
      'Tolérance plus haute si le papier scanné est jauni ou bruité ; plus basse si des ciels pâles fuient dans la gouttière.';

  @override
  String get clearCache => 'Vider le cache';

  @override
  String get defaults => 'Valeurs par défaut';

  @override
  String get cacheCleared =>
      'Pages forcées en entier oubliées, archives CBR à réextraire.';

  @override
  String get resetQuestion => 'Revenir aux réglages par défaut ?';

  @override
  String get no => 'Non';

  @override
  String get yes => 'Oui';

  @override
  String get sectionHelp => 'Aide';

  @override
  String get helpText =>
      'Tap à droite, balayage vers la gauche ou volume bas : écran suivant. Tap à gauche : précédent. Tap au centre : menu. Appui long : vue d\'ensemble de la page, touchez une case pour y aller. Une page mal découpée : menu › « Page entière ici ». Appui long sur un livre de l\'accueil : le supprimer.';

  @override
  String get errCannotOpen => 'Impossible d\'ouvrir le fichier';

  @override
  String get errEmptyFile => 'Fichier vide ou illisible';

  @override
  String get errSevenZip =>
      'Les CB7 (7-Zip) ne sont pas pris en charge : recompressez en CBZ';

  @override
  String get errUnknownFormat =>
      'Format non reconnu (PDF, CBZ, CBR, EPUB, images)';

  @override
  String get errImage => 'Image illisible';

  @override
  String get errPdf => 'PDF illisible ou protégé par mot de passe';

  @override
  String get errPdfPage => 'Page PDF illisible';

  @override
  String get errZip => 'Archive ZIP illisible';

  @override
  String get errNoImagesInArchive => 'Aucune image dans l\'archive';

  @override
  String get errNoImagesInFolder => 'Aucune image dans ce dossier';

  @override
  String get errRarEncrypted => 'Archive RAR chiffrée : non prise en charge';

  @override
  String get errRar => 'Archive RAR illisible';

  @override
  String get errRender => 'Rendu de la page impossible';

  @override
  String errWithDetail(String message, String detail) {
    return '$message ($detail)';
  }
}
