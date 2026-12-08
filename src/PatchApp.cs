using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Text;

public static class PhoenixPatcher
{
    const string OldAumid = "com.discord.libdiscord";

    private class Section
    {
        public uint Va, VSize, RawSize, RawPtr;
    }

    private class Entry
    {
        public uint Id;
        public uint Type;
        public int LeafOff;
        public int DataOff;
        public int Size;
        public bool IsGroup;
    }

    public static string Patch(string path, string hex, string newAumid)
    {
        return Patch(path, hex, newAumid, null);
    }

    public static string Patch(string path, string hex, string newAumid, string oldAumid)
    {
        byte[] data = File.ReadAllBytes(path);
        string result = PatchData(data, hex, newAumid, oldAumid);
        File.WriteAllBytes(path, data);
        return result;
    }

    public static string PatchCopy(string source, string dest, string hex, string newAumid, string oldAumid)
    {
        byte[] data = File.ReadAllBytes(source);
        string result = PatchData(data, hex, newAumid, oldAumid);
        File.WriteAllBytes(dest, data);
        return result;
    }

    public static string PatchGate(string path)
    {
        byte[] data = File.ReadAllBytes(path);
        string result = ApplyGate(data, ParseSections(data));
        File.WriteAllBytes(path, data);
        return result;
    }

    const uint GateRva = 0x737CD8D;
    const uint EnforcedRva = 0x471029;
    const uint ExpiryStateRva = 0x3BABE6;
    const uint ExpiryTailRva = 0x3BABE8;
    const uint KrispHostRva = 0xE5D281B;

    private static string ApplyGate(byte[] data, List<Section> secs)
    {
        int gate = RvaToOff(secs, GateRva);
        int enf = RvaToOff(secs, EnforcedRva);
        int st = RvaToOff(secs, ExpiryStateRva);
        int tl = RvaToOff(secs, ExpiryTailRva);
        if (gate < 0 || enf < 0 || st < 0 || tl < 0) return " gate=skip";
        int done = 0;
        if (data[gate] == 0xB0 && data[gate + 1] == 0x02 && data[gate + 2] == 0xC3) done |= 1;
        else if (data[gate] == 0x55 && data[gate + 1] == 0x56 && data[gate + 2] == 0x57)
        {
            data[gate] = 0xB0; data[gate + 1] = 0x02; data[gate + 2] = 0xC3; done |= 1;
        }
        if (data[enf] == 0x31 && data[enf + 1] == 0xC0 && data[enf + 2] == 0xC3) done |= 2;
        else if (data[enf] == 0x48 && data[enf + 1] == 0x83 && data[enf + 2] == 0xEC)
        {
            data[enf] = 0x31; data[enf + 1] = 0xC0; data[enf + 2] = 0xC3; done |= 2;
        }
        bool exp = data[st] == 0x89 && data[st + 1] == 0x01 && data[st + 2] == 0x48 && data[st + 3] == 0x89 && data[st + 4] == 0xC8 && data[st + 5] == 0xC3;
        if (!exp && data[tl] == 0x89 && data[tl + 1] == 0x01 && data[tl + 2] == 0x48 && data[tl + 3] == 0x89 && data[tl + 4] == 0xC8 && data[tl + 5] == 0xC3)
        {
            Array.Copy(data, tl, data, st, 6);
            exp = true;
        }
        if (exp) done |= 4;
        int krisp = ApplyKrisp(data, secs);
        return " gate=" + done + " krisp=" + krisp;
    }

