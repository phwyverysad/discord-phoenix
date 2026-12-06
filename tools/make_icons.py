import os, sys, base64, colorsys, importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, 'legacy'))

spec = importlib.util.spec_from_file_location('rp', os.path.join(ROOT, 'legacy', 'recolor_png2.py'))
rp = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rp)

VARIANTS = [
    ('phoenix',   'FF7A00'),
    ('titan',     'FF0000'),
    ('hydra',     '800000'),
    ('valkyrie',  'FFFF00'),
    ('atlas',     '0000FF'),
    ('griffin',   '808000'),
    ('orion',     '000080'),
    ('kraken',    '008080'),
    ('genesis',   '00FF00'),
    ('cerberus',  '008000'),
    ('helios',    '00FFFF'),
    ('chronos',   '800080'),
]

def hex_to_rgb(h):
    return int(h[0:2],16)/255.0, int(h[2:4],16)/255.0, int(h[4:6],16)/255.0

def recolor(pix, hexcol):
    tr, tg, tb = hex_to_rgb(hexcol)
    th, ts, tv = colorsys.rgb_to_hsv(tr, tg, tb)
    # find base max V among colored pixels
    maxv = 0.0
    for o in range(0, len(pix), 4):
        r,g,b,a = pix[o],pix[o+1],pix[o+2],pix[o+3]
        if a == 0: continue
        h,s,v = colorsys.rgb_to_hsv(r/255.0,g/255.0,b/255.0)
        if s >= 0.2 and v > maxv: maxv = v
    if maxv <= 0: maxv = 1.0
    for o in range(0, len(pix), 4):
        r,g,b,a = pix[o],pix[o+1],pix[o+2],pix[o+3]
        if a == 0: continue
        h,s,v = colorsys.rgb_to_hsv(r/255.0,g/255.0,b/255.0)
        if s < 0.12 or v < 0.04:
            continue  # white logo / dark outline stays
        nv = max(0.0, min(1.0, tv * (v / maxv)))
        rr,gg,bb = colorsys.hsv_to_rgb(th, max(0.0, min(1.0, ts)), nv)
        pix[o] = int(rr*255); pix[o+1] = int(gg*255); pix[o+2] = int(bb*255)

def main():
    base = os.path.join(ROOT, 'assets', 'base-icon.png')
    with open(base,'rb') as f:
        b = f.read()
    dec = rp.decode_png(b)
    if not dec:
        raise SystemExit('base icon is not RGBA PNG')
    w,h,pix = dec
    print('base', w, h)
    outdir = os.path.join(ROOT, 'assets', 'icons')
    os.makedirs(outdir, exist_ok=True)
    for slug, hexcol in VARIANTS:
        copy = bytearray(pix)
        recolor(copy, hexcol)
        png = rp.encode_png(w, h, copy)
        path = os.path.join(outdir, slug + '.png')
        with open(path,'wb') as f:
            f.write(png)
        b64 = base64.b64encode(png).decode('ascii')
        print(f'{slug:9s} {hexcol} {len(png):5d} bytes  b64 {len(b64)}')

if __name__ == '__main__':
    main()
