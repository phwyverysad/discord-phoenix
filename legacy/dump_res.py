import struct, sys

def u16(b,o): return struct.unpack_from('<H',b,o)[0]
def u32(b,o): return struct.unpack_from('<I',b,o)[0]

path = sys.argv[1]
d = open(path,'rb').read()
pe = u32(d,0x3C); coff = pe+4
nsec = u16(d,coff+2); optsize = u16(d,coff+16); opt = coff+20
magic = u16(d,opt); dd = opt + (96 if magic==0x10B else 112)
res_rva = u32(d,dd+16); res_size = u32(d,dd+20)
print('magic',hex(magic),'nsec',nsec,'optsize',optsize,'res_rva',hex(res_rva),'res_size',res_size)
secs=[]
so = opt+optsize
for i in range(nsec):
    o=so+i*40
    vs=u32(d,o+8); va=u32(d,o+12); rs=u32(d,o+16); ptr=u32(d,o+20)
    name=d[o:o+8].rstrip(b'\0').decode('latin1')
    secs.append((va,vs,rs,ptr))
    print('sec',name,hex(va),hex(vs),hex(rs),hex(ptr))
def r2o(rva):
    for va,vs,rs,ptr in secs:
        if va <= rva < va+max(vs,rs): return ptr+(rva-va)
    return None
base = r2o(res_rva)
print('res_off',hex(base) if base else None)
if base is None: sys.exit()

def walk(off, depth, pathprefix=''):
    o = base+off
    named=u16(d,o+12); ids=u16(d,o+14)
    print('  '*depth, 'dir entries', named, ids)
    for i in range(named+ids):
        e=o+16+i*8
        name=u32(d,e); off2=u32(d,e+4)
        print('  '*depth, 'entry', hex(name), 'off2', hex(off2), 'diron' if off2 & 0x80000000 else 'leaf')
        if off2 & 0x80000000:
            walk(off2 & 0x7FFFFFFF, depth+1, pathprefix)
        else:
            leaf=base+off2
            rva=u32(d,leaf); size=u32(d,leaf+4)
            fo=r2o(rva)
            head = d[fo:fo+16] if fo is not None else b''
            print('  '*depth, '  leaf rva', hex(rva), 'size', size, 'fileoff', fo, 'head', head[:8].hex())
walk(0,0)