    private static int ApplyKrisp(byte[] data, List<Section> secs)
    {
        int off = RvaToOff(secs, KrispHostRva);
        if (off < 0 || off + 9 > data.Length) return 0;
        if (data[off] == 0xC6 && data[off + 1] == 0x01 && data[off + 2] == 0x02 &&
            data[off + 3] == 0xB8 && data[off + 4] == 0x02 && data[off + 5] == 0x00 &&
            data[off + 6] == 0x00 && data[off + 7] == 0x00 && data[off + 8] == 0xC3) return 2;
        if (data[off] == 0x55 && data[off + 1] == 0x41 && data[off + 2] == 0x57 &&
            data[off + 3] == 0x41 && data[off + 4] == 0x56 && data[off + 5] == 0x56 &&
            data[off + 6] == 0x57 && data[off + 7] == 0x53)
        {
            byte[] patched = { 0xC6, 0x01, 0x02, 0xB8, 0x02, 0x00, 0x00, 0x00, 0xC3 };
            Array.Copy(patched, 0, data, off, 9);
            return 1;
        }
        return 0;
    }

    private static List<Section> ParseSections(byte[] data)
    {
        uint pe = BitConverter.ToUInt32(data, 0x3C);
        int coff = (int)pe + 4;
        int nsec = BitConverter.ToUInt16(data, coff + 2);
        int optsize = BitConverter.ToUInt16(data, coff + 16);
        int opt = coff + 20;
        List<Section> secs = new List<Section>();
        int so = opt + optsize;
        for (int i = 0; i < nsec; i++)
        {
            int o = so + i * 40;
            Section s = new Section();
            s.VSize = BitConverter.ToUInt32(data, o + 8);
            s.Va = BitConverter.ToUInt32(data, o + 12);
            s.RawSize = BitConverter.ToUInt32(data, o + 16);
            s.RawPtr = BitConverter.ToUInt32(data, o + 20);
            secs.Add(s);
        }
        return secs;
    }

    public static string PatchIcons(string path, string hex)
    {
        byte[] data = File.ReadAllBytes(path);
        string result = PatchIconResources(data, hex);
        File.WriteAllBytes(path, data);
        return result;
    }

    private static string PatchIconResources(byte[] data, string hex)
    {
        uint pe = BitConverter.ToUInt32(data, 0x3C);
        int coff = (int)pe + 4;
        int optsize = BitConverter.ToUInt16(data, coff + 16);
        int opt = coff + 20;
        ushort magic = BitConverter.ToUInt16(data, opt);
        int dd = opt + (magic == 0x10B ? 96 : 112);
        uint resRva = BitConverter.ToUInt32(data, dd + 16);

        List<Section> secs = ParseSections(data);
        int resOff = RvaToOff(secs, resRva);
        if (resOff < 0) return "icons=0 skipped=0";

        List<Entry> entries = new List<Entry>();
        Walk(data, resOff, 0, new List<uint>(), entries, secs);

        Dictionary<uint, int> newSizes = new Dictionary<uint, int>();
        int patchedIcons = 0;
        int skipped = 0;

        foreach (Entry e in entries)
        {
            if (e.IsGroup) continue;
            if (e.DataOff < 0 || e.Size < 8) continue;
            if (!IsPng(data, e.DataOff)) continue;
            byte[] newPng = RecolorPng(data, e.DataOff, e.Size, hex);
            if (newPng == null) { skipped++; continue; }
            if (newPng.Length <= e.Size)
            {
                Array.Clear(data, e.DataOff, e.Size);
                Array.Copy(newPng, 0, data, e.DataOff, newPng.Length);
                WriteU32(data, e.LeafOff + 4, (uint)newPng.Length);
                newSizes[e.Id] = newPng.Length;
                patchedIcons++;
            }
            else
            {
                skipped++;
            }
        }

        foreach (Entry e in entries)
        {
            if (!e.IsGroup) continue;
            if (e.DataOff < 0 || e.Size < 6) continue;
            int count = BitConverter.ToUInt16(data, e.DataOff + 4);
            for (int i = 0; i < count; i++)
            {
                int eo = e.DataOff + 6 + i * 14;
                if (eo + 14 > e.DataOff + e.Size) break;
                ushort nid = BitConverter.ToUInt16(data, eo + 12);
                int len;
                if (newSizes.TryGetValue((uint)nid, out len))
                    WriteU32(data, eo + 8, (uint)len);
            }
        }

        return string.Format("icons={0} skipped={1}", patchedIcons, skipped);
    }

