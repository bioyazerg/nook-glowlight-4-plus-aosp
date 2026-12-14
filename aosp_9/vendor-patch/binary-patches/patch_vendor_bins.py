#!/usr/bin/env python3
import hashlib, json, sys
from pathlib import Path

if len(sys.argv) != 3:
    sys.exit("Usage: patch_vendor_bins.py <stock_vendor_dir> <output_vendor_dir>")

stock_dir = Path(sys.argv[1])
out_dir = Path(sys.argv[2])
manifest = json.loads((Path(__file__).resolve().parent / "patches.json").read_text(encoding="utf-8"))

for rel, spec in manifest.items():
    src = stock_dir / rel
    if not src.is_file():
        sys.exit(f"ERROR: Missing stock file {src}")
    data = bytearray(src.read_bytes())
    src_sha = hashlib.sha256(data).hexdigest()
    if src_sha == spec["patched_sha256"]:
        print(f"SKIP (already patched): {rel}")
        continue
    if src_sha != spec["stock_sha256"]:
        sys.exit(f"ERROR: SHA-256 mismatch on stock {rel} (got {src_sha}, expected {spec['stock_sha256']})")
    for offset, old_b, new_b in spec["edits"]:
        if data[offset] != old_b:
            sys.exit(f"ERROR: Unexpected byte at {rel}+0x{offset:x}")
        data[offset] = new_b
    dst_sha = hashlib.sha256(data).hexdigest()
    if dst_sha != spec["patched_sha256"]:
        sys.exit(f"ERROR: Post-patch SHA-256 mismatch on {rel}")
    dst = out_dir / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(data)
    print(f"PATCHED ({len(spec['edits'])} bytes): {rel}")
