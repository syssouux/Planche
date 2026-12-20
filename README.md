# Planche — panel-by-panel comic reader for Android and iOS (Flutter)

*[Français](README.fr.md)*

Planche opens a PDF, CBZ, CBR, image-based EPUB, single image or folder of images, detects the
panels on each page, and shows them one at a time in portrait and two at a time in landscape. The
interface is black on white with no animations at all, and boosts colours for colour e-ink screens
(Kaleido). The interface is in English or French (see [Language](#language)).

Requirements: Flutter 3.38 or newer (Dart 3.10). For iOS: Xcode, CocoaPods and iOS 14 or later.

## Getting started

The android/ and ios/ folders are in the repository (generated with Flutter 3.50.3):

```
cd planche
flutter test          # checks panel detection, the ZIP reader and image processing
flutter run           # on the connected phone
```

To regenerate them (after deleting them, or with another Flutter version), run
`flutter create --platforms=android,ios --org app.vignettes --project-name planche .` and then
`dart run tool/setup.dart`. `flutter create` does not overwrite existing files.
`tool/setup.dart` makes three adjustments:

- **Android**: `minSdk = 26` (needed by the RAR library) and the display name "Planche".
- **iOS**: adds `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` to Info.plist, so
  the library shows up in the Files app, and sets the deployment target to iOS 14, which
  file_picker requires.

The script reports anything it could not do, which then has to be done by hand.

Release builds: `flutter build apk --release` (APK signed with the debug key, installable
directly) and `flutter build ipa` (signing needs an Apple developer account).

**Without installing anything**: on every push, the `.github/workflows/build.yml` workflow runs
the tests and builds the APK (*Actions* tab, `Planche-apk` artifact). The iOS check is started by
hand (*Actions › Build › Run workflow*), because macOS runners use up ten times more minutes on a
private repository.

**Icon**: `tool/icone/icone.py` (Python, with `rsvg-convert` and ImageMagick) draws the icon and
renders every Android (adaptive and monochrome) and iOS size. The reference drawing is
`tool/icone/planche.svg`.

## Using the app

**Library**: books are imported with "Import a file" or "Import images" (the images become one
book). They can also be copied straight into the app's
folder:

- **Android**: `Android/data/app.vignettes.vignettes/files/BD`, reachable over USB from a
  computer. This folder is deleted when the app is uninstalled.
- **iOS**: in the Files app, On My iPhone › Planche. Files or folders of images can be dropped
  there.

A long press on a book on the home screen deletes it.

| Gesture | Action |
|---|---|
| tap on the right, swipe left, volume down (Android) | next screen |
| tap on the left, swipe right, volume up (Android) | previous screen |
| tap in the middle | menu: page, page/panel mode, page overview, whole page, settings, refresh |
| long press | page overview with numbered panels; tap a panel to jump to it |

In manga mode ("Manga" setting), tap zones, swipes and panel order are reversed, and in landscape
the first panel of a pair is on the right.

Parts of neighbouring panels that show inside a panel's frame (slanted gutter, panels sharing a
border, a balloon that spills over) are covered with the gutter colour. This masking can be
turned off in the settings.

If a page is split badly: menu › "Whole page here". The choice is remembered for that page and
undone with "Detect again". The app reopens a book at the page
and panel where reading stopped.

## Settings for colour e-ink

- **Saturation** (150 % by default), **contrast** and **midtone lightening**: on Kaleido, colours
  come out dull and dark, and 140–180 % saturation makes flat colours readable. On a regular
  screen, use 100 %, 100 % and 0.
- **Anti-ghosting flash**: a brief white (or black) screen every N screens (0 = never); "Refresh" in
  the menu triggers it on demand. Black clears ghosting better, white is easier on
  the eyes.
- **Landscape: two panels side by side**, with smart pairing: a wide panel stays alone rather than
  being shown at half size.
- **Whole page before its panels**.

## Language

The interface follows the phone's language: French if the phone is set to French, English
otherwise. Settings › Reading › Language forces one or the other. The strings live in
`lib/l10n/app_en.arb` and `lib/l10n/app_fr.arb`; the Dart classes are generated from them by
`flutter pub get` (`flutter gen-l10n`). To add a language, copy `app_en.arb` to
`app_<code>.arb`, translate it, and add the choice to the Language setting.

## Panel detection (`lib/panels/panel_detector.dart`)

The detector is pure Dart and runs in an isolate, on a copy of the page scaled down to 800 px on
its long side:

1. The gutter colour is the dominant colour around the edge of the page, which handles yellowed
   paper and black backgrounds.
2. Pixels far from that colour form the "content" mask.
3. A flood fill starts from the edges. Everything it cannot reach is inside a panel, which fills
   in the white skies of framed panels.
4. The connected components of that mask are the candidate panels.
5. Each candidate is split again with X/Y cuts. A balloon straddling a gutter fuses two panels,
   but leaves a sparsely filled band where the cut goes.
6. Panels that share a border with no gutter are split along their common black line.
7. For unframed panels, nearby pieces (text and drawing) are grouped together.
8. Small pieces are attached to the nearest panel and strong overlaps are merged. Reading order
   comes from recursive cuts: rows first, then columns, reversed for manga.
9. Every pixel is assigned to a panel. Inside a panel's frame, the pixels of other panels (plus
   1 px) form a mask that is painted in the gutter colour at display time.

