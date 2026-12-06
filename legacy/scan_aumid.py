import sys

path = r"C:\Users\woran\AppData\Local\DiscordPhoenix\app\Discord.exe"

patterns = {
    "u8_aumid": b"applicationUserModelID",
    "u16_aumid": "applicationUserModelID".encode("utf-16-le"),
    "u8_xml": b"<?xml",
    "u16_xml": "<?xml".encode("utf-16-le"),
    "u8_manifest": b"<assembly",
    "u16_manifest": "<assembly".encode("utf-16-le"),
    "u8_discord_desktop": b"Discord.Desktop",
    "u16_discord_desktop": "Discord.Desktop".encode("utf-16-le"),
}

found = {}
with open(path, "rb") as f:
    data = f.read()

for name, pat in patterns.items():
    idx = data.find(pat)
    if idx >= 0:
        found[name] = idx
        ctx = data[max(0, idx-300):idx+500]
        print("=== %s at %d ===" % (name, idx))
        print(''.join(chr(b) if 32 <= b < 127 else '.' for b in ctx))
        print()

print("summary:", found)
