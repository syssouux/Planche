"""Icône de Planche : une planche de BD dont la case en cours de lecture ressort.

Génère le SVG maître (grille 108 × 108 des icônes adaptatives Android) et, avec
rsvg-convert, toutes les tailles Android (adaptative + monochrome) et iOS.
Usage, depuis la racine du projet :  python3 tool/icone/icone.py
"""
import json
import os
import subprocess
import sys

FOND = "#24406A"      # bleu encre
PAGE = "#FFFFFF"
TRAIT = "#16263B"     # contours
CASE = "#D9E2EC"      # cases au repos
ACCENT = "#FFB400"    # case en cours
CIEL = "#FFE7A3"

CASES = [(38, 31, 52.9, 44.9), (55.1, 31, 70, 44.9), (38, 63.1, 50, 77), (52.2, 63.1, 70, 77)]
ACTIVE = (33.6, 45.2, 40.8, 17.6)
BULLE = ('M37.4 52.6 C37.4 49.6 41.2 48.2 45.4 48.2 C49.6 48.2 53.4 49.6 53.4 52.6 '
         'C53.4 55.6 49.6 57.0 45.4 57.0 C44.4 57.0 43.4 56.9 42.5 56.7 L39.6 59.6 L40.3 56.0 '
         'C38.4 55.2 37.4 54.0 37.4 52.6 Z')


def svg(mode="full", zoom=1.0):
    """mode : full (fond + motif), fg (motif seul, adaptatif), mono (silhouette monochrome)."""
    if mode == "mono":
        body = mono_body(zoom)
    else:
        parts = []
        if mode == "full":
            parts.append(f'<rect width="108" height="108" fill="{FOND}"/>')
        parts.append(f'<g transform="translate(54 54) scale({zoom}) translate(-54 -54)">')
        # page et son ombre
        parts.append('<rect x="36.6" y="30.2" width="38" height="52" rx="2.2" fill="#000" opacity="0.28"/>')
        parts.append(f'<rect x="35" y="28" width="38" height="52" rx="2.2" fill="{PAGE}"/>')
        # cases au repos
        for (x0, y0, x1, y1) in CASES:
            parts.append(f'<rect x="{x0}" y="{y0}" width="{x1 - x0:.2f}" height="{y1 - y0:.2f}" rx="0.8" '
                         f'fill="{CASE}" stroke="{TRAIT}" stroke-width="1.1"/>')
        # case du milieu, agrandie : la case en cours de lecture
        x0, y0, w, h = ACTIVE
        parts.append(f'<rect x="{x0 + 1.3}" y="{y0 + 1.7}" width="{w}" height="{h}" rx="1.2" fill="#000" opacity="0.30"/>')
        parts.append(f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="1.2" fill="{ACCENT}" '
                     f'stroke="{TRAIT}" stroke-width="2"/>')
        # collines et soleil à droite
        parts.append(f'<path d="M58.5 61.8 L63.6 54.6 L66.4 57.8 L69.2 53.4 L73.4 61.8 Z" fill="{TRAIT}" opacity="0.88"/>')
        parts.append(f'<circle cx="66.8" cy="50.2" r="2.3" fill="{CIEL}" stroke="{TRAIT}" stroke-width="0.7"/>')
        # bulle avec deux lignes de texte
        parts.append(f'<path d="{BULLE}" fill="#FFFFFF" stroke="{TRAIT}" stroke-width="0.9"/>')
        parts.append(f'<rect x="40.6" y="51.3" width="9.6" height="1.1" rx="0.5" fill="{TRAIT}"/>')
        parts.append(f'<rect x="41.6" y="53.6" width="7.6" height="1.1" rx="0.5" fill="{TRAIT}"/>')
        parts.append('</g>')
        body = "".join(parts)
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="108" height="108">{body}</svg>'


def mono_body(zoom):
    """Silhouette pour les icônes à thème (Android 13+) : seul l'alpha compte."""
    s = [f'<defs><mask id="m"><rect width="108" height="108" fill="#fff"/><path d="{BULLE}" fill="#000"/></mask></defs>',
         f'<g transform="translate(54 54) scale({zoom}) translate(-54 -54)" fill="none" stroke="#000">',
         '<rect x="35" y="28" width="38" height="52" rx="2.2" stroke-width="1.8"/>']
    for (x0, y0, x1, y1) in CASES:
        s.append(f'<rect x="{x0}" y="{y0}" width="{x1 - x0:.2f}" height="{y1 - y0:.2f}" rx="0.8" stroke-width="1.4"/>')
    x0, y0, w, h = ACTIVE
    s.append(f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="1.2" fill="#000" stroke="none" mask="url(#m)"/>')
    s.append('</g>')
    return "".join(s)


def render(svg_text, size, out):
    os.makedirs(os.path.dirname(out), exist_ok=True)
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", out],
                   input=svg_text.encode(), check=True)


def main(root="."):
    here = os.path.join(root, "tool", "icone")
    full_ios = svg("full", zoom=1.32)           # iOS et anciennes icônes : motif agrandi
    open(os.path.join(here, "planche.svg"), "w").write(full_ios)
    res = os.path.join(root, "android", "app", "src", "main", "res")
    if os.path.isdir(res):
        for d, k in [("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)]:
            m = os.path.join(res, f"mipmap-{d}")
            render(svg("fg", zoom=1.04), int(108 * k), os.path.join(m, "ic_launcher_foreground.png"))
            render(svg("mono", zoom=1.04), int(108 * k), os.path.join(m, "ic_launcher_monochrome.png"))
            render(full_ios, int(48 * k), os.path.join(m, "ic_launcher.png"))
        os.makedirs(os.path.join(res, "mipmap-anydpi-v26"), exist_ok=True)
        open(os.path.join(res, "mipmap-anydpi-v26", "ic_launcher.xml"), "w").write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@color/ic_launcher_background" />\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
            '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />\n'
            '</adaptive-icon>\n')
        open(os.path.join(res, "values", "ic_launcher_background.xml"), "w").write(
            '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
            f'    <color name="ic_launcher_background">{FOND}</color>\n</resources>\n')
        print("Android : icône adaptative + monochrome + anciennes tailles")
    ios = os.path.join(root, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
    if os.path.isdir(ios):
        contents = json.load(open(os.path.join(ios, "Contents.json")))
        done = set()
        for im in contents["images"]:
            f = im.get("filename")
            if not f or f in done:
                continue
            px = round(float(im["size"].split("x")[0]) * int(im["scale"][0]))
            render(full_ios, px, os.path.join(ios, f))
            done.add(f)
        # iOS refuse la transparence : aplatit sur le fond
        for f in done:
            p = os.path.join(ios, f)
            subprocess.run(["convert", p, "-background", FOND, "-alpha", "remove", "-alpha", "off", "PNG24:" + p], check=True)
        print(f"iOS : {len(done)} tailles")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
