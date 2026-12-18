import numpy as np, subprocess, wave, os
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
OUT = "/home/claude/out/assets/audio"
rng = np.random.default_rng(7)

def mtof(m): return 440.0 * 2 ** ((m - 69) / 12.0)
def t_(d): return np.arange(int(d * SR)) / SR

def lp(x, fc, order=2):
    return sosfilt(butter(order, fc, "low", fs=SR, output="sos"), x)
def hp(x, fc, order=2):
    return sosfilt(butter(order, fc, "high", fs=SR, output="sos"), x)
def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], "band", fs=SR, output="sos"), x)

def fade(x, a=0.002, r=0.01):
    n = len(x); na = min(int(a * SR), n); nr = min(int(r * SR), n)
    if na: x[:na] *= np.linspace(0, 1, na)
    if nr: x[-nr:] *= np.linspace(1, 0, nr)
    return x

# ---------- instrumen ----------
def marimba(m, dur=0.6, vel=1.0):
    t = t_(dur); f = mtof(m)
    y = np.sin(2*np.pi*f*t) * np.exp(-t*7.0)
    y += 0.30*np.sin(2*np.pi*f*4.0*t) * np.exp(-t*22.0)
    y += 0.10*np.sin(2*np.pi*f*9.2*t) * np.exp(-t*45.0)
    return fade(y * vel * 0.6)

def glock(m, dur=0.9, vel=1.0):
    t = t_(dur); f = mtof(m)
    y = np.sin(2*np.pi*f*t) * np.exp(-t*4.5)
    y += 0.35*np.sin(2*np.pi*f*2.76*t) * np.exp(-t*9.0)
    y += 0.15*np.sin(2*np.pi*f*5.4*t) * np.exp(-t*16.0)
    return fade(y * vel * 0.5)

def pluck(m, dur=0.9, vel=1.0):          # ukulele / kalimba-ish
    t = t_(dur); f = mtof(m)
    y = np.zeros_like(t)
    for k, (a, d) in enumerate([(1, 3.2), (0.55, 4.5), (0.32, 6.0), (0.18, 8.0), (0.09, 11.0)], start=1):
        y += a * np.sin(2*np.pi*f*k*t + 0.3*k) * np.exp(-t*d)
    return fade(lp(y, 5500) * vel * 0.38)

def bass(m, dur=0.7, vel=1.0):
    t = t_(dur); f = mtof(m)
    y = np.sin(2*np.pi*f*t) + 0.25*np.sin(2*np.pi*f*2*t)
    y *= np.exp(-t*3.2) * (1 - np.exp(-t*90))
    return fade(y * vel * 0.55, 0.004, 0.03)

def pad(m, dur=3.0, vel=1.0):
    t = t_(dur); f = mtof(m)
    y = np.sin(2*np.pi*f*t) + 0.4*np.sin(2*np.pi*f*2.003*t) + 0.2*np.sin(2*np.pi*f*0.998*t)
    env = np.minimum(1, t/0.5) * np.minimum(1, (dur - t)/0.6)
    return y * env * vel * 0.14

def shaker(dur=0.09, vel=1.0):
    n = rng.standard_normal(int(dur*SR))
    t = t_(dur)
    return hp(n, 5500) * np.exp(-t*45) * vel * 0.35

def wood(vel=1.0):
    t = t_(0.08)
    y = np.sin(2*np.pi*1650*t) * np.exp(-t*60) + 0.4*np.sin(2*np.pi*2480*t) * np.exp(-t*80)
    return y * vel * 0.3

def kick(vel=1.0):
    t = t_(0.22)
    f = 48 + 90*np.exp(-t*30)
    y = np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t*14)
    return y * vel * 0.55

def reverb(stereo, wet=0.2, rt=1.4):
    n = int(rt*SR)
    t = np.arange(n)/SR
    out = []
    for ch in range(2):
        ir = rng.standard_normal(n) * np.exp(-t*(6.9/rt))
        ir = lp(ir, 6000)
        ir[:int(0.012*SR)] *= np.linspace(0, 1, int(0.012*SR))
        ir /= np.sqrt(np.sum(ir**2))
        out.append(fftconvolve(stereo[ch], ir)[:len(stereo[ch])] * wet + stereo[ch] * (1 - wet*0.4))
    return np.array(out)

