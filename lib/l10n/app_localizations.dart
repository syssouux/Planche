import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @importFile.
  ///
  /// In en, this message translates to:
  /// **'Import a file'**
  String get importFile;

  /// No description provided for @importImages.
  ///
  /// In en, this message translates to:
  /// **'Import images'**
  String get importImages;

  /// No description provided for @importingFile.
  ///
  /// In en, this message translates to:
  /// **'Importing “{name}”…'**
  String importingFile(String name);

  /// No description provided for @importingImages.
  ///
  /// In en, this message translates to:
  /// **'Importing {count} images…'**
  String importingImages(int count);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String importFailed(String error);

  /// No description provided for @deleteBookQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove this book from the library? The file will be deleted from the device.'**
  String get deleteBookQuestion;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete: {error}'**
  String deleteFailed(String error);

  /// No description provided for @kindFolder.
  ///
  /// In en, this message translates to:
  /// **'folder'**
  String get kindFolder;

  /// No description provided for @notOpenedYet.
  ///
  /// In en, this message translates to:
  /// **'{kind} · not opened yet'**
  String notOpenedYet(String kind);

  /// No description provided for @bookProgress.
  ///
  /// In en, this message translates to:
  /// **'{kind} · page {page} / {pages} · {date}'**
  String bookProgress(String kind, int page, int pages, String date);

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @emptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'No books yet.\n\nPDF, CBZ, CBR, image EPUB or a folder of images: import them with the buttons above, or copy them straight into the library folder:'**
  String get emptyLibrary;

  /// No description provided for @locationIos.
  ///
  /// In en, this message translates to:
  /// **'Files app › On My iPhone › Planche'**
  String get locationIos;

  /// No description provided for @panelsDetectedAuto.
  ///
  /// In en, this message translates to:
  /// **'Panels are detected automatically as you read.'**
  String get panelsDetectedAuto;

  /// No description provided for @opening.
  ///
  /// In en, this message translates to:
  /// **'Opening…'**
  String get opening;

  /// No description provided for @openFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open: {error}'**
  String openFailed(String error);

  /// No description provided for @loadingPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}…'**
  String loadingPage(int page);

  /// No description provided for @pageUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Page {page} could not be read\n{error}'**
  String pageUnreadable(int page, String error);

  /// No description provided for @endOfBook.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get endOfBook;

  /// No description provided for @startOfBook.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startOfBook;

  /// No description provided for @goToPage.
  ///
  /// In en, this message translates to:
  /// **'Go to page'**
  String get goToPage;

  /// No description provided for @pageRange.
  ///
  /// In en, this message translates to:
  /// **'1 to {count}'**
  String pageRange(int count);

  /// No description provided for @go.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get go;

  /// No description provided for @prevPage.
  ///
  /// In en, this message translates to:
  /// **'‹ Page'**
  String get prevPage;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Page ›'**
  String get nextPage;

  /// No description provided for @page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get page;

  /// No description provided for @pageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} / {count}'**
  String pageOf(int page, int count);

  /// No description provided for @modePage.
  ///
  /// In en, this message translates to:
  /// **'Mode: page'**
  String get modePage;

  /// No description provided for @modePanels.
  ///
  /// In en, this message translates to:
  /// **'Mode: panels'**
  String get modePanels;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @detectAgain.
  ///
  /// In en, this message translates to:
  /// **'Detect again'**
  String get detectAgain;

  /// No description provided for @wholePageHere.
  ///
  /// In en, this message translates to:
  /// **'Whole page here'**
  String get wholePageHere;

  /// No description provided for @refreshScreen.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshScreen;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @overviewHint.
  ///
  /// In en, this message translates to:
  /// **'Page {page} / {count} · {panels} panels · tap a panel'**
  String overviewHint(int page, int count, int panels);

  /// No description provided for @settingValue.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String settingValue(String label, String value);

  /// No description provided for @sectionReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get sectionReading;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageAuto.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get languageAuto;

  /// No description provided for @readingDirection.
  ///
  /// In en, this message translates to:
  /// **'Reading direction'**
  String get readingDirection;

  /// No description provided for @leftToRight.
  ///
  /// In en, this message translates to:
  /// **'Left → right'**
  String get leftToRight;

  /// No description provided for @manga.
  ///
  /// In en, this message translates to:
  /// **'Manga'**
  String get manga;

  /// No description provided for @orientation.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get orientation;

  /// No description provided for @orientationAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get orientationAuto;

  /// No description provided for @portrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get portrait;

  /// No description provided for @landscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get landscape;

  /// No description provided for @pairInLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape: 2 panels side by side'**
  String get pairInLandscape;

  /// No description provided for @smartPairing.
  ///
  /// In en, this message translates to:
  /// **'… except wide panels (smart pairing)'**
  String get smartPairing;

  /// No description provided for @hideNeighbors.
  ///
  /// In en, this message translates to:
  /// **'Hide parts of neighbouring panels'**
  String get hideNeighbors;

  /// No description provided for @pagePreview.
  ///
  /// In en, this message translates to:
  /// **'Show the whole page before its panels'**
  String get pagePreview;

  /// No description provided for @showProgress.
  ///
  /// In en, this message translates to:
  /// **'Show progress'**
  String get showProgress;

  /// No description provided for @tapInvert.
  ///
  /// In en, this message translates to:
  /// **'Swap tap zones'**
  String get tapInvert;

  /// No description provided for @volumeKeys.
  ///
  /// In en, this message translates to:
  /// **'Turn pages with volume keys'**
  String get volumeKeys;

  /// No description provided for @volumeInvert.
  ///
  /// In en, this message translates to:
  /// **'Swap volume keys'**
  String get volumeInvert;

  /// No description provided for @sectionEink.
  ///
  /// In en, this message translates to:
  /// **'Colour e-ink screen'**
  String get sectionEink;

  /// No description provided for @saturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturation;

  /// No description provided for @contrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get contrast;

  /// No description provided for @lighten.
  ///
  /// In en, this message translates to:
  /// **'Midtone lightening'**
  String get lighten;

  /// No description provided for @blackBackground.
  ///
  /// In en, this message translates to:
  /// **'Black background around panels'**
  String get blackBackground;

  /// No description provided for @flash.
  ///
  /// In en, this message translates to:
  /// **'Anti-ghosting flash'**
  String get flash;

  /// No description provided for @flashNever.
  ///
  /// In en, this message translates to:
  /// **'never'**
  String get flashNever;

  /// No description provided for @flashEvery.
  ///
  /// In en, this message translates to:
  /// **'every {count} screens'**
  String flashEvery(int count);

  /// No description provided for @flashColor.
  ///
  /// In en, this message translates to:
  /// **'Flash colour'**
  String get flashColor;

  /// No description provided for @white.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get white;

  /// No description provided for @black.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get black;

  /// No description provided for @einkHint.
  ///
  /// In en, this message translates to:
  /// **'Saturation 0 % = black and white. On Kaleido, 140–180 % makes flat colours readable again. Use 100 % / 100 % / 0 on a regular screen. A black flash clears ghosting better, a white one is easier on the eyes.'**
  String get einkHint;

  /// No description provided for @sectionDetection.
  ///
  /// In en, this message translates to:
  /// **'Panel detection'**
  String get sectionDetection;

  /// No description provided for @tolerance.
  ///
  /// In en, this message translates to:
  /// **'Gutter colour tolerance'**
  String get tolerance;

  /// No description provided for @minPanel.
  ///
  /// In en, this message translates to:
  /// **'Minimum panel size'**
  String get minPanel;

  /// No description provided for @percentOfPage.
  ///
  /// In en, this message translates to:
  /// **'{value} % of the page'**
  String percentOfPage(String value);

  /// No description provided for @margin.
  ///
  /// In en, this message translates to:
  /// **'Margin around panels'**
  String get margin;

  /// No description provided for @sharedBorders.
  ///
  /// In en, this message translates to:
  /// **'Split panels sharing a black border'**
  String get sharedBorders;

  /// No description provided for @detectionHint.
  ///
  /// In en, this message translates to:
  /// **'Raise the tolerance if scanned paper is yellowed or noisy; lower it if pale skies leak into the gutter.'**
  String get detectionHint;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get clearCache;

  /// No description provided for @defaults.
  ///
  /// In en, this message translates to:
  /// **'Default values'**
  String get defaults;

  /// No description provided for @cacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Pages forced to whole forgotten; CBR archives will be extracted again.'**
  String get cacheCleared;

  /// No description provided for @resetQuestion.
  ///
  /// In en, this message translates to:
  /// **'Restore the default settings?'**
  String get resetQuestion;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @sectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get sectionHelp;

  /// No description provided for @helpText.
  ///
  /// In en, this message translates to:
  /// **'Tap on the right, swipe left or volume down: next screen. Tap on the left: previous. Tap in the middle: menu. Long press: page overview, tap a panel to jump to it. A badly split page: menu › “Whole page here”. Long press on a book on the home screen: delete it.'**
  String get helpText;

  /// No description provided for @errCannotOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not open the file'**
  String get errCannotOpen;

  /// No description provided for @errEmptyFile.
  ///
  /// In en, this message translates to:
  /// **'Empty or unreadable file'**
  String get errEmptyFile;

  /// No description provided for @errSevenZip.
  ///
  /// In en, this message translates to:
  /// **'CB7 (7-Zip) files are not supported: repack as CBZ'**
  String get errSevenZip;

  /// No description provided for @errUnknownFormat.
  ///
  /// In en, this message translates to:
  /// **'Unknown format (PDF, CBZ, CBR, EPUB, images)'**
  String get errUnknownFormat;

  /// No description provided for @errImage.
  ///
  /// In en, this message translates to:
  /// **'Unreadable image'**
  String get errImage;

  /// No description provided for @errPdf.
  ///
  /// In en, this message translates to:
  /// **'Unreadable or password-protected PDF'**
  String get errPdf;

  /// No description provided for @errPdfPage.
  ///
  /// In en, this message translates to:
  /// **'Unreadable PDF page'**
  String get errPdfPage;

  /// No description provided for @errZip.
  ///
  /// In en, this message translates to:
  /// **'Unreadable ZIP archive'**
  String get errZip;

  /// No description provided for @errNoImagesInArchive.
  ///
  /// In en, this message translates to:
  /// **'No images in the archive'**
  String get errNoImagesInArchive;

  /// No description provided for @errNoImagesInFolder.
  ///
  /// In en, this message translates to:
  /// **'No images in this folder'**
  String get errNoImagesInFolder;

  /// No description provided for @errRarEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Encrypted RAR archive: not supported'**
  String get errRarEncrypted;

  /// No description provided for @errRar.
  ///
  /// In en, this message translates to:
  /// **'Unreadable RAR archive'**
  String get errRar;

  /// No description provided for @errRender.
  ///
  /// In en, this message translates to:
  /// **'Could not render the page'**
  String get errRender;

  /// No description provided for @errWithDetail.
  ///
  /// In en, this message translates to:
  /// **'{message} ({detail})'**
  String errWithDetail(String message, String detail);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
