#!/usr/bin/env python3
"""Helpers for the Workshop publish workflow (.github/workflows/workshop.yml).

  workshop.py totp                 print the current Steam Guard code for $STEAM_SHARED_SECRET
  workshop.py vdf <gma> <out.vdf>  write the steamcmd workshop_build_item file
  workshop.py id <vdf> <log>       print the item id steamcmd assigned (after creating an item)

vdf reads: WORKSHOP_ID (required unless CREATE=1), CHANGENOTE, PREVIEW (icon path, optional),
DESCRIPTION_FILE (optional; when set the Workshop description is replaced with that file).
With CREATE=1 it writes a new item (publishedfileid 0) and also reads TITLE and VISIBILITY
(0 public, 1 friends only, 2 private, 3 unlisted).
"""
import base64, hashlib, hmac, os, re, struct, sys, time

STEAM_CHARS = "23456789BCDFGHJKMNPQRTVWXY"


def steam_totp(shared_secret, t=None):
    """Steam Guard mobile code (the 5-character code the Steam app shows)."""
    key = base64.b64decode(shared_secret)
    counter = int((time.time() if t is None else t) // 30)
    mac = hmac.new(key, struct.pack(">Q", counter), hashlib.sha1).digest()
    off = mac[19] & 0x0F
    full = struct.unpack(">I", mac[off:off + 4])[0] & 0x7FFFFFFF
    code = ""
    for _ in range(5):
        code += STEAM_CHARS[full % len(STEAM_CHARS)]
        full //= len(STEAM_CHARS)
    return code


def vdf_str(s):
    # steamcmd's KeyValues reader does not take escapes reliably: keep values free of quotes/backslashes
    s = s.replace("\r", "").replace("\\", "/").replace('"', "'")
    return '"' + s + '"'


def write_vdf(gma, out):
    create = os.environ.get("CREATE", "") == "1"
    wsid = "0" if create else os.environ.get("WORKSHOP_ID", "").strip()
    if not create and (not wsid.isdigit() or wsid == "0"):
        sys.exit("WORKSHOP_ID must be the numeric id of an existing Workshop item")
    keys = [
        ("appid", "4000"),
        ("publishedfileid", wsid),
        # Garry's Mod takes the .gma itself as the content (not a folder)
        ("contentfolder", os.path.abspath(gma)),
        ("changenote", os.environ.get("CHANGENOTE", "").strip()[:7000] or "Update"),
    ]
    if create:
        keys.append(("title", os.environ.get("TITLE", "").strip() or "RMH TTT"))
        vis = os.environ.get("VISIBILITY", "3").strip()
        if vis not in ("0", "1", "2", "3"):
            sys.exit("VISIBILITY must be 0, 1, 2 or 3")
        keys.append(("visibility", vis))
    preview = os.environ.get("PREVIEW", "").strip()
    if preview:
        keys.append(("previewfile", os.path.abspath(preview)))
    desc_file = os.environ.get("DESCRIPTION_FILE", "").strip()
    if desc_file:
        keys.append(("description", open(desc_file, encoding="utf-8").read().strip()))
    with open(out, "w", encoding="utf-8") as f:
        f.write('"workshopitem"\n{\n')
        for k, v in keys:
            f.write("\t%s %s\n" % (vdf_str(k), vdf_str(v)))
        f.write("}\n")
    print("wrote %s for %s (%s)" % (out, "a new item" if create else "item " + wsid, ", ".join(k for k, _ in keys)))


def find_id(vdf, log):
    """The id of a newly created item: steamcmd writes it back into the VDF; else look in its output."""
    try:
        m = re.search(r'"publishedfileid"\s+"(\d+)"', open(vdf, encoding="utf-8", errors="replace").read(), re.I)
        if m and m.group(1) != "0":
            return m.group(1)
    except OSError:
        pass
    text = open(log, encoding="utf-8", errors="replace").read()
    m = re.search(r"(?:publish(?:ed)?\s*file\s*id|item\s*id|file\s*id)\D{0,6}(\d{6,})", text, re.I)
    if m:
        return m.group(1)
    m = re.search(r"filedetails/\?id=(\d{6,})", text)
    return m.group(1) if m else None


def main(argv):
    if len(argv) >= 2 and argv[1] == "totp":
        secret = os.environ.get("STEAM_SHARED_SECRET", "").strip()
        if not secret:
            sys.exit("STEAM_SHARED_SECRET is not set")
        print(steam_totp(secret))
    elif len(argv) == 4 and argv[1] == "vdf":
        write_vdf(argv[2], argv[3])
    elif len(argv) == 4 and argv[1] == "id":
        wsid = find_id(argv[2], argv[3])
        if not wsid:
            sys.exit("no Workshop item id found in %s or %s" % (argv[2], argv[3]))
        print(wsid)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
