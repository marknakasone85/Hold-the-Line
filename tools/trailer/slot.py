"""slot.py take <pid> | slot.py free <n>: one of the two filming places on this Mac, /tmp/game-film-1 and -2 (the Goat War session's queue, 2026-12-28)."""
import os, sys, time
D = "/tmp/game-film-%d"
def alive(pid):
    try: os.kill(pid, 0); return True
    except ProcessLookupError: return False
    except PermissionError: return True
def owner(n):
    try: return open(D % n + "/owner").read()
    except OSError: return ""
if sys.argv[1] == "take":
    t0 = time.time()
    while time.time() - t0 < 1200:
        for n in (1, 2):
            mine = "Hold the Line %s %s" % (sys.argv[2], time.strftime("%H:%M:%S"))
            try: os.mkdir(D % n)
            except FileExistsError:
                o = owner(n); pids = [int(w) for w in o.replace("=", " ").replace(":", " ").split() if w.isdigit() and int(w) > 99]
                if not pids or any(alive(p) for p in pids): continue          # in use (or no pid to be read: leave it)
            open(D % n + "/owner", "w").write(mine); print(n); sys.exit(0)
        time.sleep(5)
    print(0); sys.exit(1)
n = int(sys.argv[2])
if owner(n).startswith("Hold the Line"):
    os.remove(D % n + "/owner"); os.rmdir(D % n)