Panels are recomputed every time a page loads (a few tens of milliseconds, in an isolate). Only
pages forced to "whole page" are stored.
`flutter test` runs the detector on synthetic pages. The expected results come from the Kotlin
implementation of the same algorithm, which was also tested on 14 real and synthetic pages.

Known limitations:

- a slanted gutter gives a rectangular frame: the neighbouring panel's part is masked, but the
  frame is wider than the panel;
- double-page spreads and full-page drawings are shown whole;
- panels that overlap without a clear gutter may be merged.

## Formats

| Format | Reading |
|---|---|
| PDF | `pdfx` (PdfRenderer on Android, PDFKit on iOS); no password-protected PDFs |
| CBZ / ZIP / image EPUB | built-in ZIP reader (stored and deflate, ZIP64); pages sorted by name in natural order (2 < 10) |
| CBR / RAR (RAR4 and RAR5) | local plugin `packages/cbr`: junrar 8 on Android, UnrarKit on iOS. The archive is extracted once into the cache on first opening; no encrypted RAR |
| folder of images | subfolders included |
| CB7 (7-Zip) | not supported: repack as CBZ |

The format is recognised from the file's content, not its extension.

If the CBR plugin breaks the build (UnrarKit with a recent Xcode, for example), remove `cbr:`
from `pubspec.yaml` and the `RarBook` class from `lib/book/book.dart`. The rest of the app works
without it.

## Differences between Android and iOS

- Volume keys turn pages on Android only: iOS does not pass those keys to apps.
- Both support rotation and two-panel landscape, and the orientation can be locked in the
  settings.

## Project layout

```
lib/
  main.dart               e-ink theme, language, startup
  l10n/                   interface strings (English, French)
  app/                    settings, library (import, list, delete), widgets
  book/                   page sources: PDF, ZIP, RAR, images; ZIP reader; natural sort
  panels/                 panel detection, splitting into screens (1 or 2 panels)
  reader/                 page processing (isolate), page cache, reader screen
  screens/                home, settings
packages/cbr/             RAR extraction plugin (Java + Swift)
test/                     unit tests (flutter test)
tool/setup.dart           adjusts the generated android/ and ios/ folders
tool/icone/               icon generator and reference SVG
```

## License

[MIT](LICENSE). The RAR plugin depends on junrar (Android) and UnrarKit (iOS), which contain code
under the UnRAR licence: it allows extracting RAR archives but not using that code to rebuild a
RAR compressor.
