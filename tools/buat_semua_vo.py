#!/usr/bin/env python3
"""Buat ulang SEMUA VO dengan id-ID-GadisNeural, diolah mendekati contoh vo_01.ogg.
Pakai:  pip install edge-tts   lalu   python tools/buat_semua_vo.py   (butuh ffmpeg + internet)
Aman diulang: file yang sudah jadi dilewati; pakai --ulang untuk menimpa."""
import hashlib, json, subprocess, sys, tempfile
from pathlib import Path
import generate_vo as g

# Suara sedikit lebih hangat & keras seperti contoh (contoh: sekitar -17 dB, treble lebih lembut).
AF = "highshelf=f=4000:g=-3,loudnorm=I=-17:TP=-2:LRA=11"
_asli = g.ffmpeg_to_wav

def olah(src: Path, dst: Path):
    with tempfile.TemporaryDirectory() as td:
        t = Path(td) / "a.wav"
        _asli(src, t)
        subprocess.run([g.find_ffmpeg(), "-y", "-loglevel", "error", "-i", str(t), "-af", AF,
                        "-ar", str(g.SAMPLE_RATE), "-ac", "1", "-sample_fmt", "s16", str(dst)], check=True)

g.ffmpeg_to_wav = olah

def main():
    texts = json.loads((g.TOOLS_DIR / "vo_texts.json").read_text(encoding="utf-8"))
    jobs = [(i["text"], g.out_path(g.DEFAULT_OUT, i)) for i in g.load_manifest()]
    jobs += [(t, g.DEFAULT_OUT / "Text" / (hashlib.md5(t.encode()).hexdigest() + ".ogg")) for t in texts]
    tanda = g.DEFAULT_OUT / ".vo_baru"   # daftar file yang sudah dibuat ulang
    sudah = set() if "--ulang" in sys.argv or not tanda.exists() else set(tanda.read_text().split())
    gagal = 0
    for n, (teks, tujuan) in enumerate(jobs, 1):
        kunci = tujuan.relative_to(g.DEFAULT_OUT).as_posix()
        if kunci in sudah and tujuan.exists():
            continue
        tujuan.parent.mkdir(parents=True, exist_ok=True)
        try:
            wav = tujuan.with_suffix(".wav")
            g.synth_edge(teks, "id-ID-GadisNeural", wav)
            if tujuan.suffix == ".ogg":   # OGG jauh lebih kecil daripada WAV untuk ribuan baris
                subprocess.run([g.find_ffmpeg(), "-y", "-loglevel", "error", "-i", str(wav),
                                "-c:a", "libvorbis", "-q:a", "3", str(tujuan)], check=True)
                wav.unlink()
            sudah.add(kunci)
            tanda.write_text("\n".join(sorted(sudah)))
            print(f"[{n}/{len(jobs)}] {teks[:60]}")
        except Exception as e:
            gagal += 1
            print(f"GAGAL: {teks[:60]} -> {e}")
    g.write_lock(g.DEFAULT_OUT, "edge", "id-ID-GadisNeural")
    print(f"Selesai. Gagal: {gagal}. Buka project di Godot agar audio diimpor.")

if __name__ == "__main__":
    main()
