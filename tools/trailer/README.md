# How the trailer is made

Everything in it is the game: `scripts/dev/trailer.gd` puts the camera and the actors in place and films with Godot's movie mode (no window comes up, no
sound in the room), `story.py` says what comes when (100 beats a minute, a beat is 18 pictures), `cut.py` cuts it, writes the captions and mixes the
game's own sound and music.

1. A **copy** of the project to film from (never the one being edited), once per picture size: `shoot.sh` makes it. `TRAILER=<a working folder>` is where
   everything goes (several GB).
2. `takes.sh W all` (wide, 1920x1080) and `takes.sh T all` (upright, 1080x1920): one take a scene, `takes.sh W kick spit` for some of them.
   `TURNS=1` waits for one of two places in `/tmp/game-film-1` and `-2` when several games film on one computer.
3. The music in layers: `godot --headless --path . -s res://scripts/dev/music_out.gd -- $TRAILER/music --profile=test`
4. `python3 cut.py wide [--draft]`, `python3 cut.py tall`, `python3 cover.py wide cover 0.9` (needs numpy, opencv and pillow; captions in Avenir Next, a Mac font;
   `shoot.sh` needs `timeout`, from coreutils).

What we learned: a hidden window is drawn with `RenderingServer.force_draw(false, the time step)`, without the step smoke stands still. A lambda can't change
a plain variable outside of it (use a list). Start a level at the right step (`--line-step`), or you're still sitting in the boat. The first three
seconds decide; the captions carry the joke, because most people watch without sound. FAMILY version only. A Mac doesn't tell `T_team`
from `t_team`: two takes with such names are one file.
