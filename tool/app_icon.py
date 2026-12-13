#!/usr/bin/env python3
# App-Icon-Generator fuer "Commit & Co." (PROF-01 / P3).
#
# WARUM DIESES SKRIPT:
#   Statt eines zusaetzlichen Runtime-/Dev-Pakets (flutter_launcher_icons)
#   erzeugen wir die mipmap-PNGs direkt. Das Motiv ist DASSELBE wie in
#   lib/render/splash.dart (class MarkenMotiv): eine Git-Gabelung, die zu
#   einem aufsteigenden Balken wird. Geometrie und Farben sind 1:1 aus dem
#   CustomPainter uebernommen, nur ohne Animation, auf quadratischer Flaeche.
#
# FARBEN (identisch zu lib/render/marke.dart):
#   Hintergrund #12141A, Gabelung #6FC3FF, Balken #7EE787.
import os
from PIL import Image, ImageDraw

BG = (0x12, 0x14, 0x1A, 255)      # Marke.hintergrund
BLAU = (0x6F, 0xC3, 0xFF, 255)    # Marke.blau / motivGabelung
GRUEN = (0x7E, 0xE7, 0x87, 255)   # Marke.gruen / motivBalken

# Zielgroessen je Dichte (Android mipmap).
DICHTEN = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

# Supersampling fuer weiche Kanten (auf 8x zeichnen, dann runterskalieren).
SS = 8


def motiv(size):
    """Zeichnet das Markenmotiv auf eine Kantenlaenge `size` (mit SS)."""
    n = size * SS
    img = Image.new("RGBA", (n, n), BG)
    d = ImageDraw.Draw(img)
    w = h = float(n)

    # Strichbreite wie im Painter: 7.5% der Breite, runde Enden.
    lw = w * 0.075
    r = lw / 2.0

    def linie(x1, y1, x2, y2):
        d.line([(x1, y1), (x2, y2)], fill=BLAU, width=int(round(lw)))
        # runde Kappen
        for (cx, cy) in ((x1, y1), (x2, y2)):
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=BLAU)

    # Hauptlinie ("main branch") senkrecht links.
    x0 = w * 0.28
    linie(x0, h * 0.16, x0, h * 0.84)

    # Abzweigender Branch: quadratische Kurve nach rechts oben (Gabelung).
    # PIL hat keine Bezier; wir approximieren den Pfad mit vielen Segmenten.
    p0 = (x0, h * 0.60)
    p1 = (w * 0.62, h * 0.60)   # Kontrollpunkt
    p2 = (w * 0.68, h * 0.36)
    seg = 64
    pts = []
    for i in range(seg + 1):
        t = i / seg
        mt = 1 - t
        bx = mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0]
        by = mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1]
        pts.append((bx, by))
    for i in range(len(pts) - 1):
        linie(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1])

    # Die "Commits": gefuellte Punkte (Radius 8.5% der Breite).
    pr = w * 0.085

    def punkt(cx, cy):
        d.ellipse([cx - pr, cy - pr, cx + pr, cy + pr], fill=BLAU)

    punkt(x0, h * 0.20)
    punkt(x0, h * 0.80)
    punkt(w * 0.72, h * 0.32)

    # Aufsteigender Balken (Wachstum) rechts unten. Drei Balken, deren
    # x-Position im Original durch canvas.translate verschoben wird —
    # hier direkt nebeneinander gerechnet (bw * 1.4 Abstand).
    bw = w * 0.09
    for i in range(3):
        bh = h * (0.14 + i * 0.11)
        x = w * 0.80 + i * (bw * 1.4)
        top = h * 0.84 - bh
        rad = bw * 0.35
        d.rounded_rectangle(
            [x, top, x + bw, h * 0.84], radius=rad, fill=GRUEN
        )

    # Auf Zielgroesse herunterskalieren (Antialiasing).
    return img.resize((size, size), Image.LANCZOS)


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for dichte, size in DICHTEN.items():
        ziel_dir = os.path.join(
            root, "android", "app", "src", "main", "res",
            "mipmap-%s" % dichte,  # dichte traegt bereits das "dpi" (mdpi...)
        )
        os.makedirs(ziel_dir, exist_ok=True)
        bild = motiv(size).convert("RGBA")
        pfad = os.path.join(ziel_dir, "ic_launcher.png")
        bild.save(pfad, "PNG")
        print("geschrieben: %s (%dx%d)" % (pfad, size, size))


if __name__ == "__main__":
    main()