class Mix:
    def __init__(self, secs):
        self.n = int(secs*SR)
        self.buf = np.zeros((2, self.n))
    def add(self, t, x, pan=0.0, gain=1.0):
        i = int(t*SR)
        if i >= self.n: return
        x = x[:self.n - i]
        l = np.cos((pan+1)*np.pi/4); r = np.sin((pan+1)*np.pi/4)
        self.buf[0, i:i+len(x)] += x*l*gain*1.4142
        self.buf[1, i:i+len(x)] += x*r*gain*1.4142

def save_wav(path, data):
    data = np.clip(data, -1, 1)
    pcm = (data * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1 if data.ndim == 1 else data.shape[0])
        w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes() if data.ndim == 1 else pcm.T.tobytes())

def norm(x, peak=0.8):
    return x / (np.max(np.abs(x)) + 1e-9) * peak

# ================= EFEK SUARA =================
def sweep(f0, f1, dur, decay):
    t = t_(dur)
    f = f0 * (f1/f0) ** (t/dur)
    return np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t*decay)

def sfx_click():
    y = sweep(520, 1250, 0.11, 26) * 0.9
    y += sweep(1040, 2500, 0.11, 34) * 0.25
    y[:60] += hp(rng.standard_normal(60), 3000) * 0.15
    return norm(fade(y), 0.65)

def sfx_pop():
    y = sweep(320, 880, 0.14, 20) + 0.3 * sweep(640, 1760, 0.14, 28)
    return norm(fade(y), 0.7)

def sfx_whoosh():
    d = 0.42; n = rng.standard_normal(int(d*SR)); t = t_(d)
    out = np.zeros_like(n)
    seg = 40
    for k in range(seg):
        a, b = int(k*len(n)/seg), int((k+1)*len(n)/seg)
        c = 350 * (2600/350) ** (k/seg)
        out[a:b] = bp(n, c*0.7, min(c*1.4, 9000))[a:b]
    env = np.sin(np.pi * t/d) ** 2
    return norm(fade(out * env, 0.01, 0.05), 0.5)

def seq(notes, total, inst, spacing=0.0):
    m = Mix(total); 
    for i, (st, midi, dur, vel) in enumerate(notes):
        m.add(st, inst(midi, dur, vel))
    return m.buf[0]

def sfx_correct():
    m = Mix(1.2)
    for i, n in enumerate([72, 76, 79, 84]):
        m.add(0.07*i, marimba(n, 0.5, 0.9), 0)
        m.add(0.07*i, glock(n+12, 0.9, 0.5), 0)
    m.add(0.28, glock(88, 1.0, 0.45))
    y = reverb(m.buf, 0.25, 0.9)[0]
    return norm(y, 0.8)

def sfx_wrong():
    m = Mix(0.8)
    t = t_(0.3)
    for st, f0, f1 in [(0.0, 330, 290), (0.17, 262, 215)]:
        t = t_(0.34); f = f0 + (f1-f0)*t/0.34
        y = (np.sin(2*np.pi*np.cumsum(f)/SR) + 0.3*np.sin(4*np.pi*np.cumsum(f)/SR)) * np.exp(-t*8)
        m.add(st, fade(y*0.6, 0.004, 0.05))
    return norm(reverb(m.buf, 0.12, 0.5)[0], 0.6)

def sfx_star():
    m = Mix(1.4)
    m.add(0.0, glock(91, 1.2, 1.0)); m.add(0.0, glock(79, 1.2, 0.5))
    for i, n in enumerate([84, 88, 91, 96]):
        m.add(0.05+0.045*i, glock(n, 0.8, 0.55))
    return norm(reverb(m.buf, 0.3, 1.1)[0], 0.8)

def sfx_reward():
    m = Mix(2.2)
    run = [72, 76, 79, 84, 88, 91, 96]
    for i, n in enumerate(run):
        m.add(0.07*i, marimba(n-12, 0.6, 0.7)); m.add(0.07*i, glock(n, 1.2, 0.8))
    for n in [72, 79, 84, 88]:
        m.add(0.6, glock(n+12, 1.4, 0.5)); m.add(0.6, pluck(n, 1.2, 0.8))
    sh = hp(rng.standard_normal(int(1.3*SR)), 6500) * np.exp(-t_(1.3)*3.2) * 0.12
    m.add(0.55, sh)
    return norm(reverb(m.buf, 0.3, 1.5)[0], 0.8)

