#!/usr/bin/env python3
"""Buat ulang voice over dengan suara yang lebih manusiawi dan ekspresif (ElevenLabs).

Mengapa: suara lama (Edge TTS) datar. Skrip ini menambahkan arahan emosi per kalimat
(semangat saat memuji, lembut saat anak salah, penasaran saat bertanya, hangat selebihnya)
dan memakai pengaturan suara yang lebih "hidup". Nama dan format file SAMA dengan yang lama,
jadi game tidak perlu diubah: cukup jalankan skrip ini lalu buka project di Godot.

Persiapan (sekali):
  pip install requests        # dan pasang ffmpeg
  export ELEVENLABS_API_KEY=...        # kunci API ElevenLabs
  export ELEVENLABS_VOICE_ID=...       # pilih suara perempuan hangat berbahasa Indonesia di Voice Library
  export ELEVENLABS_MODEL=eleven_v3    # paling ekspresif; alternatif: eleven_multilingual_v2

Pakai:
  python tools/buat_vo_ekspresif.py --ringkas          # lihat emosi tiap kalimat (tanpa internet)
  python tools/buat_vo_ekspresif.py --contoh           # buat 12 contoh di Audio/VoiceOver/_contoh_ekspresif
  python tools/buat_vo_ekspresif.py --semua            # ganti SEMUA suara (file lama disimpan di _cadangan)
  python tools/buat_vo_ekspresif.py --semua --ulang    # paksa buat ulang meski sudah pernah
Dengarkan --contoh dulu; bila cocok, jalankan --semua. Aman dihentikan dan dilanjutkan.
"""
import hashlib, json, os, re, shutil, subprocess, sys, tempfile
from pathlib import Path
import generate_vo as g

OUT = g.DEFAULT_OUT
MODEL = os.environ.get("ELEVENLABS_MODEL", "eleven_v3")
V3 = MODEL == "eleven_v3"

# emosi -> (tag untuk eleven_v3, pengaturan suara untuk model lain)
EMOSI = {
    "semangat": ("[excited]", {"stability": 0.25, "style": 0.75, "speed": 1.0}),
    "lembut":   ("[gently]",  {"stability": 0.45, "style": 0.45, "speed": 0.92}),
    "penasaran": ("[curious]", {"stability": 0.30, "style": 0.60, "speed": 0.96}),
    "hangat":   ("[warmly]",  {"stability": 0.35, "style": 0.55, "speed": 0.95}),
}
LEMBUT = re.compile(r"tidak apa-apa|coba lagi|ups|hmm|belum|maaf|aduh|sedih|pikirkan lagi", re.I)
SEMANGAT = re.compile(r"^(hebat|wah|yeay|selamat|luar biasa|bagus|yuk|ayo|kamu pasti bisa|awas)", re.I)

def emosi(teks: str, id_: str = "") -> str:
    if id_.startswith("G06") or id_.startswith("MG14") or LEMBUT.search(teks):
        return "lembut"
    if teks.rstrip().endswith("?"):
        return "penasaran"
    if SEMANGAT.search(teks.strip()) or id_.startswith(("R0", "G05", "G08", "MG07", "MG11", "MG13", "LEVEL")):
        return "semangat"
    return "hangat"

