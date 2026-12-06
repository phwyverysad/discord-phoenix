import sys

path = sys.argv[1]
new = sys.argv[2].encode('ascii')
old = b'com.discord.libdiscord'
assert len(new) == len(old), (len(new), len(old))

data = open(path, 'rb').read()
n = data.count(old)
print('found', n)
if n == 0:
    sys.exit(1)
data = data.replace(old, new)
open(path, 'wb').write(data)
print('replaced with', new.decode())