def sfx_level_complete():
    m = Mix(3.4)
    fan = [(0.0, 72), (0.16, 76), (0.32, 79), (0.48, 84)]
    for st, n in fan:
        m.add(st, marimba(n, 0.6, 1.0)); m.add(st, pluck(n-12, 0.7, 0.8)); m.add(st, glock(n+12, 0.9, 0.5))
    for n in [60, 67, 72, 76, 79, 84]:
        m.add(0.72, pluck(n, 2.0, 0.8)); m.add(0.72, pad(n, 2.4, 1.0))
    m.add(0.72, bass(48, 1.6, 1.0))
    for i, n in enumerate([91, 96, 88, 100]):
        m.add(0.9+0.12*i, glock(n, 1.1, 0.55))
    sh = hp(rng.standard_normal(int(1.8*SR)), 7000) * np.exp(-t_(1.8)*2.4) * 0.12
    m.add(0.7, sh)
    return norm(reverb(m.buf, 0.32, 1.8)[0], 0.8)

def sfx_back():
    y = sweep(900, 450, 0.12, 24) + 0.25 * sweep(1800, 900, 0.12, 30)
    return norm(fade(y), 0.6)

def sfx_pickup():
    m = Mix(0.3)
    m.add(0.0, marimba(79, 0.25, 0.8)); m.add(0.05, marimba(84, 0.25, 0.7))
    return norm(m.buf[0], 0.6)

def sfx_drop():
    m = Mix(0.45)
    m.add(0.0, marimba(67, 0.35, 1.0)); m.add(0.0, bass(48, 0.3, 0.7))
    m.add(0.07, glock(91, 0.3, 0.45))
    return norm(reverb(m.buf, 0.15, 0.5)[0], 0.7)

def sfx_puzzle():
    m = Mix(0.7)
    for i, n in enumerate([76, 79, 83]):
        m.add(0.06*i, marimba(n, 0.4, 0.9)); m.add(0.06*i, glock(n+12, 0.5, 0.35))
    return norm(reverb(m.buf, 0.2, 0.7)[0], 0.75)

def sfx_unlock():
    m = Mix(1.4)
    m.add(0.0, bass(55, 0.3, 0.8))
    for i, n in enumerate([67, 71, 74, 79, 83]):
        m.add(0.09*i, glock(n, 1.0, 0.8)); m.add(0.09*i, pluck(n-12, 0.6, 0.6))
    sh = hp(rng.standard_normal(int(0.8*SR)), 7000) * np.exp(-t_(0.8)*5) * 0.1
    m.add(0.35, sh)
    return norm(reverb(m.buf, 0.3, 1.2)[0], 0.8)

def sfx_minigame_start():
    m = Mix(1.0)
    for i, n in enumerate([72, 79, 84]):
        m.add(0.11*i, marimba(n, 0.4, 0.9)); m.add(0.11*i, pluck(n, 0.5, 0.6))
    m.add(0.36, glock(91, 0.6, 0.6))
    return norm(reverb(m.buf, 0.22, 0.8)[0], 0.75)

def sfx_minigame_complete():
    m = Mix(2.4)
    for i, n in enumerate([72, 76, 79, 84, 79, 84, 88]):
        m.add(0.12*i, marimba(n, 0.5, 0.9)); m.add(0.12*i, glock(n+12, 0.8, 0.4))
    for n in [72, 79, 84, 88]:
        m.add(0.9, pluck(n, 1.4, 0.8)); m.add(0.9, glock(n+12, 1.4, 0.45))
    m.add(0.9, bass(48, 1.2, 0.9))
    return norm(reverb(m.buf, 0.3, 1.4)[0], 0.8)

def sfx_mission_complete():
    m = Mix(1.8)
    for i, n in enumerate([72, 79, 84]):
        m.add(0.1*i, marimba(n, 0.5, 0.95)); m.add(0.1*i, glock(n+12, 0.8, 0.4))
    for n in [67, 72, 76, 84]:
        m.add(0.4, pluck(n, 1.2, 0.7)); m.add(0.4, pad(n, 1.4, 0.8))
    m.add(0.4, glock(96, 1.2, 0.5))
    return norm(reverb(m.buf, 0.28, 1.2)[0], 0.8)

