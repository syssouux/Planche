// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get importFile => 'Import a file';

  @override
  String get importImages => 'Import images';

  @override
  String importingFile(String name) {
    return 'Importing “$name”…';
  }

  @override
  String importingImages(int count) {
    return 'Importing $count images…';
  }

  @override
  String importFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String get deleteBookQuestion =>
      'Remove this book from the library? The file will be deleted from the device.';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String deleteFailed(String error) {
    return 'Could not delete: $error';
  }

  @override
  String get kindFolder => 'folder';

  @override
  String notOpenedYet(String kind) {
    return '$kind · not opened yet';
  }

  @override
  String bookProgress(String kind, int page, int pages, String date) {
    return '$kind · page $page / $pages · $date';
  }

  @override
  String get refresh => 'Refresh';

  @override
  String get settings => 'Settings';

  @override
  String get emptyLibrary =>
      'No books yet.\n\nPDF, CBZ, CBR, image EPUB or a folder of images: import them with the buttons above, or copy them straight into the library folder:';

  @override
  String get locationIos => 'Files app › On My iPhone › Planche';

  @override
  String get panelsDetectedAuto =>
      'Panels are detected automatically as you read.';

  @override
  String get opening => 'Opening…';

  @override
  String openFailed(String error) {
    return 'Could not open: $error';
  }

  @override
  String loadingPage(int page) {
    return 'Page $page…';
  }

  @override
  String pageUnreadable(int page, String error) {
    return 'Page $page could not be read\n$error';
  }

  @override
  String get endOfBook => 'End';

  @override
  String get startOfBook => 'Start';

  @override
  String get goToPage => 'Go to page';

  @override
  String pageRange(int count) {
    return '1 to $count';
  }

  @override
  String get go => 'Go';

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
  String get modePage => 'Mode: page';

  @override
  String get modePanels => 'Mode: panels';

  @override
  String get overview => 'Overview';

  @override
  String get detectAgain => 'Detect again';

  @override
  String get wholePageHere => 'Whole page here';

  @override
  String get refreshScreen => 'Refresh';

  @override
  String get close => 'Close';

  @override
  String overviewHint(int page, int count, int panels) {
    return 'Page $page / $count · $panels panels · tap a panel';
  }

  @override
  String settingValue(String label, String value) {
    return '$label: $value';
  }

  @override
  String get sectionReading => 'Reading';

  @override
  String get language => 'Language';

  @override
  String get languageAuto => 'Phone';

  @override
  String get readingDirection => 'Reading direction';

  @override
  String get leftToRight => 'Left → right';

  @override
  String get manga => 'Manga';

  @override
  String get orientation => 'Orientation';

  @override
  String get orientationAuto => 'Auto';

  @override
  String get portrait => 'Portrait';

  @override
  String get landscape => 'Landscape';

  @override
  String get pairInLandscape => 'Landscape: 2 panels side by side';

  @override
  String get smartPairing => '… except wide panels (smart pairing)';

  @override
  String get hideNeighbors => 'Hide parts of neighbouring panels';

  @override
  String get pagePreview => 'Show the whole page before its panels';

  @override
  String get showProgress => 'Show progress';

  @override
  String get tapInvert => 'Swap tap zones';

  @override
  String get volumeKeys => 'Turn pages with volume keys';

  @override
  String get volumeInvert => 'Swap volume keys';

  @override
  String get sectionEink => 'Colour e-ink screen';

  @override
  String get saturation => 'Saturation';

  @override
  String get contrast => 'Contrast';

  @override
  String get lighten => 'Midtone lightening';

  @override
  String get blackBackground => 'Black background around panels';

  @override
  String get flash => 'Anti-ghosting flash';

  @override
  String get flashNever => 'never';

  @override
  String flashEvery(int count) {
    return 'every $count screens';
  }

  @override
  String get flashColor => 'Flash colour';

  @override
  String get white => 'White';

  @override
  String get black => 'Black';

  @override
  String get einkHint =>
      'Saturation 0 % = black and white. On Kaleido, 140–180 % makes flat colours readable again. Use 100 % / 100 % / 0 on a regular screen. A black flash clears ghosting better, a white one is easier on the eyes.';

  @override
  String get sectionDetection => 'Panel detection';

  @override
  String get tolerance => 'Gutter colour tolerance';

  @override
  String get minPanel => 'Minimum panel size';

  @override
  String percentOfPage(String value) {
    return '$value % of the page';
  }

  @override
  String get margin => 'Margin around panels';

  @override
  String get sharedBorders => 'Split panels sharing a black border';

  @override
  String get detectionHint =>
      'Raise the tolerance if scanned paper is yellowed or noisy; lower it if pale skies leak into the gutter.';

  @override
  String get clearCache => 'Clear cache';

  @override
  String get defaults => 'Default values';

  @override
  String get cacheCleared =>
      'Pages forced to whole forgotten; CBR archives will be extracted again.';

  @override
  String get resetQuestion => 'Restore the default settings?';

  @override
  String get no => 'No';

  @override
  String get yes => 'Yes';

  @override
  String get sectionHelp => 'Help';

  @override
  String get helpText =>
      'Tap on the right, swipe left or volume down: next screen. Tap on the left: previous. Tap in the middle: menu. Long press: page overview, tap a panel to jump to it. A badly split page: menu › “Whole page here”. Long press on a book on the home screen: delete it.';

  @override
  String get errCannotOpen => 'Could not open the file';

  @override
  String get errEmptyFile => 'Empty or unreadable file';

  @override
  String get errSevenZip =>
      'CB7 (7-Zip) files are not supported: repack as CBZ';

  @override
  String get errUnknownFormat => 'Unknown format (PDF, CBZ, CBR, EPUB, images)';

  @override
  String get errImage => 'Unreadable image';

  @override
  String get errPdf => 'Unreadable or password-protected PDF';

  @override
  String get errPdfPage => 'Unreadable PDF page';

  @override
  String get errZip => 'Unreadable ZIP archive';

  @override
  String get errNoImagesInArchive => 'No images in the archive';

  @override
  String get errNoImagesInFolder => 'No images in this folder';

  @override
  String get errRarEncrypted => 'Encrypted RAR archive: not supported';

  @override
  String get errRar => 'Unreadable RAR archive';

  @override
  String get errRender => 'Could not render the page';

  @override
  String errWithDetail(String message, String detail) {
    return '$message ($detail)';
  }
}
