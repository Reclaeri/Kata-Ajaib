#!/usr/bin/env python3
"""Impor hasil unduhan TTS Maker (https://ttsmaker.com/) ke folder VO game Kata Ajaib.

Cara pakai:
  1. Buka ttsmaker.com, pilih Bahasa Indonesia, pilih SATU suara perempuan, dan pakai suara
     + pengaturan yang sama untuk semua rekaman.
  2. Salin tiap naskah dari tools/NASKAH_TTSMAKER.txt, klik Convert, lalu Download.
  3. Ganti nama file hasil unduhan menjadi ID-nya (G01.mp3, M02.mp3, WORD_TOLONG.mp3, ...)
     dan kumpulkan semuanya dalam satu folder, mis. tools/unduhan/.
  4. Jalankan:   python tools/import_ttsmaker.py tools/unduhan --voice "nama suara yang dipilih"
     Skrip ini membuang senyap di awal/akhir, mengubah ke WAV mono 24 kHz (butuh ffmpeg),
     menaruh file ke Audio/VoiceOver/<Folder>/<ID>.wav, memeriksa hasilnya, dan mencatat
     suara di Audio/VoiceOver/voice_lock.json.
  Opsi: --list (lihat ID yang belum ada), --only G01 G02 (hanya ID tertentu).
"""
from __future__ import annotations
import argparse, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_vo as g

EXTS = (".mp3", ".wav", ".ogg", ".m4a")

def find_source(src: Path, vid: str) -> Path | None:
    for f in src.iterdir():
        if f.suffix.lower() in EXTS and f.stem.upper() == vid.upper():
            return f
    return None

def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("folder", nargs="?", type=Path, help="folder berisi unduhan TTS Maker bernama <ID>.mp3")
    ap.add_argument("--voice", default="", help="nama suara TTS Maker yang dipakai (dicatat di voice_lock.json)")
    ap.add_argument("--only", nargs="+", default=[])
    ap.add_argument("--out", type=Path, default=g.DEFAULT_OUT)
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args()
    items = g.load_manifest()
    if a.list:
        return g.cmd_list(items, a.out)
    if not a.folder or not a.folder.is_dir():
        ap.error("beri nama folder unduhan, mis. tools/unduhan")
    if not a.voice:
        ap.error("isi --voice dengan nama suara TTS Maker yang kamu pilih (harus sama untuk semua)")
    if not g.has_ffmpeg():
        print("ffmpeg tidak ditemukan. Pasang ffmpeg atau isi FFMPEG_PATH.", file=sys.stderr)
        return 2
    lock = g.read_lock(a.out)
    if lock and lock["provider"] not in ("selftest", "ttsmaker"):
        print(f"Suara sudah dikunci ke {lock['provider']}/{lock['voice']}; hapus voice_lock.json jika sengaja ganti.", file=sys.stderr)
        return 2
    if lock and lock["provider"] == "ttsmaker" and lock["voice"] != a.voice:
        print(f"Suara sebelumnya '{lock['voice']}', sekarang '{a.voice}'. Pakai satu suara saja.", file=sys.stderr)
        return 2
    todo = [i for i in items if not a.only or i["id"] in a.only]
    made, missing, bad = 0, [], []
    for it in todo:
        s = find_source(a.folder, it["id"])
        if s is None:
            missing.append(it["id"]); continue
        dest = g.out_path(a.out, it)
        dest.parent.mkdir(parents=True, exist_ok=True)
        tmp = dest.with_suffix(".part.wav")
        try:
            g.ffmpeg_to_wav(s, tmp)
            problems = g.validate_file(tmp)
            if problems:
                bad.append((it["id"], ", ".join(problems))); continue
            tmp.replace(dest); made += 1
            print(f"ok  {it['id']:<18} {g.read_wav_stats(dest)['seconds']:.2f}s")
        except g.TTSError as e:
            bad.append((it["id"], str(e)))
        finally:
            tmp.unlink(missing_ok=True)
    if made:
        g.write_lock(a.out, "ttsmaker", a.voice)
    print(f"\nSelesai: {made} diimpor, {len(missing)} belum ada filenya, {len(bad)} bermasalah.")
    if missing: print("Belum ada:", ", ".join(missing))
    for i, p in bad: print(f"Bermasalah {i}: {p}")
    return 1 if (missing or bad) else 0

if __name__ == "__main__":
    sys.exit(main())
