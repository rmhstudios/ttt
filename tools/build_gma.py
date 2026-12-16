#!/usr/bin/env python3
"""Build a Garry's Mod .gma (GMAD v3) from an addon folder, like `gmad create`.

Usage: build_gma.py <addon folder> <out.gma> [--zip <out.zip> [--zip-root <folder name>]]

Reads title/type/tags/description/ignore from addon.json and refuses files outside gmad's whitelist.
Streams file data to disk, so a large addon does not have to fit in memory.

--zip also writes the same files (original letter case, plus addon.json and README.md) as a zip that
unpacks to <folder name>/ (default: rmh_ttt), for servers that install the addon as a folder.
"""
import sys, os, struct, json, time, zlib, fnmatch, zipfile

args = sys.argv[1:]
zip_out, zip_root = None, "rmh_ttt"
if "--zip" in args:
    i = args.index("--zip")
    zip_out = args[i + 1]
    del args[i:i + 2]
if "--zip-root" in args:
    i = args.index("--zip-root")
    zip_root = args[i + 1]
    del args[i:i + 2]
if len(args) != 2:
    sys.exit(__doc__)
src, out = args
# Garry's Mod addon whitelist (gmad / GMod source: AddonWhiteList)
WHITELIST = [
    "lua/*.lua", "scenes/*.vcd", "particles/*.pcf", "resource/fonts/*.ttf", "scripts/vehicles/*.txt",
    "resource/localization/*/*.properties", "maps/*.bsp", "maps/*.lmp", "maps/*.nav", "maps/*.ain",
    "maps/thumb/*.png", "sound/*.wav", "sound/*.mp3", "sound/*.ogg", "materials/*.vmt", "materials/*.vtf",
    "materials/*.png", "materials/*.jpg", "materials/*.jpeg", "materials/colorcorrection/*.raw",
    "models/*.mdl", "models/*.vtx", "models/*.phy", "models/*.ani", "models/*.vvd",
    "gamemodes/*/*.txt", "gamemodes/*/*.fgd", "gamemodes/*/logo.png", "gamemodes/*/icon24.png",
    "gamemodes/*/gamemode/*.lua", "gamemodes/*/entities/effects/*.lua", "gamemodes/*/entities/weapons/*.lua",
    "gamemodes/*/entities/entities/*.lua", "gamemodes/*/backgrounds/*.png", "gamemodes/*/backgrounds/*.jpg",
    "gamemodes/*/backgrounds/*.jpeg", "gamemodes/*/content/models/*.mdl", "gamemodes/*/content/models/*.vtx",
    "gamemodes/*/content/models/*.phy", "gamemodes/*/content/models/*.ani", "gamemodes/*/content/models/*.vvd",
    "gamemodes/*/content/materials/*.vmt", "gamemodes/*/content/materials/*.vtf", "gamemodes/*/content/materials/*.png",
    "gamemodes/*/content/materials/*.jpg", "gamemodes/*/content/materials/*.jpeg",
    "gamemodes/*/content/scenes/*.vcd", "gamemodes/*/content/particles/*.pcf", "gamemodes/*/content/resource/fonts/*.ttf",
    "gamemodes/*/content/scripts/vehicles/*.txt", "gamemodes/*/content/resource/localization/*/*.properties",
    "gamemodes/*/content/maps/*.bsp", "gamemodes/*/content/maps/*.nav", "gamemodes/*/content/maps/*.ain",
    "gamemodes/*/content/maps/thumb/*.png", "gamemodes/*/content/sound/*.wav", "gamemodes/*/content/sound/*.mp3",
    "gamemodes/*/content/sound/*.ogg", "data_static/*.txt", "data_static/*.dat", "data_static/*.json",
    "data_static/*.xml", "data_static/*.csv", "data_static/*.dem", "data_static/*.vcd",
    "data_static/*.vtf", "data_static/*.vmt", "data_static/*.png", "data_static/*.jpg", "data_static/*.jpeg",
    "data_static/*.mp3", "data_static/*.wav", "data_static/*.ogg",
]
meta = json.load(open(os.path.join(src, 'addon.json')))
ignore = meta.get('ignore', [])
files, bad = [], []
for root, dirs, names in os.walk(src):
    for n in names:
        full = os.path.join(root, n)
        rel = os.path.relpath(full, src).replace(os.sep, '/')
        if rel == 'addon.json' or any(fnmatch.fnmatch(rel, pat) for pat in ignore):
            continue
        if not any(fnmatch.fnmatch(rel.lower(), pat) for pat in WHITELIST):
            bad.append(rel)
            continue
        files.append((rel.lower(), full, rel))
if bad:
    sys.exit("not allowed in a .gma (add them to addon.json \"ignore\"):\n  " + "\n  ".join(sorted(bad)))
files.sort()

desc = json.dumps({"description": meta.get("description", "Description"), "type": meta['type'].lower(), "tags": meta['tags']})
crc = 0
with open(out, 'wb') as f:
    def w(data):
        global crc
        crc = zlib.crc32(data, crc)
        f.write(data)
    w(b'GMAD' + bytes([3]) + struct.pack('<QQ', 0, int(time.time())) + b'\0')
    w(meta['title'].encode() + b'\0' + desc.encode() + b'\0' + meta.get('author', 'Author Name').encode() + b'\0' + struct.pack('<i', 1))
    for i, (name, full, _) in enumerate(files, 1):
        size, fcrc = 0, 0
        with open(full, 'rb') as fh:
            for chunk in iter(lambda: fh.read(1 << 20), b''):
                size += len(chunk)
                fcrc = zlib.crc32(chunk, fcrc)
        w(struct.pack('<I', i) + name.encode() + b'\0' + struct.pack('<qI', size, fcrc & 0xffffffff))
    w(struct.pack('<I', 0))
    for _, full, _ in files:
        with open(full, 'rb') as fh:
            for chunk in iter(lambda: fh.read(1 << 20), b''):
                w(chunk)
    f.write(struct.pack('<I', crc & 0xffffffff))
print(out, os.path.getsize(out), 'bytes,', len(files), 'files')

if zip_out:
    extra = [n for n in ("addon.json", "README.md") if os.path.isfile(os.path.join(src, n))]
    with zipfile.ZipFile(zip_out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for n in extra:
            z.write(os.path.join(src, n), zip_root + "/" + n)
        for _, full, rel in files:
            z.write(full, zip_root + "/" + rel)
    print(zip_out, os.path.getsize(zip_out), 'bytes,', len(files) + len(extra), 'files')
