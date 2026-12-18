#!/usr/bin/env python3
"""Buat HANYA rekaman VO yang belum ada, dengan suara yang SAMA seperti rekaman sebelumnya:
id-ID-GadisNeural (Microsoft Edge TTS), tempo -8%, lalu diolah ffmpeg persis seperti buat_semua_vo.py.

Pakai:   pip install edge-tts   lalu   python tools/buat_vo_baru.py     (butuh ffmpeg + internet)
Opsi:    --cek   hanya menampilkan daftar yang akan dibuat (tanpa internet)
Rekaman yang sudah ada tidak disentuh, jadi aman dijalankan berulang kali."""
import hashlib, json, subprocess, sys
from pathlib import Path
import generate_vo as g
import buat_semua_vo as b          # memasang pengolahan audio yang sama (g.ffmpeg_to_wav = olah)

VOICE = "id-ID-GadisNeural"

def _ada(p: Path) -> bool:
    return p.exists() or p.with_suffix(".ogg").exists() or p.with_suffix(".wav").exists()

def daftar():
    """[(teks, berkas_tujuan)] untuk semua rekaman yang belum ada."""
    jobs = []
    for i in g.load_manifest():
        tujuan = g.out_path(g.DEFAULT_OUT, i)
        if not _ada(tujuan):
            jobs.append((i["text"], tujuan))
    teks = json.loads((g.TOOLS_DIR / "vo_texts.json").read_text(encoding="utf-8"))
    for t in teks:
        tujuan = g.DEFAULT_OUT / "Text" / (hashlib.md5(t.encode()).hexdigest() + ".ogg")
        if not _ada(tujuan):
            jobs.append((t, tujuan))
    return jobs

def main():
    jobs = daftar()
    if not jobs:
        print("Semua rekaman sudah ada. Tidak ada yang perlu dibuat.")
        return
    if "--cek" in sys.argv:
        print(f"{len(jobs)} rekaman belum ada:")
        for teks, tujuan in jobs:
            print(f"  {tujuan.relative_to(g.DEFAULT_OUT).as_posix():34} {teks[:70]}")
        return
    gagal = 0
    for n, (teks, tujuan) in enumerate(jobs, 1):
        tujuan.parent.mkdir(parents=True, exist_ok=True)
        try:
            wav = tujuan.with_suffix(".wav")
            g.synth_edge(teks, VOICE, wav)
            if tujuan.suffix == ".ogg":
                subprocess.run([g.find_ffmpeg(), "-y", "-loglevel", "error", "-i", str(wav),
                                "-c:a", "libvorbis", "-q:a", "3", str(tujuan)], check=True)
                wav.unlink()
            print(f"[{n}/{len(jobs)}] {tujuan.name}  {teks[:60]}")
        except Exception as e:
            gagal += 1
            print(f"GAGAL: {teks[:60]} -> {e}")
    print(f"Selesai. Gagal: {gagal}. Buka project di Godot agar audio diimpor.")

if __name__ == "__main__":
    main()
