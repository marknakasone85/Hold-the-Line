"""cut.py wide|tall [--draft] : cuts the trailer on the beat (100 BPM = 18 pictures a beat at 30 a second), captions, the game's own sound and music."""
import sys, re, os, glob, subprocess, json, math
import numpy as np, cv2
from multiprocessing import Pool
cv2.setNumThreads(2)
from PIL import Image, ImageDraw, ImageFont, ImageFilter
T = os.environ["TRAILER"]; RAW = T + "/raw"
FF = next((f for f in ("/opt/homebrew/opt/ffmpeg-full/bin/ffmpeg",) if os.path.exists(f)), "ffmpeg")
KIND = sys.argv[1]; TALL = KIND == "tall"; DRAFT = "--draft" in sys.argv
FW, FH = (1080, 1920) if TALL else (1920, 1080)
Q = 0.5 if DRAFT else 1.0          # a draft is half the size
W, H = int(FW * Q), int(FH * Q)
FPS = 30; BEAT = 18; SR = 48000
GOLD = (255, 208, 92); WHITE = (255, 255, 255)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from story import WIDE, TALLS          # the story: what comes when
STORY = TALLS if TALL else WIDE

# ---------------------------------------------------------------- the takes
def takes():
    out = {}
    pre = "T_" if TALL else "W_"
    files = sorted(glob.glob(RAW + "/*.log"), key=os.path.getmtime)
    for good in (False, True):                      # rough ones first, the real ones replace them
        for f in files:
            n = os.path.basename(f)[:-4]
            if n.startswith(pre) != good or (not good and re.match("[WT]_", n)): continue
            avi = f"{RAW}/{n}.avi"
            if not os.path.exists(avi): continue
            for m in re.finditer(r"^ROLL (\S+) (\d+)$", open(f, errors="replace").read(), re.M):
                key = n[2:] if m[1] == "view" and good else m[1]
                e = re.search(rf"^CUT {m[1]} (\d+)$", open(f, errors="replace").read(), re.M)
                if e and not (good and key in out and out[key][4] and n[2:] != key and os.path.basename(out[key][0])[2:-4] == key):          # (a take of its own beats one from a longer film)
                    out[key] = (avi, int(m[2]), int(e[1]), round(cv2.VideoCapture(avi).get(cv2.CAP_PROP_FPS)), good)
    return out
TAKES = takes()

class Reader:
    def __init__(s, path): s.c = cv2.VideoCapture(path); s.i = 0; s.last = None; s.n = int(s.c.get(cv2.CAP_PROP_FRAME_COUNT))
    def get(s, i):
        i = max(0, min(i, s.n - 1))
        if s.last is not None and i == s.i - 1: return s.last
        if i < s.i or i > s.i + 40: s.c.set(cv2.CAP_PROP_POS_FRAMES, i); s.i = i
        while s.i <= i:
            ok, f = s.c.read() if s.i == i else (s.c.grab(), None)
            s.i += 1
            if not ok: break
            if f is not None: s.last = f
        return s.last

# ---------------------------------------------------------------- words
FONTS = {"big": ("/System/Library/Fonts/Avenir Next Condensed.ttc", "Heavy"), "mid": ("/System/Library/Fonts/Avenir Next Condensed.ttc", "Demi Bold")}
_f = {}
def font(kind, px):
    if (kind, px) not in _f:
        path, want = FONTS[kind]
        for i in range(24):
            try: ft = ImageFont.truetype(path, px, index=i)
            except OSError: break
            if ft.getname()[1] == want: _f[(kind, px)] = ft; break
        else: raise SystemExit("no font " + want)
    return _f[(kind, px)]