def sintesis(teks: str, id_: str, wav: Path) -> None:
    import requests
    kunci, suara = g.need_env("ELEVENLABS_API_KEY"), g.need_env("ELEVENLABS_VOICE_ID")
    tag, pengaturan = EMOSI[emosi(teks, id_)]
    badan = {"text": f"{tag} {teks}" if V3 else teks, "model_id": MODEL, "language_code": "id"}
    badan["voice_settings"] = {"stability": 0.0 if V3 else pengaturan["stability"], "similarity_boost": 0.8} if V3 else \
        {"stability": pengaturan["stability"], "similarity_boost": 0.8, "style": pengaturan["style"],
         "speed": pengaturan["speed"], "use_speaker_boost": True}
    r = requests.post(f"https://api.elevenlabs.io/v1/text-to-speech/{suara}?output_format=pcm_{g.SAMPLE_RATE}",
                      headers={"xi-api-key": kunci, "Content-Type": "application/json"}, json=badan, timeout=90)
    if r.status_code != 200:
        raise RuntimeError(f"HTTP {r.status_code}: {r.text[:200]}")
    g.pcm_to_wav(r.content, wav)
    # sedikit penghalus nada tinggi + normalisasi volume sama seperti suara lama
    tmp = wav.with_suffix(".olah.wav")
    subprocess.run([g.find_ffmpeg(), "-y", "-loglevel", "error", "-i", str(wav), "-af",
                    "highshelf=f=4000:g=-2,loudnorm=I=-17:TP=-2:LRA=11", "-ar", str(g.SAMPLE_RATE), "-ac", "1",
                    "-sample_fmt", "s16", str(tmp)], check=True)
    tmp.replace(wav)

def daftar() -> list:
    """(teks, id, file tujuan) untuk semua VO: ID bernomor + kalimat misi (nama file = md5 teks)."""
    kerja = [(i["text"], i["id"], g.out_path(OUT, i)) for i in g.load_manifest()]
    for t in json.loads((g.TOOLS_DIR / "vo_texts.json").read_text(encoding="utf-8")):
        kerja.append((t, "", OUT / "Text" / (hashlib.md5(t.encode()).hexdigest() + ".ogg")))
    return kerja

def tulis(teks: str, id_: str, tujuan: Path) -> None:
    tujuan.parent.mkdir(parents=True, exist_ok=True)
    wav = tujuan.with_suffix(".wav") if tujuan.suffix == ".ogg" else tujuan
    sintesis(teks, id_, wav)
    if tujuan.suffix == ".ogg":
        subprocess.run([g.find_ffmpeg(), "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis",
                        "-q:a", "4", str(tujuan)], check=True)
        wav.unlink()

def main() -> int:
    kerja = daftar()
    if "--ringkas" in sys.argv:
        hitung = {}
        for t, i, _ in kerja:
            hitung.setdefault(emosi(t, i), []).append(t)
        for e, ls in hitung.items():
            print(f"{e:10s} {len(ls):5d} kalimat   contoh: {ls[0][:60]}")
        return 0
    if "--contoh" in sys.argv:
        folder = OUT / "_contoh_ekspresif"
        pilih = {}
        for t, i, _ in kerja:
            pilih.setdefault(emosi(t, i), []).append((t, i))
        n = 0
        for e, ls in pilih.items():
            for t, i in ls[:3]:
                n += 1
                tulis(t, i, folder / f"{n:02d}_{e}.wav")
                print(f"{n:02d} [{e}] {t[:60]}")
        print(f"Contoh ada di {folder}. Dengarkan dulu sebelum memakai --semua.")
        return 0
    if "--semua" not in sys.argv:
        print(__doc__)
        return 1
    cad = OUT / "_cadangan"
    tanda = OUT / ".vo_ekspresif"
    sudah = set() if "--ulang" in sys.argv or not tanda.exists() else set(tanda.read_text().split())
    gagal = 0
    for n, (t, i, tujuan) in enumerate(kerja, 1):
        kunci = tujuan.relative_to(OUT).as_posix()
        if kunci in sudah:
            continue
        try:
            if tujuan.exists():   # simpan suara lama sekali saja
                lama = cad / kunci
                if not lama.exists():
                    lama.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(tujuan, lama)
            tulis(t, i, tujuan)
            sudah.add(kunci)
            tanda.write_text("\n".join(sorted(sudah)))
            print(f"[{n}/{len(kerja)}] ({emosi(t, i)}) {t[:55]}")
        except Exception as e:
            gagal += 1
            print(f"GAGAL: {t[:55]} -> {e}")
    print(f"Selesai. Gagal: {gagal}. Buka project di Godot agar audio diimpor. Suara lama ada di {cad}.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
