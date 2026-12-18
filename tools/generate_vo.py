#!/usr/bin/env python3
"""Generator Voice Over TTS untuk "Kata Ajaib".

Membaca tools/voice_manifest.json (39 ID VO + naskah) dan menulis file audio ke
Audio/VoiceOver/<Folder>/<ID>.wav, tepat di tempat yang dicari VoiceManager.gd.

Satu identitas narator: provider + voice dicatat di Audio/VoiceOver/voice_lock.json.
Skrip menolak mencampur suara berbeda kecuali memakai --force (buat ulang semua).

Contoh:
  python tools/generate_vo.py --list
  python tools/generate_vo.py --provider edge                 # gratis, tanpa API key
  python tools/generate_vo.py --provider elevenlabs           # perlu ELEVENLABS_API_KEY
  python tools/generate_vo.py --provider azure --only G01 G02 # hanya ID tertentu
  python tools/generate_vo.py --validate                      # periksa semua file

API key HANYA dibaca dari environment variable, tidak pernah ditulis ke file.
  edge        : (tanpa key)  pip install edge-tts      suara default id-ID-GadisNeural (perempuan)
  elevenlabs  : ELEVENLABS_API_KEY, ELEVENLABS_VOICE_ID (suara perempuan pilihanmu)
  google      : GOOGLE_TTS_API_KEY                      suara default id-ID-Wavenet-D (perempuan)
  azure       : AZURE_SPEECH_KEY, AZURE_SPEECH_REGION   suara default id-ID-GadisNeural (perempuan)
  selftest    : hanya NADA UJI untuk mengecek alur game; bukan suara narator.
"""
from __future__ import annotations

import argparse
import asyncio
import base64
import json
import math
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
import wave
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
PROJECT_DIR = TOOLS_DIR.parent
MANIFEST = TOOLS_DIR / "voice_manifest.json"
DEFAULT_OUT = PROJECT_DIR / "Audio" / "VoiceOver"
LOCK_NAME = "voice_lock.json"
SAMPLE_RATE = 24000

DEFAULT_VOICES = {
    "edge": "id-ID-GadisNeural",
    "azure": "id-ID-GadisNeural",
    "google": "id-ID-Wavenet-D",
    "elevenlabs": "",  # wajib lewat ELEVENLABS_VOICE_ID atau --voice
    "selftest": "tone",
}
# Tempo sedikit lebih lambat dari normal agar mudah dipahami anak usia 3-6 tahun.
RATE_PERCENT = -8


class TTSError(RuntimeError):
    pass


# ------------------------------------------------------------------ WAV util
def pcm_to_wav(pcm: bytes, path: Path, rate: int = SAMPLE_RATE) -> None:
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm)


