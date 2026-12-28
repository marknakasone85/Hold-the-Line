"""The trailer, beat by beat (100 BPM: a beat is 0.6 s). shot = the take, t = seconds into it, b = beats on the screen.
cap: [text (| = new line, *gold*), from beat, to beat, size, height, how]"""
P = [("v%d" % i) for i in range(1, 14)]
def title(tall):
    if tall: return {"small": [["JACOB’S WAR FRONT", 0, 9, 74, 0.348, 0.08]], "cap": [["*HOLD|THE LINE*", 0, 9, 230, 0.50, "slam"]]}
    return {"small": [["JACOB’S WAR FRONT", 0, 9, 78, 0.355, 0.12]], "cap": [["*HOLD THE LINE*", 0, 9, 250, 0.52, "slam"]]}

WIDE = [
    # ---- the hook
    {"shot": "team", "t": 0.55, "b": 3, "zoom": (1.0, 1.04), "cap": [["A FIRE TEAM OF *FOUR.*", 0, 3]], "shake": [[0.3, 14], [1.75, 12]], "gain": 0.9},
    {"shot": "donkey", "t": 0.72, "b": 4, "zoom": (1.0, 1.07), "punch": 1, "cap": [["AND A *DONKEY.*", 0, 4]], "shake": [[0.3, 16]], "gain": 0.9},
    {"shot": None, "b": 1},
    dict({"shot": "bridge", "t": 0.95, "b": 5, "zoom": (1.0, 1.06), "flash": 0.42, "dim": 0.22, "shake": [[0, 20], [1.4, 10], [2.6, 10]], "gain": 0.8}, **title(False)),
    # ---- all over the world
] + [{"shot": {"v10": "bridge", "v11": "train"}.get(p, p), "t": {"v10": 0.48, "v11": 0.05}.get(p, 0.45), "b": 0.5 if i < 12 else 1.0, "zoom": (1.03, 1.05), "gain": 0.35, "cap": [["*13* MISSIONS.|ALL OVER THE WORLD.", 0, 2, 112, 0.76, "pop" if i == 0 else "hold"]]} for i, p in enumerate(P)] + [
    {"shot": "fight3", "t": 0.55, "b": 2.5, "zoom": (1.0, 1.03), "punch": 1, "gain": 0.75},
    {"shot": "fight1", "t": 0.45, "b": 2.5, "zoom": (1.0, 1.03), "gain": 0.75},
    {"shot": "train", "t": 0.9, "b": 7, "zoom": (1.0, 1.05), "flash": 0.28, "shake": [[0, 12], [1, 8], [2, 8], [3, 8]], "gain": 0.85, "cap": [["TAKE THE TRAIN.", 0, 3.4], ["ALL THE WAY *DOWN.*", 3.5, 7]]},
    # ---- the animals
    {"shot": "wild2", "t": 1.35, "b": 2, "zoom": (1.30, 1.40), "at": (0.50, 0.62), "punch": 1, "gain": 0.8, "shake": [[0.2, 10], [1.2, 10]], "cap": [["EVERY MISSION|HAS AN *ANIMAL.*", 0, 2, 112, 0.76]]},
    {"shot": "wild", "t": 3.1, "b": 2, "zoom": (1.0, 1.04), "gain": 0.8, "shake": [[0.3, 18]], "cap": [["EVERY MISSION|HAS AN *ANIMAL.*", 0, 2, 112, 0.76, "hold"]]},
    {"shot": "spit", "t": 0.35, "b": 3, "zoom": (1.12, 1.22), "at": (0.45, 0.45), "to": (0.55, 0.42), "gain": 1.0, "cap": [["CARMEN *SPITS.*", 0, 3]]},
    {"shot": "kick", "t": 0.40, "b": 3, "zoom": (1.0, 1.08), "gain": 1.0, "shake": [[1.3, 12]], "cap": [["MATILDA *KICKS.*", 0, 3]]},
    {"shot": "bear", "t": 0.25, "b": 3.5, "zoom": (1.0, 1.08), "gain": 0.9, "cap": [["SNOWBALL *SAYS HELLO.*", 0, 3.5]]},
    {"shot": "push", "t": 1.6, "b": 4, "zoom": (1.0, 1.05), "gain": 0.9, "shake": [[2.9, 14]], "cap": [["LOTUS *PARKS TRUCKS.*", 0, 4]]},
    {"shot": "slap", "t": 0.8, "b": 6.5, "zoom": (1.12, 1.24), "at": (0.58, 0.60), "gain": 1.1, "shake": [[4.0, 30]], "cap": [["AND FLASH IS A *SLOTH.*", 0, 3.7], ["*SLAP!*", 4.0, 6.5, 250, 0.20, "slam"]]},
    # ---- the monsters
    {"shot": "lizard", "t": 0.0, "b": 4, "speed": 0.8, "zoom": (1.0, 1.08), "at": (0.55, 0.4), "gain": 0.8, "soft": 1, "cap": [["THOSE AREN’T *ROCKS.*", 0.8, 4]]},
    {"shot": "lizard", "t": 2.3, "b": 4, "speed": 1.25, "zoom": (1.0, 1.10), "at": (0.5, 0.4), "gain": 0.9},
    {"shot": "ape", "t": 2.95, "b": 3, "zoom": (1.0, 1.05), "flash": 0.36, "shake": [[0.9, 22]], "gain": 0.9, "cap": [["*8* GIANT MONSTERS.", 0, 3]]},
    {"shot": "worm", "t": 3.55, "b": 3, "zoom": (1.0, 1.10), "at": (0.5, 0.4), "shake": [[0.6, 16]], "gain": 0.9},
    {"shot": "golem", "t": 3.6, "b": 1.5, "zoom": (1.05, 1.12), "at": (0.42, 0.4), "gain": 0.8},
    {"shot": "snake", "t": 7.0, "b": 1.5, "zoom": (1.25, 1.35), "at": (0.5, 0.45), "gain": 0.8},
    {"shot": "moth", "t": 5.2, "b": 3, "zoom": (1.0, 1.08), "gain": 0.9},
    {"shot": "crane", "t": 5.7, "b": 1.5, "speed": 1.3, "zoom": (1.0, 1.05), "gain": 0.9, "cap": [["“MORE *CARGO* DETECTED.”", 0, 1.5]]},
    {"shot": "crane", "t": 9.8, "b": 2.5, "speed": 1.2, "zoom": (1.0, 1.05), "gain": 0.9, "cap": [["“MORE *CARGO* DETECTED.”", 0, 2.5, 0, 0, "hold"]]},
    {"shot": "dragon", "t": 6.6, "b": 4, "speed": 1.1, "zoom": (1.0, 1.04), "gain": 1.0, "shake": [[3.4, 14]]},
    # ---- with friends, for nothing
    {"shot": "squad", "t": 0.5, "b": 3.5, "zoom": (1.0, 1.04), "gain": 0.7, "flash": 0.25, "cap": [["PLAY TOGETHER|ON THE SAME *WI-FI.*", 0, 3.5, 104, 0.76]]},
    {"shot": "fight2", "t": 1.4, "b": 2.5, "zoom": (1.0, 1.02), "gain": 0.7, "cap": [["NO ADS. NO ACCOUNTS. *FREE.*", 0, 2.5]]},
    # ---- and home
    {"shot": "bye_barnaby", "t": 5.95, "b": 4, "zoom": (1.0, 1.05), "at": (0.55, 0.5), "gain": 0.5, "soft": 1, "cap": [["THE ANIMALS *ALWAYS COME HOME.*", 0, 4]]},
    {"shot": "bye_barnaby", "t": 8.4, "b": 3, "zoom": (1.35, 1.45), "at": (0.62, 0.5), "gain": 0.5, "cap": [["“He ate the ribbon.”", 0.3, 3]]},
    {"shot": "v13", "t": 0.5, "b": 8, "zoom": (1.0, 1.05), "dim": (0.0, 0.30), "gain": 0.4, "fadeout": 14, "flash": 0.25,
        "small": [["JACOB’S WAR FRONT", 0, 9, 76, 0.265, 0.12], ["Mac, Windows and Linux. Link below.", 1.8, 9, 60, 0.745, 0.02], ["Made at home with my kids.", 2.6, 9, 50, 0.83, 0.02]],
        "cap": [["*HOLD THE LINE*", 0, 9, 230, 0.42, "slam"], ["FREE DOWNLOAD", 1.0, 9, 92, 0.63]]},
]

