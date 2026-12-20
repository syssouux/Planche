# Planche — lecteur de BD case par case, Android et iOS (Flutter)

*[English](README.md)*

Lit un PDF, CBZ, CBR, EPUB d'images, une image ou un dossier d'images, détecte les cases de
chaque planche, puis les affiche une par une en portrait et deux par deux en paysage.
L'interface est en noir sur blanc, sans aucune animation, avec un renfort des couleurs pour les
écrans e-ink couleur (Kaleido). Elle est en français ou en anglais (voir [Langue](#langue)).

Prérequis : Flutter 3.38 ou plus récent (Dart 3.10). Pour iOS : Xcode, CocoaPods, et iOS 14
minimum.

## Mise en route

Les dossiers android/ et ios/ sont dans le dépôt (générés avec Flutter 3.50.3) :

```
cd planche
flutter test          # vérifie la détection des cases, le lecteur ZIP, le traitement d'image
flutter run           # sur le téléphone branché
```

Pour les régénérer (après les avoir supprimés, ou avec une autre version de Flutter) :
`flutter create --platforms=android,ios --org app.vignettes --project-name planche .` puis
`dart run tool/setup.dart`. `flutter create` n'écrase aucun fichier existant. `tool/setup.dart`
fait trois réglages :

- **Android** : `minSdk = 26` (la bibliothèque RAR en a besoin) et le nom « Planche ».
- **iOS** : il ajoute `UIFileSharingEnabled` et `LSSupportsOpeningDocumentsInPlace` dans
  Info.plist (la bibliothèque apparaît alors dans l'app Fichiers). Il passe aussi la cible à
  iOS 14, que file_picker exige.

Le script signale ce qu'il n'a pas pu faire, et on le fait alors à la main.

Pour les versions finales : `flutter build apk --release` (APK signée avec la clé de debug,
installable directement) et `flutter build ipa` (il faut un compte Apple pour signer).

**Sans rien installer** : poussez le dossier sur GitHub. À chaque push, le workflow
`.github/workflows/build.yml` lance les tests et compile l'APK (onglet *Actions*, artefact
`Planche-apk`). La vérification iOS se lance à la main (*Actions › Build › Run workflow*) :
sur un dépôt privé, les machines macOS décomptent dix fois plus de minutes.

**Icône** : `tool/icone/icone.py` (Python, avec `rsvg-convert` et ImageMagick) dessine l'icône et
en produit toutes les tailles Android (adaptative et monochrome) et iOS. Le dessin de référence est
`tool/icone/planche.svg`.

## Utilisation

**Bibliothèque** : on importe ses livres avec « Importer un fichier » (ou « Importer des images »,
qui en fait un livre). On peut aussi les copier directement dans le dossier de l'appli :

- **Android** : `Android/data/app.vignettes.vignettes/files/BD`, accessible en USB depuis un
  ordinateur. Ce dossier est effacé si on désinstalle l'appli.
- **iOS** : dans l'app Fichiers, Sur mon iPhone › Planche. On peut y glisser des fichiers ou
  des dossiers d'images.

Un appui long sur un livre de l'accueil le supprime.

| Geste | Action |
|---|---|
| tap à droite, balayage vers la gauche, volume bas (Android) | écran suivant |
| tap à gauche, balayage vers la droite, volume haut (Android) | écran précédent |
| tap au centre | menu : page, mode page/cases, vue d'ensemble, page entière, réglages, rafraîchir |
| appui long | vue d'ensemble de la page avec ses cases numérotées ; toucher une case pour y aller |

En manga (réglage « Manga »), les zones de tap, les balayages et l'ordre des cases s'inversent.
En paysage, la première case d'une paire est alors à droite.

Les morceaux des cases voisines qui dépassent dans le cadre d'une case (gouttière oblique, cases
jointives, bulle qui déborde) sont recouverts de la couleur de la gouttière. On peut désactiver ce
masquage dans les réglages.

Si une page est mal découpée : menu › « Page entière ici ». Le choix est mémorisé pour cette page
et on revient en arrière avec « Re-détecter ». L'appli reprend à la page et à la case où l'on
s'était arrêté.

## Réglages pour l'encre couleur

- **Saturation** (150 % par défaut), **contraste**, **éclaircissement des tons moyens** : sur
  Kaleido, les couleurs sortent ternes et sombres, et 140 à 180 % de saturation rendent les aplats
  lisibles. Sur un écran classique, mettez 100 %, 100 % et 0.
- **Flash anti-rémanence** : un bref écran blanc (ou noir, au choix) tous les N écrans (0 = jamais) ;
  « Rafraîchir » dans le menu le déclenche à la demande. Le noir nettoie mieux la rémanence, le
  blanc est plus doux.
- **Paysage : 2 cases côte à côte**, avec l'appairage intelligent : une case large reste seule
  plutôt que d'être affichée deux fois plus petite.
- **Page entière avant ses cases**.

## Langue

L'interface suit la langue du téléphone : français si le téléphone est en français, anglais
sinon. Réglages › Lecture › Langue force l'une ou l'autre. Les textes sont dans
`lib/l10n/app_fr.arb` et `lib/l10n/app_en.arb` ; les classes Dart en sont générées par
`flutter pub get` (`flutter gen-l10n`). Pour ajouter une langue, copiez `app_en.arb` en
`app_<code>.arb`, traduisez-le, et ajoutez le choix au réglage Langue.

## Détection des cases (`lib/panels/panel_detector.dart`)

Le détecteur est en Dart pur et tourne dans un isolate, sur une copie de la page réduite à 800 px
de grand côté :

1. La couleur de gouttière est la couleur dominante du pourtour de la page, ce qui gère le papier
   jauni et le fond noir.
2. Les pixels loin de cette couleur forment le masque de « contenu ».
3. Un remplissage part des bords. Tout ce qu'il n'atteint pas est dans une case, ce qui bouche les
   ciels blancs des cases encadrées.
4. Les composantes connexes de ce masque sont les cases candidates.
5. Chaque candidate est redécoupée par coupes X/Y. Une bulle à cheval sur une gouttière soude deux
   cases, mais laisse une bande peu remplie où l'on coupe.
6. Les cases jointives sans gouttière sont séparées sur leur filet noir commun.
7. Pour les cases sans cadre, les morceaux proches (texte et dessin) sont regroupés.
8. Les petits morceaux sont rattachés à la case voisine et les chevauchements fusionnés. L'ordre de
   lecture s'obtient par coupes récursives : bandes, puis colonnes, inversées en manga.
9. Chaque pixel est attribué à une case. Dans le cadre d'une case, les pixels des autres cases
   (plus 1 px) forment un masque, peint à l'affichage dans la couleur de la gouttière.

Les cases sont recalculées à chaque chargement de page (quelques dizaines de millisecondes, dans un
isolate). Seules les pages forcées « en entier » sont mémorisées.
`flutter test` lance le détecteur sur des planches synthétiques. Les attendus viennent de
l'implémentation Kotlin du même algorithme, testée par ailleurs sur 14 planches réelles et
synthétiques.

Limites connues :

- une gouttière oblique donne un cadre rectangulaire : le morceau de la case voisine y est masqué,
  mais le cadre est plus large que la case ;
- les doubles pages et les dessins pleine page sont affichés en entier ;
- des cases qui se chevauchent sans gouttière nette peuvent être fusionnées.

## Formats

| Format | Lecture |
|---|---|
| PDF | `pdfx` (PdfRenderer sur Android, PDFKit sur iOS) ; pas de PDF à mot de passe |
| CBZ / ZIP / EPUB d'images | lecteur ZIP intégré (stocké et deflate, ZIP64) ; pages triées par nom, en tri naturel (2 < 10) |
| CBR / RAR (RAR4 et RAR5) | plugin local `packages/cbr` : junrar 8 sur Android, UnrarKit sur iOS. L'archive est extraite une fois dans le cache à la première ouverture ; pas de RAR chiffré |
| dossier d'images | sous-dossiers compris |
| CB7 (7-Zip) | non pris en charge : recompressez en CBZ |

Le format est reconnu par le contenu du fichier, pas par son extension.

Si le plugin CBR pose problème à la compilation (UnrarKit sur un Xcode récent, par exemple),
retirez `cbr:` de `pubspec.yaml` et la classe `RarBook` de `lib/book/book.dart`. Le reste de
l'appli fonctionne sans.

## Différences entre Android et iOS

- Les touches de volume ne tournent les pages que sur Android : iOS ne transmet pas ces touches
  aux applis.
- Les deux systèmes acceptent la rotation et le paysage 2 par 2, et l'orientation peut être fixée
  dans les réglages.

## Arborescence

```
lib/
  main.dart               thème e-ink, langue, démarrage
  l10n/                   textes de l'interface (anglais, français)
  app/                    réglages, bibliothèque (import, liste, suppression), widgets
  book/                   sources de pages : PDF, ZIP, RAR, images ; lecteur ZIP ; tri naturel
  panels/                 détection des cases, découpage en écrans (1 ou 2 cases)
  reader/                 traitement de page (isolate), cache des pages, écran de lecture
  screens/                accueil, réglages
packages/cbr/             plugin d'extraction RAR (Java + Swift)
test/                     tests unitaires (flutter test)
tool/setup.dart           ajustement des dossiers android/ et ios/ générés
tool/icone/               générateur d'icônes et SVG de référence
```

## Licence

[MIT](LICENSE). Le plugin RAR s'appuie sur junrar (Android) et UnrarKit (iOS), qui contiennent du
code sous licence UnRAR : elle autorise l'extraction d'archives RAR, mais pas l'usage de ce code
pour refaire un compresseur RAR.