def read_wav_stats(path: Path) -> dict:
    with wave.open(str(path), "rb") as w:
        n, rate, ch, width = w.getnframes(), w.getframerate(), w.getnchannels(), w.getsampwidth()
        raw = w.readframes(n)
    if width != 2:
        raise TTSError(f"{path.name}: hanya WAV 16-bit yang didukung pemeriksa (width={width})")
    samples = struct.unpack("<%dh" % (len(raw) // 2), raw)
    peak = max((abs(s) for s in samples), default=0)
    tail = samples[-int(rate * ch * 0.04):] or (0,)
    tail_rms = math.sqrt(sum(s * s for s in tail) / len(tail))
    return {"seconds": n / float(rate), "rate": rate, "channels": ch, "peak": peak, "tail_rms": tail_rms}


def validate_file(path: Path) -> list[str]:
    """Mengembalikan daftar masalah (kosong = baik)."""
    if not path.exists():
        return ["file tidak ada"]
    if path.stat().st_size < 1000:
        return ["file kosong/terlalu kecil"]
    if path.suffix.lower() != ".wav":
        return []  # mp3/ogg: hanya cek keberadaan & ukuran
    try:
        st = read_wav_stats(path)
    except (wave.Error, EOFError, struct.error, TTSError) as e:
        return [f"WAV rusak: {e}"]
    problems = []
    if st["seconds"] < 0.5:
        problems.append(f"terlalu pendek ({st['seconds']:.2f}s)")
    if st["peak"] < 800:
        problems.append("hampir senyap")
    if st["tail_rms"] > 6000:
        problems.append("ujung audio keras (kemungkinan terpotong)")
    return problems


def find_ffmpeg() -> str | None:
    """Cari ffmpeg: variabel FFMPEG_PATH, PATH, lalu folder pemasangan winget (Windows)."""
    env = os.environ.get("FFMPEG_PATH", "").strip().strip('"')
    if env and Path(env).is_file():
        return env
    found = shutil.which("ffmpeg")
    if found:
        return found
    local = os.environ.get("LOCALAPPDATA")
    if local:
        pkgs = Path(local) / "Microsoft" / "WinGet" / "Packages"
        for exe in sorted(pkgs.glob("*FFmpeg*/**/bin/ffmpeg.exe")) if pkgs.exists() else []:
            return str(exe)
    return None


def has_ffmpeg() -> bool:
    return find_ffmpeg() is not None


def ffmpeg_to_wav(src: Path, dst: Path) -> None:
    """Konversi ke WAV mono 24 kHz 16-bit, buang senyap di awal/akhir, beri jeda akhir 0,15 dtk."""
    af = ("silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05,"
          "areverse,silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05,areverse,"
          "apad=pad_dur=0.15")
    cmd = [find_ffmpeg() or "ffmpeg", "-y", "-loglevel", "error", "-i", str(src), "-af", af,
           "-ac", "1", "-ar", str(SAMPLE_RATE), "-sample_fmt", "s16", str(dst)]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        raise TTSError("ffmpeg gagal: " + r.stderr.strip()[:300])


# ------------------------------------------------------------------ HTTP util
def http_post(url: str, body: bytes, headers: dict, retries: int = 3) -> bytes:
    last = None
    for attempt in range(retries):
        req = urllib.request.Request(url, data=body, headers=headers, method="POST")
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8", "replace")[:300]
            if e.code in (401, 403):
                raise TTSError(f"HTTP {e.code}: kunci API ditolak. {detail}") from e
            last = TTSError(f"HTTP {e.code}: {detail}")
        except (urllib.error.URLError, TimeoutError) as e:
            last = TTSError(f"koneksi gagal: {e}")
        time.sleep(1.5 * (attempt + 1))
    raise last


def need_env(name: str) -> str:
    v = os.environ.get(name, "").strip()
    if not v:
        raise TTSError(f"Environment variable {name} belum diisi.")
    return v


# ------------------------------------------------------------------ Provider
def synth_edge(text: str, voice: str, out: Path) -> None:
    try:
        import edge_tts  # type: ignore
    except ImportError as e:
        raise TTSError("Paket edge-tts belum terpasang: pip install edge-tts") from e
    if not has_ffmpeg():
        raise TTSError("ffmpeg tidak ditemukan (belum terpasang atau belum ada di PATH). "
                       "Pasang ffmpeg, atau isi FFMPEG_PATH dengan lokasi ffmpeg.exe.")
    with tempfile.TemporaryDirectory() as td:
        mp3 = Path(td) / "t.mp3"

        async def run() -> None:
            await edge_tts.Communicate(text, voice, rate=f"{RATE_PERCENT:+d}%").save(str(mp3))

        asyncio.run(run())
        ffmpeg_to_wav(mp3, out)


def synth_azure(text: str, voice: str, out: Path) -> None:
    key, region = need_env("AZURE_SPEECH_KEY"), need_env("AZURE_SPEECH_REGION")
    from xml.sax.saxutils import escape
    ssml = (f"<speak version='1.0' xml:lang='id-ID'><voice name='{voice}'>"
            f"<prosody rate='{RATE_PERCENT}%'>{escape(text)}</prosody></voice></speak>")
    audio = http_post(
        f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1", ssml.encode("utf-8"),
        {"Ocp-Apim-Subscription-Key": key, "Content-Type": "application/ssml+xml",
         "X-Microsoft-OutputFormat": "riff-24khz-16bit-mono-pcm", "User-Agent": "kata-ajaib-vo"})
    out.write_bytes(audio)
    postprocess(out)


def synth_google(text: str, voice: str, out: Path) -> None:
    key = need_env("GOOGLE_TTS_API_KEY")
    body = json.dumps({
        "input": {"text": text},
        "voice": {"languageCode": "id-ID", "name": voice},
        "audioConfig": {"audioEncoding": "LINEAR16", "sampleRateHertz": SAMPLE_RATE,
                        "speakingRate": 1.0 + RATE_PERCENT / 100.0},
    }).encode()
    resp = http_post(f"https://texttospeech.googleapis.com/v1/text:synthesize?key={key}", body,
                     {"Content-Type": "application/json"})
    out.write_bytes(base64.b64decode(json.loads(resp)["audioContent"]))
    postprocess(out)


def synth_elevenlabs(text: str, voice: str, out: Path) -> None:
    key = need_env("ELEVENLABS_API_KEY")
    body = json.dumps({
        "text": text, "model_id": "eleven_multilingual_v2", "language_code": "id",
        "voice_settings": {"stability": 0.55, "similarity_boost": 0.8, "style": 0.25, "speed": 0.92},
    }).encode()
    pcm = http_post(
        f"https://api.elevenlabs.io/v1/text-to-speech/{voice}?output_format=pcm_{SAMPLE_RATE}", body,
        {"xi-api-key": key, "Content-Type": "application/json", "Accept": "application/octet-stream"})
    pcm_to_wav(pcm, out)
    postprocess(out)


def synth_selftest(text: str, voice: str, out: Path) -> None:
    """NADA UJI, durasi mengikuti panjang teks. Hanya untuk menguji alur game."""
    secs = max(0.8, min(6.0, len(text) * 0.055))
    freq = 300 + (sum(map(ord, text)) % 400)
    n = int(SAMPLE_RATE * secs)
    pcm = b"".join(struct.pack("<h", int(9000 * math.sin(2 * math.pi * freq * i / SAMPLE_RATE)
                                         * min(1.0, i / 800, (n - i) / 800))) for i in range(n))
    pcm_to_wav(pcm, out)


def postprocess(wav_path: Path) -> None:
    """Rapikan senyap awal/akhir bila ffmpeg tersedia (opsional)."""
    if not has_ffmpeg():
        return
    tmp = wav_path.with_suffix(".tmp.wav")
    try:
        ffmpeg_to_wav(wav_path, tmp)
        tmp.replace(wav_path)
    finally:
        tmp.unlink(missing_ok=True)


PROVIDERS = {"edge": synth_edge, "azure": synth_azure, "google": synth_google,
             "elevenlabs": synth_elevenlabs, "selftest": synth_selftest}


# ------------------------------------------------------------------ Manifest & lock
def load_manifest() -> list[dict]:
    items = json.loads(MANIFEST.read_text(encoding="utf-8"))["items"]
    ids = [i["id"] for i in items]
    if len(ids) != len(set(ids)):
        raise SystemExit("Manifest memiliki ID ganda.")
    return items


def out_path(out_dir: Path, item: dict, ext: str = "wav") -> Path:
    return out_dir / item["folder"] / f"{item['id']}.{ext}"


def read_lock(out_dir: Path) -> dict | None:
    p = out_dir / LOCK_NAME
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else None


def write_lock(out_dir: Path, provider: str, voice: str) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / LOCK_NAME).write_text(
        json.dumps({"provider": provider, "voice": voice, "rate_percent": RATE_PERCENT}, indent=2) + "\n")


# ------------------------------------------------------------------ Perintah
def cmd_list(items: list[dict], out_dir: Path) -> int:
    for it in items:
        mark = "ada  " if out_path(out_dir, it).exists() else "BELUM"
        print(f"[{mark}] {it['folder']}/{it['id']}.wav  {it['text']}")
    print(f"\n{len(items)} ID VO")
    return 0


def cmd_validate(items: list[dict], out_dir: Path) -> int:
    bad = 0
    for it in items:
        p = out_path(out_dir, it)
        problems = validate_file(p)
        if problems:
            bad += 1
            print(f"GAGAL {it['folder']}/{it['id']}: {', '.join(problems)}")
    lock = read_lock(out_dir)
    print(f"\nTerperiksa {len(items)} file, bermasalah {bad}. Suara: {lock if lock else 'belum ada voice_lock.json'}")
    return 1 if bad else 0


def cmd_generate(items: list[dict], out_dir: Path, provider: str, voice: str, only: list[str], force: bool) -> int:
    if only:
        unknown = sorted(set(only) - {i["id"] for i in items})
        if unknown:
            raise SystemExit(f"ID tidak dikenal: {', '.join(unknown)}")
        items = [i for i in items if i["id"] in only]

    lock = read_lock(out_dir)
    replace_all = False
    if lock and (lock["provider"], lock["voice"]) != (provider, voice):
        if lock["provider"] != "selftest" and not force:
            raise SystemExit(
                f"Suara narator sudah dikunci ke {lock['provider']} / {lock['voice']}.\n"
                f"Memakai {provider} / {voice} akan mencampur dua suara. "
                "Gunakan --force (tanpa --only) untuk membuat ulang SEMUA rekaman dengan suara baru.")
        replace_all = True  # nada uji atau pergantian suara yang disengaja -> semua dibuat ulang
    if replace_all and only:
        raise SystemExit("Mengganti suara harus membuat ulang semua ID; jangan pakai --only.")
    force = force or replace_all

    fn = PROVIDERS[provider]
    failures, made = [], 0
    for it in items:
        dest = out_path(out_dir, it)
        if dest.exists() and not force and not validate_file(dest):
            print(f"lewati  {it['id']} (sudah ada)")
            continue
        dest.parent.mkdir(parents=True, exist_ok=True)
        tmp = dest.with_suffix(".part.wav")
        try:
            fn(it["text"], voice, tmp)
            problems = validate_file(tmp)
            if problems:
                raise TTSError("hasil tidak lolos pemeriksaan: " + ", ".join(problems))
            tmp.replace(dest)
            made += 1
            print(f"dibuat  {it['id']:<18} {read_wav_stats(dest)['seconds']:.2f}s  {it['text']}")
        except TTSError as e:
            failures.append((it["id"], str(e)))
            print(f"GAGAL   {it['id']}: {e}", file=sys.stderr)
            if "kunci API ditolak" in str(e) or "belum diisi" in str(e) or "belum terpasang" in str(e) or "ffmpeg tidak ditemukan" in str(e):
                break  # kesalahan konfigurasi: tidak ada gunanya mencoba ID berikutnya
        finally:
            tmp.unlink(missing_ok=True)

    if made:
        write_lock(out_dir, provider, voice)
    print(f"\nSelesai: {made} dibuat, {len(failures)} gagal.")
    if failures and replace_all:
        print("PERINGATAN: sebagian file masih suara lama. Ulangi perintah yang sama (dengan --force) sampai tidak ada yang gagal.")
    if provider == "selftest":
        print("PERINGATAN: ini hanya nada uji, BUKAN suara narator. Jalankan ulang dengan provider asli.")
    return 1 if failures else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--provider", choices=sorted(PROVIDERS))
    ap.add_argument("--voice", help="ID/nama suara (default sesuai provider)")
    ap.add_argument("--only", nargs="+", default=[], metavar="ID")
    ap.add_argument("--force", action="store_true", help="buat ulang meski file sudah ada")
    ap.add_argument("--out", type=Path, default=DEFAULT_OUT, help="folder keluaran (default Audio/VoiceOver)")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--validate", action="store_true")
    a = ap.parse_args()

    items = load_manifest()
    if a.list:
        return cmd_list(items, a.out)
    if a.validate:
        return cmd_validate(items, a.out)
    if not a.provider:
        ap.error("pilih --provider (edge, elevenlabs, google, azure) atau pakai --list / --validate")
    voice = a.voice or (os.environ.get("ELEVENLABS_VOICE_ID", "") if a.provider == "elevenlabs" else DEFAULT_VOICES[a.provider])
    if not voice:
        raise SystemExit("Voice ID belum diisi (--voice atau ELEVENLABS_VOICE_ID).")
    return cmd_generate(items, a.out, a.provider, voice, a.only, a.force)


if __name__ == "__main__":
    sys.exit(main())