TALLS = [
    {"shot": "team", "t": 0.55, "b": 2.5, "zoom": (1.0, 1.04), "cap": [["A FIRE TEAM|OF *FOUR.*", 0, 2.5]], "shake": [[0.3, 12]], "gain": 0.9},
    {"shot": "donkey", "t": 0.72, "b": 3.5, "zoom": (1.0, 1.07), "punch": 1, "cap": [["AND A|*DONKEY.*", 0, 3.5, 150]], "shake": [[0.3, 14]], "gain": 0.9},
    dict({"shot": "train", "t": 0.9, "b": 4, "zoom": (1.0, 1.06), "flash": 0.42, "dim": 0.18, "shake": [[0, 16], [1, 8], [2, 8]], "gain": 0.8}, **title(True)),
    {"shot": "spit", "t": 0.35, "b": 3, "zoom": (1.0, 1.06), "cap": [["CARMEN|*SPITS.*", 0, 3]]},
    {"shot": "kick", "t": 0.40, "b": 3, "zoom": (1.0, 1.06), "shake": [[1.3, 12]], "cap": [["MATILDA|*KICKS.*", 0, 3]]},
    {"shot": "slap", "t": 1.1, "b": 6, "zoom": (1.0, 1.10), "gain": 1.1, "shake": [[3.5, 24]], "cap": [["FLASH IS|A *SLOTH.*", 0, 3.2], ["*SLAP!*", 3.5, 6, 300, 0.22, "slam"]]},
    {"shot": "lizard", "t": 0.0, "b": 3.5, "speed": 0.9, "zoom": (1.0, 1.08), "gain": 0.8, "soft": 1, "cap": [["THOSE AREN’T|*ROCKS.*", 0.7, 3.5]]},
    {"shot": "ape", "t": 2.95, "b": 3, "zoom": (1.0, 1.05), "flash": 0.36, "shake": [[0.9, 18]], "gain": 0.9, "cap": [["*8* GIANT|MONSTERS.", 0, 3]]},
    {"shot": "worm", "t": 3.55, "b": 2.5, "zoom": (1.0, 1.08), "shake": [[0.6, 14]], "gain": 0.9},
    {"shot": "dragon", "t": 6.6, "b": 4, "speed": 1.1, "zoom": (1.0, 1.04), "gain": 1.0},
    {"shot": "bye_barnaby", "t": 5.95, "b": 6, "zoom": (1.0, 1.10), "gain": 0.5, "soft": 1, "cap": [["THE ANIMALS|ALWAYS|*COME HOME.*", 0, 3.2, 112, 0.70], ["“He ate|the ribbon.”", 3.4, 6]]},
    {"shot": "v13", "t": 0.5, "b": 8, "zoom": (1.0, 1.05), "dim": (0.0, 0.30), "gain": 0.4, "fadeout": 14, "flash": 0.25,
        "small": [["JACOB’S WAR FRONT", 0, 9, 74, 0.218, 0.08], ["Mac, Windows and Linux", 1.8, 9, 56, 0.655, 0.02], ["Made at home with my kids.", 2.6, 9, 46, 0.70, 0.02]],
        "cap": [["*HOLD|THE LINE*", 0, 9, 230, 0.37, "slam"], ["FREE|DOWNLOAD", 1.0, 9, 120, 0.565]]},
]
L_END_W = sum(c["b"] for c in WIDE[:-1]); L_END_T = sum(c["b"] for c in TALLS[:-1])
_b = [0.0]
for c in WIDE: _b.append(_b[-1] + c["b"])
EYE_W = _b[[c["shot"] for c in WIDE].index("lizard")]; BYE_W = _b[[c["shot"] for c in WIDE].index("bye_barnaby")]
_t = [0.0]
for c in TALLS: _t.append(_t[-1] + c["b"])
EYE_T = _t[[c["shot"] for c in TALLS].index("lizard")]; BYE_T = _t[[c["shot"] for c in TALLS].index("bye_barnaby")]
# the music: [layer, the beat of the film where its bar 1 is, [(beat, loudness), ...]]
def score(o, eye, drop, bye, end, first):
    return [
        ["battle_bed", o, [(0, 0.9), (first - 1, 0.9), (first - 0.9, 0.0), (first, 0.8), (end, 0.8), (end + 1, 0.0)]],
        ["battle_pulse", o, [(0, 0.8), (first - 1, 0.8), (first - 0.9, 0.0), (first, 0.8), (eye, 0.8), (eye + 0.2, 0.25), (drop - 0.2, 0.5), (drop, 0.9), (bye, 0.9), (bye + 0.5, 0.45), (end, 0.4), (end + 1, 0.0)]],
        ["battle_drums", o, [(0, 0.0), (first - 0.05, 0.0), (first, 0.85), (eye - 0.05, 0.85), (eye, 0.0), (drop - 3, 0.0), (drop - 0.1, 0.8), (drop, 0.95), (bye - 0.05, 0.95), (bye, 0.0)]],
        ["battle_brass", o, [(0, 0.0), (first - 0.05, 0.0), (first, 0.75), (eye - 0.05, 0.75), (eye, 0.0), (drop - 0.05, 0.0), (drop, 0.85), (bye - 0.05, 0.85), (bye, 0.0)]],
        ["sting_victory", end, [(end - 0.1, 0.0), (end, 0.8), (end + 8, 0.8)]],
    ]
MUSIC_WIDE = score(0, EYE_W, EYE_W + 8, BYE_W, L_END_W, 8)
MUSIC_TALL = score(EYE_T + 3.5 - 64, EYE_T, EYE_T + 3.5, BYE_T, L_END_T, 6)
EXTRA_WIDE = EXTRA_TALL = []
if __name__ == "__main__":
    print("wide", _b[-1], "beats", _b[-1] * .6, "s; eye", EYE_W, "bye", BYE_W, "end", L_END_W); print("tall", _t[-1], _t[-1] * .6, "eye", EYE_T, "bye", BYE_T, "end", L_END_T)