    public static string ExportIcons(string path, string outFile)
    {
        byte[] data = File.ReadAllBytes(path);
        List<Section> secs = ParseSections(data);
        List<Entry> entries = CollectIconEntries(data, secs);
        int groups = 0;
        int icons = 0;
        using (FileStream fs = File.Create(outFile))
        using (BinaryWriter bw = new BinaryWriter(fs))
        {
            bw.Write(Encoding.ASCII.GetBytes("PXIC1"));
            List<Entry> groupEntries = new List<Entry>();
            foreach (Entry e in entries) if (e.Type == 14) groupEntries.Add(e);
            bw.Write(groupEntries.Count);
            foreach (Entry e in groupEntries)
            {
                bw.Write(e.Id);
                bw.Write(e.DataOff);
                bw.Write(e.Size);
                bw.Write(data, e.DataOff, e.Size);
                groups++;
            }
            List<Entry> iconEntries = new List<Entry>();
            foreach (Entry e in entries) if (e.Type == 3) iconEntries.Add(e);
            bw.Write(iconEntries.Count);
            foreach (Entry e in iconEntries)
            {
                bw.Write(e.Id);
                bw.Write(e.DataOff);
                bw.Write(e.Size);
                bw.Write(data, e.DataOff, e.Size);
                icons++;
            }
        }
        return string.Format("groups={0} icons={1}", groups, icons);
    }

    public static string ImportIcons(string path, string inFile)
    {
        if (!File.Exists(inFile)) return "no baseline";
        byte[] data = File.ReadAllBytes(path);
        List<Section> secs = ParseSections(data);
        List<Entry> entries = CollectIconEntries(data, secs);
        int restored = 0;
        int skipped = 0;
        using (FileStream fs = File.OpenRead(inFile))
        using (BinaryReader br = new BinaryReader(fs))
        {
            string magic = Encoding.ASCII.GetString(br.ReadBytes(5));
            if (magic != "PXIC1") return "bad baseline";
            int groupCount = br.ReadInt32();
            for (int i = 0; i < groupCount; i++) RestoreEntry(data, entries, br, 14, ref restored, ref skipped);
            int iconCount = br.ReadInt32();
            for (int i = 0; i < iconCount; i++) RestoreEntry(data, entries, br, 3, ref restored, ref skipped);
        }
        File.WriteAllBytes(path, data);
        return string.Format("restored={0} skipped={1}", restored, skipped);
    }

    private static void RestoreEntry(byte[] data, List<Entry> entries, BinaryReader br, uint type, ref int restored, ref int skipped)
    {
        int id = br.ReadInt32();
        int offset = br.ReadInt32();
        int size = br.ReadInt32();
        byte[] bytes = br.ReadBytes(size);
        Entry found = null;
        foreach (Entry e in entries)
        {
            if (e.Type == type && e.Id == (uint)id) { found = e; break; }
        }
        if (found != null && found.DataOff == offset && size > 0 && offset >= 0 && offset + size <= data.Length)
        {
            Array.Copy(bytes, 0, data, offset, size);
            WriteU32(data, found.LeafOff + 4, (uint)size);
            restored++;
        }
        else
        {
            skipped++;
        }
    }

    private static List<Entry> CollectIconEntries(byte[] data, List<Section> secs)
    {
        uint pe = BitConverter.ToUInt32(data, 0x3C);
        int coff = (int)pe + 4;
        int optsize = BitConverter.ToUInt16(data, coff + 16);
        int opt = coff + 20;
        ushort magic = BitConverter.ToUInt16(data, opt);
        int dd = opt + (magic == 0x10B ? 96 : 112);
        uint resRva = BitConverter.ToUInt32(data, dd + 16);
        int resOff = RvaToOff(secs, resRva);
        List<Entry> entries = new List<Entry>();
        if (resOff >= 0) Walk(data, resOff, 0, new List<uint>(), entries, secs);
        return entries;
    }

