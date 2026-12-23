#!/usr/bin/env python3
"""Lay the frames tools/shot.c saved out as one picture.

    sheet.py outfile.png cols scale frame.ppm ...
"""
import sys
from PIL import Image, ImageDraw
out, cols, scale = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
ims = []
for f in sys.argv[4:]:
    im = Image.open(f); im = im.resize((int(im.width * scale), int(im.height * scale)), Image.NEAREST if scale >= 1 else Image.BOX)
    ImageDraw.Draw(im).text((4, 2), f[-9:-4], fill=(255, 255, 0)); ims.append(im)
w, h = ims[0].size
S = Image.new('RGB', (w * cols, h * -(-len(ims) // cols)))
for i, im in enumerate(ims): S.paste(im, (i % cols * w, i // cols * h))
S.save(out)
