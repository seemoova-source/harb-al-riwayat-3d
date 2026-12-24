#!/usr/bin/env python3
"""Slice a sprite sheet grid into normalised animation frames.

Usage: slice_sheet.py SHEET OUTDIR COLS ROWS TARGET_H PREFIX [--names a,b,c]
Each cell is cropped to its alpha bounding box, scaled so the tallest content is
TARGET_H px, and centred horizontally on a shared canvas.
"""
import sys, os
from PIL import Image

def main():
    sheet, outdir, cols, rows, target_h, prefix = sys.argv[1:7]
    cols, rows, target_h = int(cols), int(rows), int(target_h)
    im = Image.open(sheet).convert('RGBA')
    w, h = im.size
    cells = []
    for r in range(rows):
        for c in range(cols):
            cell = im.crop((round(c*w/cols), round(r*h/rows), round((c+1)*w/cols), round((r+1)*h/rows)))
            bb = cell.getbbox()
            if bb is None:
                cells.append(None)
                continue
            cells.append(cell.crop(bb))
    kept = [c for c in cells if c]
    scale = [target_h / c.height for c in kept]
    widths = [int(c.width * s) for c, s in zip(kept, scale)]
    canvas_w = max(widths)
    os.makedirs(outdir, exist_ok=True)
    idx = 0
    for i, c in enumerate(cells):
        if c is None:
            continue
        s = target_h / c.height
        c2 = c.resize((max(1, int(c.width*s)), target_h), Image.LANCZOS)
        out = Image.new('RGBA', (canvas_w, target_h), (0, 0, 0, 0))
        out.alpha_composite(c2, ((canvas_w - c2.width)//2, 0))
        path = os.path.join(outdir, f"{prefix}{idx:02d}.png")
        out.save(path)
        print(path, out.size)
        idx += 1

if __name__ == '__main__':
    main()