def words(lines, px, kind="big", space=0.0):
    """lines: [[(text, colour), ...], ...] -> RGBA picture with a soft dark glow behind it, so it can be read on anything."""
    ft = font(kind, px); gap = int(px * 1.02); pad = int(px * 0.6)
    def wide(t): return sum(ft.getlength(c) + space * px for c in t) if space else ft.getlength(t)
    ws = [sum(wide(t) for t, _ in l) for l in lines]
    im = Image.new("RGBA", (int(max(ws)) + 2 * pad, gap * len(lines) + 2 * pad), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for r, l in enumerate(lines):
        x = (im.width - ws[r]) / 2; y = pad + r * gap - px * 0.12
        for t, c in l:
            if space:
                for ch in t: d.text((x, y), ch, font=ft, fill=c + (255,)); x += ft.getlength(ch) + space * px
            else: d.text((x, y), t, font=ft, fill=c + (255,)); x += ft.getlength(t)
    a = im.getchannel("A"); sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    glow = a.filter(ImageFilter.GaussianBlur(px * 0.13)).point(lambda v: min(255, int(v * 1.5)))
    hard = a.filter(ImageFilter.MaxFilter(2 * max(1, px // 34) + 1)).filter(ImageFilter.GaussianBlur(px * 0.012))
    sh.putalpha(Image.fromarray(np.maximum((np.asarray(glow) * 0.75).astype(np.uint8), (np.asarray(hard) * 0.9).astype(np.uint8))))
    sh.alpha_composite(im)
    return np.asarray(sh).astype(np.float32)

def parse(t):
    """"A FIRE TEAM|OF *FOUR.*" -> two lines, the words between stars in gold (also over the end of a line)."""
    out, gold = [], False
    for l in t.split("|"):
        row = []
        for i, p in enumerate(l.split("*")):
            if i: gold = not gold
            if p: row.append((p, GOLD if gold else WHITE))
        out.append(row)
    return out

def paste(img, pic, cx, cy, scale=1.0, alpha=1.0):
    if alpha <= 0.0: return
    h, w = pic.shape[:2]; nw, nh = max(1, int(w * scale)), max(1, int(h * scale))
    if scale != 1.0: pic = cv2.resize(pic, (nw, nh), interpolation=cv2.INTER_LINEAR)
    x, y = int(cx - nw / 2), int(cy - nh / 2)
    x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + nw), min(H, y + nh)
    if x0 >= x1 or y0 >= y1: return
    p = pic[y0 - y:y1 - y, x0 - x:x1 - x]; a = cv2.merge([p[..., 3] * (alpha / 255.0)] * 3)
    img[y0:y1, x0:x1] = img[y0:y1, x0:x1] * (1 - a) + cv2.cvtColor(p[..., :3], cv2.COLOR_RGB2BGR) * a

def fit(t, px, share):                              # never wider than its share of the picture
    ft = font("big", px); w = max(sum(ft.getlength(a) for a, _ in l) for l in parse(t))
    return int(px * min(1.0, share * W / w))

# ---------------------------------------------------------------- pictures
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
VIG = cv2.merge([(1.0 - 0.30 * np.clip(((XX / W - .5) ** 2 + (YY / H - .5) ** 2) * 2.0 - 0.12, 0, 1)).astype(np.float32)] * 3)
SAT, CON = 1.08, 1.05
MAT = np.float32([[CON * ((1 - SAT) / 3 + (SAT if r == c else 0)) for c in range(3)] + [120.0 - 118.0 * CON] for r in range(3)])
def frame(rd, idx, z, cx, cy):
    f = rd.get(idx)
    if f is None: return np.zeros((H, W, 3), np.uint8)
    h, w = f.shape[:2]; s = max(W / w, H / h) * z
    vw, vh = W / s, H / s
    x = min(max(cx * w - vw / 2, 0), w - vw); y = min(max(cy * h - vh / 2, 0), h - vh)
    M = np.float32([[s, 0, -x * s], [0, s, -y * s]])
    return cv2.warpAffine(f, M, (W, H), flags=cv2.INTER_AREA if s < 1 else cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)

def scene(job):
    """One scene of the story -> its own little film (they run side by side)."""
    n_, c, t0, k = job
    out = f"{T}/seg/{KIND}{'_d' if DRAFT else ''}_{n_:02d}.mp4"
    enc = subprocess.Popen([FF, "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgr24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-preset", "veryfast" if DRAFT else "medium", "-crf", "22" if DRAFT else "15",
                            "-threads", "2", "-g", "30", "-bf", "0", "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-pix_fmt", "yuv420p", "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709", "-video_track_timescale", "15360", out], stdin=subprocess.PIPE)
    tk = TAKES.get(c["shot"]) if c["shot"] else None
    rd = Reader(tk[0]) if tk else None
    sp = c.get("speed", 1.0); z0, z1 = c.get("zoom", (1.0, 1.05)); cx, cy = c.get("at", (0.5, 0.5)); cx1, cy1 = c.get("to", (cx, cy))
    caps = []
    for q in c.get("cap", []):                  # [text, from beat, to beat, size, y, how]
        t, b0, b1 = q[0], q[1], q[2]; px = (q[3] if len(q) > 3 and q[3] else (118 if TALL else 112)) * Q
        y = q[4] if len(q) > 4 and q[4] else (0.70 if TALL else 0.80); how = q[5] if len(q) > 5 else "pop"
        px = fit(t, int(px), 0.88 if TALL else 0.86); caps.append((words(parse(t), px), round(b0 * BEAT), round(b1 * BEAT), y, how))
    for q in c.get("small", []):
        caps.append((words(parse(q[0]), int(q[3] * Q), "mid", q[5] if len(q) > 5 else 0.06), round(q[1] * BEAT), round(q[2] * BEAT), q[4], "fade"))
    for i in range(k):
        u = i / max(1, k - 1); e = u * u * (3 - 2 * u); z = z0 + (z1 - z0) * u
        if c.get("punch"): z *= 1.0 + 0.10 * math.exp(-i / 2.6)
        sx = sy = 0.0
        for s0, amp in c.get("shake", []):
            d = i - s0 * BEAT
            if d >= 0: a = amp * math.exp(-d / 7.0); sx += a * math.sin(d * 2.3) / FW; sy += a * math.cos(d * 2.9) / FH; z = max(z, 1.0 + 2.2 * amp / FW)
        img = frame(rd, round(tk[1] + (c["t"] + i / FPS * sp) * tk[3]), z, cx + (cx1 - cx) * e + sx, cy + (cy1 - cy) * e + sy) if rd else np.zeros((H, W, 3), np.uint8)
        dim = c.get("dim", 0.0)
        if isinstance(dim, tuple): dim = dim[0] + (dim[1] - dim[0]) * min(1.0, i / 12.0)
        img = cv2.multiply(cv2.transform(img.astype(np.float32), MAT) if rd else img.astype(np.float32), VIG, scale=1.0 - dim)
        if c.get("flash") and i < 7: img += 255.0 * c["flash"] * (1 - i / 7.0) ** 2
        np.clip(img, 0, 255, out=img)
        for pic, a0, a1, y, how in caps:
            if a0 <= i < a1:
                j = i - a0; left = a1 - i
                if how == "pop": sc = 1.0 + 0.32 * math.exp(-j / 1.7) * math.cos(j * 0.75) + 0.0006 * j; al = min(1.0, (j + 1) / 2.0)
                elif how == "slam": sc = 1.0 + 0.62 * math.exp(-j / 1.8) + 0.0011 * j; al = min(1.0, (j + 1) / 2.0)
                elif how == "hold": sc = 1.0; al = 1.0
                else: sc = 1.0; al = min(1.0, (j + 1) / 7.0)
                if c.get("soft"): al *= min(1.0, left / 6.0)
                if how == "pop": sc = min(sc, max(1.0, 0.985 * W / (np.count_nonzero(pic[..., 3].max(axis=0) > 200) + 1)))          # never wider than the picture
                paste(img, pic, W / 2, y * H, sc, al)
        if c.get("fadeout") and k - i <= c["fadeout"]: img *= (k - i - 1) / c["fadeout"]
        enc.stdin.write(img.astype(np.uint8).tobytes())
    enc.stdin.close(); assert enc.wait() == 0, out
    return out


def build():
    total = sum(c["b"] for c in STORY); n = round(total * BEAT)
    print(f"{KIND}: {total} beats, {n} pictures, {n / FPS:.2f} s"); os.makedirs(T + "/seg", exist_ok=True)
    jobs = []; sounds = []; plan = []; missing = set(); beat = 0.0; pos = 0
    for nn, c in enumerate(STORY):
        k = round((beat + c["b"]) * BEAT) - pos; beat += c["b"]
        tk = TAKES.get(c["shot"]) if c["shot"] else None
        if c["shot"] and tk is None: missing.add(c["shot"])
        if tk:
            last = tk[1] + (c["t"] + k / FPS * c.get("speed", 1.0)) * tk[3]
            if last > tk[2] + 2: print(f"  ! {c['shot']} at {c['t']} runs {(last - tk[2]) / tk[3]:.2f} s over its end")
            if c.get("gain", 1.0) > 0: sounds.append((pos / FPS, tk[0], tk[1] / tk[3] + c["t"], k / FPS, c.get("gain", 1.0), c.get("tail", 0.0)))
        jobs.append((nn, c, pos, k)); plan.append({"shot": c["shot"], "f0": pos, "n": k, "real": bool(tk and tk[4])}); pos += k
    only = [int(x) for a in sys.argv for x in a[7:].split(",") if a.startswith("--only=")]
    with Pool(5) as p: segs = p.map(scene, [j for j in sorted(jobs, key=lambda j: -j[3]) if not only or j[0] in only], chunksize=1)
    segs = [f"{T}/seg/{KIND}{'_d' if DRAFT else ''}_{j[0]:02d}.mp4" for j in jobs]
    open(f"{T}/seg/{KIND}.txt", "w").write("".join(f"file '{s}'\n" for s in segs))
    out = f"{T}/out_{KIND}_picture.mp4"
    subprocess.run([FF, "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{T}/seg/{KIND}.txt", "-c", "copy", out], check=True)
    json.dump(plan, open(f"{T}/plan_{KIND}.json", "w"))
    if missing: print("  missing takes:", ", ".join(sorted(missing)))
    rough = sorted({p["shot"] for p in plan if p["shot"] and not p["real"]} - missing)
    if rough: print("  still the rough take:", ", ".join(rough))
    return out, sounds, pos / FPS, total

# ---------------------------------------------------------------- sound
def pcm(path, a=0.0, d=None):
    cmd = [FF, "-v", "error", "-ss", f"{a:.4f}"] + (["-t", f"{d:.4f}"] if d else []) + ["-i", path, "-vn", "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).reshape(-1, 2).copy()

def ramp(points, n):                                 # [(beat, gain), ...] -> a gain for every sample
    x = np.array([p[0] for p in points]) * BEAT / FPS * SR
    return np.interp(np.arange(n), x, [p[1] for p in points]).astype(np.float32)[:, None]

def mix(sounds, secs):
    from story import MUSIC_WIDE, MUSIC_TALL, EXTRA_WIDE, EXTRA_TALL
    M = MUSIC_TALL if TALL else MUSIC_WIDE; n = int(secs * SR)
    fx = np.zeros((n + SR, 2), np.float32)
    for at, path, a, d, gain, tail in sounds:
        s = pcm(path, a, d + tail); m = min(len(s), n + SR - int(at * SR)); s = s[:m]
        fi, fo = min(240, m), min(int(SR * max(0.03, tail)), m)
        s[:fi] *= np.linspace(0, 1, fi)[:, None]; s[m - fo:] *= np.linspace(1, 0, fo)[:, None]
        fx[int(at * SR):int(at * SR) + m] += s * gain
    fx = fx[:n]
    music = np.zeros((n, 2), np.float32)
    for layer, start, points in M:
        s = pcm(f"{T}/music/{layer}.wav"); i0 = int(start * BEAT / FPS * SR)
        if layer.startswith("battle"):
            s = np.tile(s, (4, 1)); s = s[-i0:] if i0 < 0 else s; i0 = max(0, i0)
        m = min(n - i0, len(s)); b = np.zeros((n, 2), np.float32); b[i0:i0 + m] = s[:m]; music += b * ramp(points, n)
    # the sound of the game first, the music a little lower while something big happens
    env = np.abs(fx).max(axis=1); k = int(SR * 0.05); env = np.convolve(env, np.ones(k) / k, "same"); duck = 1.0 - 0.45 * np.clip((env - 0.10) / 0.35, 0, 1)
    k2 = int(SR * 0.12); duck = np.convolve(np.pad(duck, k2, mode="edge"), np.ones(k2) / k2, "same")[k2:-k2]
    y = music * duck[:, None] + fx
    y = np.tanh(y * 1.05) * 0.93                      # (soft, instead of clipping)
    f = int(SR * 0.7); y[-f:] *= np.linspace(1, 0, f)[:, None]
    wav = f"{T}/out_{KIND}.f32"; y.astype(np.float32).tofile(wav)
    for nm, q in (("music", music), ("game", fx), ("both", y)): print(f"  {nm}: rms {20 * np.log10(np.sqrt((q ** 2).mean()) + 1e-9):.1f} dB, peak {np.abs(q).max():.2f}")
    return wav

def main():
    pic, sounds, secs, total = build()
    wav = mix(sounds, secs)
    a = ["-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", wav]
    r = subprocess.run([FF, "-hide_banner", "-nostats"] + a + ["-af", "loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json", "-f", "null", "-"], capture_output=True, text=True).stderr
    j = json.loads(r[r.rindex("{"):r.rindex("}") + 1])
    ln = f"loudnorm=I=-14:TP=-1.5:LRA=11:measured_I={j['input_i']}:measured_TP={j['input_tp']}:measured_LRA={j['input_lra']}:measured_thresh={j['input_thresh']}:offset={j['target_offset']}:linear=false"
    out = f"{T}/trailer_{KIND}{'_draft' if DRAFT else ''}.mp4"
    subprocess.run([FF, "-v", "error", "-y", "-i", pic] + a + ["-map", "0:v", "-map", "1:a", "-c:v", "copy", "-af", ln, "-ar", str(SR), "-c:a", "aac", "-b:a", "256k", "-shortest", "-movflags", "+faststart", out], check=True)
    print(out, f"{os.path.getsize(out) / 1e6:.1f} MB")
if __name__ == "__main__": main()