def sfx_hover():
    y = sweep(1500, 1900, 0.05, 55) * 0.7
    return norm(fade(y, 0.003, 0.02), 0.35)

sfx = {"click": sfx_click, "hover": sfx_hover, "pop": sfx_pop, "whoosh": sfx_whoosh, "correct": sfx_correct,
       "wrong": sfx_wrong, "back": sfx_back, "pickup": sfx_pickup, "drop": sfx_drop, "puzzle": sfx_puzzle,
       "unlock": sfx_unlock, "minigame_start": sfx_minigame_start, "minigame_complete": sfx_minigame_complete,
       "mission_complete": sfx_mission_complete, "star": sfx_star, "reward": sfx_reward, "level_complete": sfx_level_complete}
for name, fn in sfx.items():
    y = fn()
    save_wav(f"{OUT}/kj_{name}.wav", y)
    print("sfx", name, round(len(y)/SR, 2), "s")

# ================= MUSIK LATAR =================
def chord_notes(root, kind):
    return [root + i for i in {"maj": (0, 4, 7), "min": (0, 3, 7)}[kind]]

def build_song(bpm, bars, prog, melody, style, name, sec_b_from=8):
    beat = 60.0/bpm
    total = bars*4*beat
    tail = 2.5
    m = Mix(total + tail)
    for b in range(bars):
        root, kind = prog[b]
        t0 = b*4*beat
        tones = chord_notes(root, kind)          # root dalam oktaf 3 (midi ~48-55)
        sectionB = b >= sec_b_from
        if style == "menu":
            # ukulele strum (turun-turun-naik-naik-turun)
            for beat_pos, vel, down in [(0, 1.0, True), (1, 0.75, True), (1.5, 0.55, False), (2.5, 0.6, False), (3, 0.8, True), (3.5, 0.5, False)]:
                order = tones + [tones[0]+12] if down else [tones[0]+12] + tones[::-1]
                for k, n in enumerate(order):
                    m.add(t0 + beat_pos*beat + k*0.014, pluck(n+12, 0.7, vel*0.8), pan=-0.35, gain=0.9)
            m.add(t0, bass(root-12, beat*1.8, 1.0), pan=0); m.add(t0+2*beat, bass(root-12 + (7 if b % 2 else 0), beat*1.6, 0.85), pan=0)
            for k in range(8):
                m.add(t0 + k*0.5*beat, shaker(0.09, 1.0 if k % 2 else 0.6), pan=0.45, gain=0.75)
            m.add(t0 + 1*beat, wood(0.7), pan=0.2); m.add(t0 + 3*beat, wood(0.9), pan=0.2)
            if sectionB:
                m.add(t0, kick(0.8)); m.add(t0 + 2*beat, kick(0.6))
        else:
            for k in range(3):
                m.add(t0, pad(tones[k]+12, 4*beat + 0.5, 1.0), pan=(-0.4, 0.0, 0.4)[k])
            m.add(t0, bass(root-12, beat*3.5, 0.9))
            arp = [0, 1, 2, 1, 2, 1, 2, 1] if not sectionB else [0, 2, 1, 2, 0, 2, 1, 2]
            for k in range(8):
                n = tones[arp[k]] + 12 + (12 if k % 4 == 2 else 0)
                m.add(t0 + k*0.5*beat, marimba(n+0, 0.5, 0.55 if k % 2 == 0 else 0.4), pan=-0.3 + 0.1*(k % 3))
            for k in (1, 3):
                m.add(t0 + k*beat + 0.5*beat, shaker(0.07, 0.5), pan=0.5, gain=0.6)
        for (bt, mn, d) in melody[b]:
            if style == "menu":
                m.add(t0 + bt*beat, marimba(mn, d*beat+0.25, 1.0), pan=0.25, gain=1.0)
                if sectionB:
                    m.add(t0 + bt*beat, glock(mn+12, d*beat+0.3, 0.55), pan=0.5, gain=0.6)
            else:
                m.add(t0 + bt*beat, glock(mn, d*beat+0.5, 0.9), pan=0.3, gain=0.9)
    st = reverb(m.buf, 0.22 if style == "menu" else 0.35, 1.6)
    # lipat ekor reverb ke awal agar loop mulus
    body = st[:, :int(total*SR)].copy()
    tl = st[:, int(total*SR):]
    body[:, :tl.shape[1]] += tl
    body = np.tanh(body * 0.9)
    body = norm(body, 0.45)
    k = int(0.006*SR)
    body[:, :k] *= np.linspace(0, 1, k); body[:, -k:] *= np.linspace(1, 0, k)
    wav = f"/home/claude/audio_gen/{name}.wav"
    save_wav(wav, body)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], check=True)
    print("bgm", name, round(total, 1), "s", round(os.path.getsize(f'{OUT}/{name}.ogg')/1024), "KB")

