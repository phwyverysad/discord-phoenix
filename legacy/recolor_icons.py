import struct, sys, colorsys

def u16(b, o): return struct.unpack_from('<H', b, o)[0]
def u32(b, o): return struct.unpack_from('<I', b, o)[0]

def rva_to_off(sections, rva):
    for va, vs, rs, ptr in sections:
        if va <= rva < va + max(vs, rs):
            return ptr + (rva - va)
    return None

def parse(path):
    data = bytearray(open(path, 'rb').read())
    pe = u32(data, 0x3C)
    coff = pe + 4
    nsec = u16(data, coff + 2)
    optsize = u16(data, coff + 16)
    opt = coff + 20
    magic = u16(data, opt)
    dd = opt + (96 if magic == 0x10B else 112)
    res_rva = u32(data, dd + 2 * 8)
    res_size = u32(data, dd + 2 * 8 + 4)
    secs = []
    sec_off = opt + optsize
    for i in range(nsec):
        o = sec_off + i * 40
        vs = u32(data, o + 8); va = u32(data, o + 12)
        rs = u32(data, o + 16); ptr = u32(data, o + 20)
        secs.append((va, vs, rs, ptr))
    res_off = rva_to_off(secs, res_rva)
    return data, res_off, secs

def hue_shift_pixel(b, g, r, shift):
    h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
    if s < 0.05 or v < 0.05 or v > 0.98:
        return b, g, r
    h = (h + shift) % 1.0
    rr, gg, bb = colorsys.hsv_to_rgb(h, s, v)
    return int(bb * 255), int(gg * 255), int(rr * 255)

def recolor_dib(buf, shift):
    if len(buf) < 40:
        return 0
    hdrsize = u32(buf, 0)
    w = struct.unpack_from('<i', buf, 4)[0]
    h = struct.unpack_from('<i', buf, 8)[0]
    bpp = u16(buf, 14)
    if bpp != 32 or w <= 0 or h <= 0:
        return 0
    pixels = w * (h // 2)
    poff = hdrsize
    if poff + pixels * 4 > len(buf):
        return 0
    for i in range(pixels):
        o = poff + i * 4
        b, g, r, a = buf[o], buf[o+1], buf[o+2], buf[o+3]
        if a == 0:
            continue
        nb, ng, nr = hue_shift_pixel(b, g, r, shift)
        buf[o], buf[o+1], buf[o+2] = nb, ng, nr
    return pixels

def walk(data, res_off, base, off, shift, depth=0, out=None):
    if out is None: out = []
    o = base + off
    named = u16(data, o + 12)
    ids = u16(data, o + 14)
    for i in range(named + ids):
        e = o + 16 + i * 8
        name = u32(data, e)
        off2 = u32(data, e + 4)
        if depth == 0:
            walk(data, res_off, base, off2 & 0x7FFFFFFF, shift, depth + 1, out)
        elif depth == 1:
            if name == 3:  # RT_ICON
                walk(data, res_off, base, off2 & 0x7FFFFFFF, shift, depth + 1, out)
            # skip other resource types
        elif depth == 2:
            if not (off2 & 0x80000000):
                leaf = base + off2
                rva = u32(data, leaf); size = u32(data, leaf + 4)
                out.append((rva, size))
    return out

def main():
    path = sys.argv[1]
    shift = float(sys.argv[2])
    data, res_off, secs = parse(path)
    leaves = walk(data, res_off, res_off, 0, shift)
    total = 0
    for rva, size in leaves:
        off = rva_to_off(secs, rva)
        if off is None: continue
        buf = bytearray(data[off:off+size])
        if buf[:8] == b'\x89PNG\r\n\x1a\n':
            continue
        n = recolor_dib(buf, shift)
        if n:
            data[off:off+size] = buf
            total += n
            print(f'icon rva={rva} size={size} pixels={n}')
    open(path, 'wb').write(data)
    print('total pixels', total)

main()
