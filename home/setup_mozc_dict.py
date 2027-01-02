#!/usr/bin/env python3
"""
Mozc user dictionary setup script.
Reads personal info from ~/.secrets.env and registers entries into Mozc user dictionary.

Usage: python3 setup_mozc_dict.py
"""

import shutil
import subprocess
import sys
import time
from pathlib import Path

SECRETS_FILE = Path.home() / ".secrets.env"
MOZC_DICT_DB = Path.home() / ".config/mozc/user_dictionary.db"
DICT_NAME = "personal"

# Mozc UserDictionary.PosType enum (user_dictionary_storage.proto)
POS_NOUN          = 0   # 名詞
POS_PROPER_NOUN   = 3   # 固有名詞
POS_PERSONAL_NAME = 4   # 人名
POS_PLACE_NAME    = 8   # 地名


# ── minimal protobuf encoder ──────────────────────────────────────────────────

def varint(n: int) -> bytes:
    out = []
    while True:
        bits = n & 0x7F
        n >>= 7
        out.append(bits | (0x80 if n else 0))
        if not n:
            break
    return bytes(out)

def field_varint(num: int, val: int) -> bytes:
    return varint((num << 3) | 0) + varint(val)

def field_bytes(num: int, data: bytes) -> bytes:
    return varint((num << 3) | 2) + varint(len(data)) + data

def field_str(num: int, s: str) -> bytes:
    return field_bytes(num, s.encode())


# ── Mozc protobuf structure ───────────────────────────────────────────────────
#
# UserDictionaryStorage {
#   field 2: repeated UserDictionary dictionaries
# }
# UserDictionary {
#   field 1: uint64 id
#   field 2: repeated Entry entries
#   field 3: string name
# }
# Entry {
#   field 1: string key   (よみ)
#   field 2: string value (語)
#   field 3: PosType pos
# }

def make_entry(key: str, value: str, pos: int) -> bytes:
    return field_str(1, key) + field_str(2, value) + field_varint(3, pos)

def make_dictionary(name: str, entries: list) -> bytes:
    body = field_varint(1, int(time.time() * 1000) & 0xFFFFFFFFFFFFFFFF)  # id
    for key, value, pos in entries:
        body += field_bytes(2, make_entry(key, value, pos))
    body += field_str(3, name)
    return body

def make_storage(dicts: list) -> bytes:
    # field 2 = repeated UserDictionary
    return b"".join(field_bytes(2, d) for d in dicts)


# ── helpers ───────────────────────────────────────────────────────────────────

def load_secrets(path: Path) -> dict:
    if not path.exists():
        print(f"Error: {path} not found.")
        print("Copy ~/.secrets.env.example to ~/.secrets.env and fill in your info.")
        sys.exit(1)
    out = {}
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, _, v = line.partition("=")
        out[k.strip()] = v.strip().strip('"')
    return out

def stop_mozc():
    subprocess.run(["pkill", "-f", "mozc_server"], capture_output=True)

def start_mozc():
    srv = Path("/usr/lib/mozc/mozc_server")
    if srv.exists():
        subprocess.Popen([str(srv)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# ── main ──────────────────────────────────────────────────────────────────────

def main():
    secrets = load_secrets(SECRETS_FILE)

    pairs = [
        ("NAME",    POS_PERSONAL_NAME),
        ("ADDRESS", POS_NOUN),
        ("PHONE",   POS_NOUN),
        ("EMAIL",   POS_NOUN),
    ]

    entries = []
    for key, pos in pairs:
        yomi  = secrets.get(f"MOZC_{key}_YOMI")
        value = secrets.get(f"MOZC_{key}")
        if yomi and value:
            entries.append((yomi, value, pos))
            print(f"  + {yomi}  →  {value}")

    if not entries:
        print("No entries found. Check ~/.secrets.env")
        sys.exit(1)

    # Backup
    if MOZC_DICT_DB.exists():
        bak = MOZC_DICT_DB.with_suffix(".db.bak")
        shutil.copy2(MOZC_DICT_DB, bak)
        print(f"\nBacked up to {bak}")

    new_dict  = make_dictionary(DICT_NAME, entries)
    storage   = make_storage([new_dict])

    stop_mozc()
    MOZC_DICT_DB.parent.mkdir(parents=True, exist_ok=True)
    MOZC_DICT_DB.write_bytes(storage)
    print(f"Written to {MOZC_DICT_DB}")
    start_mozc()

    print("\nDone! If input doesn't work, restart fcitx5:")
    print("  pkill fcitx5 && fcitx5 -d")

if __name__ == "__main__":
    main()