# midi akar akor (oktaf 3): C=48 D=50 E=52 F=53 G=55 A=57
C, D, E, F, G, A = 48, 50, 52, 53, 55, 57
menu_prog = [(C,"maj"),(G,"maj"),(A,"min"),(F,"maj"),(C,"maj"),(G,"maj"),(F,"maj"),(G,"maj"),
             (F,"maj"),(C,"maj"),(G,"maj"),(A,"min"),(F,"maj"),(C,"maj"),(G,"maj"),(C,"maj")]
menu_mel = [
 [(0,76,1),(1,79,.5),(1.5,81,.5),(2,79,1),(3,76,1)],
 [(0,74,1),(1,76,.5),(1.5,79,.5),(2,74,2)],
 [(0,76,1),(1,81,.5),(1.5,79,.5),(2,76,1),(3,72,1)],
 [(0,77,1.5),(1.5,76,.5),(2,74,1),(3,72,1)],
 [(0,76,.5),(.5,79,.5),(1,84,1),(2,81,1),(3,79,1)],
 [(0,79,1),(1,74,.5),(1.5,79,.5),(2,83,1.5),(3.5,81,.5)],
 [(0,81,1),(1,77,.5),(1.5,79,.5),(2,81,1),(3,77,1)],
 [(0,74,1),(1,79,1),(2,79,2)],
 [(0,81,.5),(.5,84,.5),(1,81,1),(2,77,1),(3,81,1)],
 [(0,79,.5),(.5,84,.5),(1,79,1),(2,76,2)],
 [(0,83,1),(1,79,.5),(1.5,74,.5),(2,79,1),(3,83,1)],
 [(0,81,1.5),(1.5,79,.5),(2,76,1),(3,81,1)],
 [(0,77,.5),(.5,81,.5),(1,84,1),(2,81,1),(3,77,1)],
 [(0,76,.5),(.5,79,.5),(1,84,1),(2,79,1),(3,76,1)],
 [(0,74,1),(1,79,.5),(1.5,83,.5),(2,86,1),(3,83,1)],
 [(0,84,2),(2,79,1),(3,76,1)],
]
build_song(100, 16, menu_prog, menu_mel, "menu", "kj_bgm_menu")

g = {"G": 55, "E": 52, "C": 48, "D": 50}   # E (oktaf 3) = 52 -> Em
game_prog = [(g["G"],"maj"),(g["E"],"min"),(g["C"],"maj"),(g["D"],"maj")]*2 + \
            [(g["E"],"min"),(g["C"],"maj"),(g["G"],"maj"),(g["D"],"maj"),(g["E"],"min"),(g["C"],"maj"),(g["D"],"maj"),(g["G"],"maj")]
game_mel = [
 [(0,83,2),(2,81,1),(3,79,1)], [(0,76,1),(1,79,1),(2,83,2)], [(0,84,1.5),(1.5,83,.5),(2,79,2)], [(0,78,1),(1,81,1),(2,78,2)],
 [(0,79,1),(1,83,1),(2,86,2)], [(0,83,1),(1,79,1),(2,76,2)], [(0,84,1),(1,79,1),(2,76,1),(3,79,1)], [(0,78,2),(2,74,2)],
 [(0,83,1),(1,86,1),(2,83,2)], [(0,84,1),(1,79,1),(2,84,2)], [(0,83,1.5),(1.5,81,.5),(2,79,2)], [(0,81,1),(1,78,1),(2,74,2)],
 [(0,79,1),(1,83,1),(2,81,1),(3,79,1)], [(0,76,1),(1,79,1),(2,84,2)], [(0,78,1),(1,81,1),(2,86,1),(3,81,1)], [(0,79,3)],
]
build_song(88, 16, game_prog, game_mel, "game", "kj_bgm_gameplay")
