import struct, sys, zlib, colorsys

PNG_SIG = b'\x89PNG\r\n\x1a\n'

def u16(b,o): return struct.unpack_from('<H',b,o)[0]
def u32(b,o): return struct.unpack_from('<I',b,o)[0]

def parse_sections(d):
    pe=u32(d,0x3C); coff=pe+4; nsec=u16(d,coff+2); optsize=u16(d,coff+16); opt=coff+20
    magic=u16(d,opt); dd=opt+(96 if magic==0x10B else 112)
    res_rva=u32(d,dd+16)
    secs=[]; so=opt+optsize
    for i in range(nsec):
        o=so+i*40
        vs=u32(d,o+8); va=u32(d,o+12); rs=u32(d,o+16); ptr=u32(d,o+20)
        secs.append((va,vs,rs,ptr))
    return res_rva,secs

def r2o(secs,rva):
    for va,vs,rs,ptr in secs:
        if va <= rva < va+max(vs,rs): return ptr+(rva-va)
    return None

def walk(d,base,off,path,out):
    o=base+off; named=u16(d,o+12); ids=u16(d,o+14)
    for i in range(named+ids):
        e=o+16+i*8; name=u32(d,e); off2=u32(d,e+4)
        nm = name & 0x7FFFFFFF if not (name & 0x80000000) else name
        if off2 & 0x80000000:
            walk(d,base,off2 & 0x7FFFFFFF,path+[name],out)
        else:
            leaf=base+off2; rva=u32(d,leaf); size=u32(d,leaf+4)
            out.append({'path':path+[name],'leaf':leaf,'rva':rva,'size':size})
    return out

def decode_png(b):
    if b[:8]!=PNG_SIG: return None
    pos=8; idat=b''; w=h=ct=bd=None
    while pos+8<=len(b):
        ln=struct.unpack('>I',b[pos:pos+4])[0]; typ=b[pos+4:pos+8]; data=b[pos+8:pos+8+ln]; pos+=12+ln
        if typ==b'IHDR': w,h,bd,ct,_,_,_=struct.unpack('>IIBBBBB',data)
        elif typ==b'IDAT': idat+=data
        elif typ==b'IEND': break
    if ct!=6 or bd!=8: return None
    raw=zlib.decompress(idat); bpp=4; stride=w*4
    out=bytearray(w*h*4); prev=bytearray(stride); p=0
    for y in range(h):
        f=raw[p]; p+=1; row=bytearray(raw[p:p+stride]); p+=stride
        if f==1:
            for i in range(bpp,stride): row[i]=(row[i]+row[i-bpp])&255
        elif f==2:
            for i in range(stride): row[i]=(row[i]+prev[i])&255
        elif f==3:
            for i in range(stride):
                a=row[i-bpp] if i>=bpp else 0
                row[i]=(row[i]+((a+prev[i])>>1))&255
        elif f==4:
            for i in range(stride):
                a=row[i-bpp] if i>=bpp else 0
                b_=prev[i]; c=prev[i-bpp] if i>=bpp else 0
                pp=a+b_-c; pa=abs(pp-a); pb=abs(pp-b_); pc=abs(pp-c)
                pr=a if (pa<=pb and pa<=pc) else (b_ if pb<=pc else c)
                row[i]=(row[i]+pr)&255
        out[y*stride:(y+1)*stride]=row; prev=row
    return w,h,out

def paeth(a,b,c):
    p=a+b-c; pa=abs(p-a); pb=abs(p-b); pc=abs(p-c)
    return a if (pa<=pb and pa<=pc) else (b if pb<=pc else c)

def encode_png(w,h,pix,level=9):
    raw=bytearray(); prev=bytearray(w*4)
    for y in range(h):
        row=pix[y*w*4:(y+1)*w*4]
        cands=[]
        for f in (0,1,2,4):
            out=bytearray(len(row))
            for i in range(len(row)):
                a=row[i-4] if i>=4 else 0
                b_=prev[i]; c=prev[i-4] if i>=4 else 0
                if f==0: v=row[i]
                elif f==1: v=(row[i]-a)&255
                elif f==2: v=(row[i]-b_)&255
                else: v=(row[i]-paeth(a,b_,c))&255
                out[i]=v
            score=sum(min(v,256-v) for v in out)
            cands.append((score,f,out))
        _,f,out=min(cands,key=lambda t:t[0])
        raw.append(f); raw.extend(out); prev=row
    comp=zlib.compress(bytes(raw),level)
    def chunk(t,data):
        return struct.pack('>I',len(data))+t+data+struct.pack('>I',zlib.crc32(t+data)&0xffffffff)
    return PNG_SIG+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+chunk(b'IDAT',comp)+chunk(b'IEND',b'')

def shift_pixels(pix, shift):
    for o in range(0,len(pix),4):
        r,g,b,a=pix[o],pix[o+1],pix[o+2],pix[o+3]
        if a==0: continue
        hh,s,v=colorsys.rgb_to_hsv(r/255.0,g/255.0,b/255.0)
        if s<0.05 or v<0.05 or v>0.98: continue
        rr,gg,bb=colorsys.hsv_to_rgb((hh+shift)%1.0,s,v)
        pix[o]=int(rr*255); pix[o+1]=int(gg*255); pix[o+2]=int(bb*255)

def main():
    path=sys.argv[1]; shift=float(sys.argv[2])
    d=bytearray(open(path,'rb').read())
    res_rva,secs=parse_sections(d); base=r2o(secs,res_rva)
    entries=walk(d,base,0,[],[])
    icons=[e for e in entries if e['path'][0]==3]
    groups=[e for e in entries if e['path'][0]==14]
    patched={}
    for e in icons:
        iid=e['path'][1]
        off=r2o(secs,e['rva'])
        if off is None: continue
        dec=decode_png(bytes(d[off:off+e['size']]))
        if not dec: continue
        w,h,pix=dec
        shift_pixels(pix,shift)
        new=encode_png(w,h,pix)
        if len(new)<=e['size']:
            d[off:off+e['size']]=new+b'\x00'*(e['size']-len(new))
            struct.pack_into('<I',d,e['leaf']+4,len(new))
            patched[iid]=len(new)
            print(f'patched id={iid} {w}x{h} {e["size"]} -> {len(new)}')
        else:
            print(f'skip id={iid} {w}x{h} {e["size"]} -> {len(new)} (too big)')
    for g in groups:
        off=r2o(secs,g['rva'])
        if off is None: continue
        data=bytearray(d[off:off+g['size']])
        if len(data)<6: continue
        count=struct.unpack_from('<H',data,4)[0]
        for i in range(count):
            eo=6+i*14
            if eo+14>len(data): break
            nid=struct.unpack_from('<H',data,eo+12)[0]
            if nid in patched:
                struct.pack_into('<I',data,eo+8,patched[nid])
        d[off:off+g['size']]=data
    open(path,'wb').write(d)
    print('done',len(patched))

if __name__ == '__main__':
    main()