    private static string PatchData(byte[] data, string hex, string newAumid, string oldAumid)
    {
        List<Section> secs = ParseSections(data);
        string iconResult = string.IsNullOrEmpty(hex) ? "icons=0 skipped=0" : PatchIconResources(data, hex);

        int aumidCount = 0;
        string oldId = string.IsNullOrEmpty(oldAumid) ? OldAumid : oldAumid;
        if (!string.IsNullOrEmpty(newAumid) && newAumid.Length == oldId.Length)
        {
            byte[] oldB = Encoding.ASCII.GetBytes(oldId);
            byte[] newB = Encoding.ASCII.GetBytes(newAumid);
            for (int i = 0; i <= data.Length - oldB.Length; i++)
            {
                bool match = true;
                for (int j = 0; j < oldB.Length; j++)
                {
                    if (data[i + j] != oldB[j]) { match = false; break; }
                }
                if (match)
                {
                    Array.Copy(newB, 0, data, i, newB.Length);
                    aumidCount++;
                    i += oldB.Length - 1;
                }
            }
        }

        string gate = ApplyGate(data, secs);
        return string.Format("{0} aumid={1}{2}", iconResult, aumidCount, gate);
    }

    private static void WriteU32(byte[] data, int off, uint val)
    {
        data[off] = (byte)(val & 0xFF);
        data[off + 1] = (byte)((val >> 8) & 0xFF);
        data[off + 2] = (byte)((val >> 16) & 0xFF);
        data[off + 3] = (byte)((val >> 24) & 0xFF);
    }

    private static bool IsPng(byte[] data, int off)
    {
        if (off + 8 > data.Length) return false;
        return data[off] == 0x89 && data[off + 1] == 0x50 && data[off + 2] == 0x4E && data[off + 3] == 0x47;
    }

    private static int RvaToOff(List<Section> secs, uint rva)
    {
        foreach (Section s in secs)
        {
            uint size = Math.Max(s.VSize, s.RawSize);
            if (rva >= s.Va && rva < s.Va + size)
                return (int)(s.RawPtr + (rva - s.Va));
        }
        return -1;
    }

    private static void Walk(byte[] data, int baseOff, int dirOff, List<uint> path, List<Entry> entries, List<Section> secs)
    {
        int o = baseOff + dirOff;
        int named = BitConverter.ToUInt16(data, o + 12);
        int ids = BitConverter.ToUInt16(data, o + 14);
        int total = named + ids;
        for (int i = 0; i < total; i++)
        {
            int e = o + 16 + i * 8;
            uint name = BitConverter.ToUInt32(data, e);
            uint off2 = BitConverter.ToUInt32(data, e + 4);
            List<uint> np = new List<uint>(path);
            np.Add(name & 0x7FFFFFFF);
            if ((off2 & 0x80000000) != 0)
            {
                Walk(data, baseOff, (int)(off2 & 0x7FFFFFFF), np, entries, secs);
            }
            else
            {
                int leaf = baseOff + (int)off2;
                uint rva = BitConverter.ToUInt32(data, leaf);
                uint size = BitConverter.ToUInt32(data, leaf + 4);
                Entry ent = new Entry();
                ent.LeafOff = leaf;
                ent.DataOff = RvaToOff(secs, rva);
                ent.Size = (int)size;
                ent.Type = (np.Count > 0 ? np[0] : 0);
                ent.IsGroup = (np.Count > 0 && np[0] == 14);
                ent.Id = (np.Count > 1 ? np[1] : 0);
                entries.Add(ent);
            }
        }
    }

