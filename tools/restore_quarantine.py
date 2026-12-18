"""Pulihkan semua file dari _cleanup_quarantine/ ke lokasi aslinya.
Jalankan dari root project:  python3 tools/restore_quarantine.py
"""
import os, shutil
Q = "_cleanup_quarantine"
for dp, _, fn in os.walk(Q):
    for f in fn:
        if f == ".gdignore" and dp == Q:
            continue
        src = os.path.join(dp, f)
        dst = os.path.relpath(src, Q)
        os.makedirs(os.path.dirname(dst) or ".", exist_ok=True)
        shutil.move(src, dst)
        print("dipulihkan:", dst)