    private static byte[] RecolorPng(byte[] data, int off, int size, string hex)
    {
        try
        {
            using (MemoryStream srcMs = new MemoryStream(data, off, size, false))
            using (Bitmap raw = new Bitmap(srcMs))
            {
                int w = raw.Width, h = raw.Height;
                using (Bitmap bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb))
                {
                    using (Graphics g = Graphics.FromImage(bmp))
                    {
                        g.CompositingMode = System.Drawing.Drawing2D.CompositingMode.SourceCopy;
                        g.DrawImage(raw, 0, 0, w, h);
                    }

                    int tr = Convert.ToInt32(hex.Substring(0, 2), 16);
                    int tg = Convert.ToInt32(hex.Substring(2, 2), 16);
                    int tb = Convert.ToInt32(hex.Substring(4, 2), 16);
                    double th, ts, tv;
                    RgbToHsv(tr, tg, tb, out th, out ts, out tv);

                    double maxv = 0.0;
                    for (int y = 0; y < h; y++)
                    {
                        for (int x = 0; x < w; x++)
                        {
                            Color c = bmp.GetPixel(x, y);
                            if (c.A == 0) continue;
                            double hh, ss, vv;
                            RgbToHsv(c.R, c.G, c.B, out hh, out ss, out vv);
                            if (ss >= 0.20 && vv > maxv) maxv = vv;
                        }
                    }
                    if (maxv <= 0.0) maxv = 1.0;

                    for (int y = 0; y < h; y++)
                    {
                        for (int x = 0; x < w; x++)
                        {
                            Color c = bmp.GetPixel(x, y);
                            if (c.A == 0) continue;
                            double hh, ss, vv;
                            RgbToHsv(c.R, c.G, c.B, out hh, out ss, out vv);
                            if (ss < 0.12 || vv < 0.04) continue;
                            double nv = tv * (vv / maxv);
                            if (nv > 1.0) nv = 1.0;
                            if (nv < 0.0) nv = 0.0;
                            int rr, gg, bb;
                            HsvToRgb(th, ts, nv, out rr, out gg, out bb);
                            bmp.SetPixel(x, y, Color.FromArgb(c.A, rr, gg, bb));
                        }
                    }

                    using (MemoryStream ms = new MemoryStream())
                    {
                        bmp.Save(ms, ImageFormat.Png);
                        return ms.ToArray();
                    }
                }
            }
        }
        catch
        {
            return null;
        }
    }

    private static void RgbToHsv(int r, int g, int b, out double h, out double s, out double v)
    {
        double rr = r / 255.0, gg = g / 255.0, bb = b / 255.0;
        double max = Math.Max(rr, Math.Max(gg, bb));
        double min = Math.Min(rr, Math.Min(gg, bb));
        v = max;
        double d = max - min;
        s = max == 0 ? 0 : d / max;
        if (d == 0) { h = 0; return; }
        if (max == rr) h = ((gg - bb) / d) % 6.0;
        else if (max == gg) h = ((bb - rr) / d) + 2.0;
        else h = ((rr - gg) / d) + 4.0;
        h /= 6.0;
        if (h < 0) h += 1.0;
    }

    private static void HsvToRgb(double h, double s, double v, out int r, out int g, out int b)
    {
        double c = v * s;
        double hp = h * 6.0;
        double x = c * (1.0 - Math.Abs((hp % 2.0) - 1.0));
        double rr = 0, gg = 0, bb = 0;
        if (hp < 1) { rr = c; gg = x; }
        else if (hp < 2) { rr = x; gg = c; }
        else if (hp < 3) { gg = c; bb = x; }
        else if (hp < 4) { gg = x; bb = c; }
        else if (hp < 5) { rr = x; bb = c; }
        else { rr = c; bb = x; }
        double m = v - c;
        r = (int)Math.Round((rr + m) * 255.0);
        g = (int)Math.Round((gg + m) * 255.0);
        b = (int)Math.Round((bb + m) * 255.0);
    }
}
