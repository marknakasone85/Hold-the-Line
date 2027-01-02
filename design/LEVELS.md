# Hold the Line: how levels 2 to 13 are built

For whoever builds a level (a person or a helper). The story, the places and the animals are in `HOLD_THE_LINE_STORY.md`,
the owner's rules in `HOLD_THE_LINE_PLAN.md`, how the code fits together in `scripts/line/CONTRACT.md`. Level 1 (Harbour
at Dawn) is the example: the owner played it and said "level 1 was great".

## What the owner likes, so every level has it

1. **Buildings you can go into.** "The buildings played well and better than goat wars." Houses, halls, sheds, caves,
   containers: rooms, doors, windows, stairs, roofs. At least 15 places to go into wherever the setting allows it.
2. **Clear orders.** `mission.tasks` is always a list to tick off, `hud.banner()` says what's done and what's next, and
   everything you can do something with has a named marker (`game.uses` with `mark` and `job`). Never a moment where
   somebody asks "what now?".
3. **A squad you direct** (X), a knife (V) and guards you can sneak up on, a map (M) that shows all of it.
4. **Lots of enemies, in waves and in trucks,** armoured ones among them. Head shots count most.
5. **Things to blow up,** and wrecks that keep burning.
6. **Ammo, grenades and armour to find,** and supply drops.
7. **Riding and shooting** wherever it fits: a small helicopter, a river patrol boat, a four-man car (`carrier.gd`; places
   need room for it: a landing spot of about 12 x 12 m, a river 14 m wide, a road 5 m wide).
8. **Each level adds one new thing** and has its own weather, light, colours and animal.

## The rules

- Original only: no other game's places, names or looks; no real brands; no religious buildings or symbols; no real
  leader, army or war. The enemy is always Scorn's masked army. The people who live there help you and are never hurt.
- Animals always get out alive; the trigger stays locked until they're clear.
- **Every level is made in two versions, FAMILY and REALISTIC** (`Settings.blood` off / on, `scripts/line/version.gd`). FAMILY:
  no blood, nobody lies about (they sit down and vanish in a puff of dust), no blade, softer words, nothing scary (the thing
  in level 12's lab is a big, shy, funny animal there). Never in either: torture, suicide attacks, hurt animals.
- Works on a Mac trackpad: nothing that has to be held except E and running.
- Smooth: about 60 frames a second in the biggest fight on this Mac at Best. One material for everything solid
  (`town_kit.gd`), meshes joined per house and per square, far things fade out.
- About 15 to 20 minutes for a person. Three to seven steps, a checkpoint at each.

## The levels

| # | id | Size (m) | Going in | The middle | The end | New in this level |
|---|---|---|---|---|---|---|
| 1 | harbour | 260 x 232 | boats to the beach | hold the square | the fort: guns, radar, safe | (the basics) |
| 2 | rooftops | 220 x 200 | a rooftop, by helicopter | street by street down a steep hill, over roofs and planks; hold a tram stop | the customs hall on the river: safe | **roof routes**, sliding down a wire; a **pigeon** marks everybody for a while |
| 3 | avalanche | 260 x 260 | a cable car | chalets, then the station's tunnels | the radar dish; run from the avalanche in a cable car | **snowfall and fog**, ice underfoot; a **Saint Bernard** finds and helps up the wounded |
| 4 | airfield | 300 x 240 | a truck through the fence | hangars, barracks, the tower | helicopters on the ground, one in the air | **helicopters** to shoot down with a fixed gun; a **giant rat** shows mines |
| 5 | gorilla | 300 x 240 | a river boat in the morning mist | the troop: make friends with a banana, then camps and trucks together | the fortress: three walls the gorillas break, the keep, the Marshal | **a troop that fights beside you**: bananas, F sends them at what you look at, walls that break |
| 6 | canyon | 300 x 220 | on foot down a gorge | rooms cut into the cliffs on three floors | the drone hangar | **drones**, a **sandstorm**; a **camel** carries the big charge |
| 7 | jungle | 260 x 240 | a river boat | stilt village, camp, tunnels under it | bulldozers and the fuel store | **traps and tunnels**, sound more than sight; a **sloth** as spy |
| 8 | bigdig | 280 x 260 | a mine train | terraces down a giant pit, crusher, workshops | explosives store, the great digger | **height**: always shooting up or down; a **llama** distracts guards |
| 9 | port | 280 x 220 | a boat to the pier | a maze of containers, cranes to storm (eight enemies on each) | three boxes with smuggled animals; fuel tanks; the ship's bridge: safe | **storming cranes**, containers that fall; a **kangaroo**: kicks soldiers over, fast charges; **quokkas** bring you grenades |
| 10 | bridge | 260 x 200 | a truck in the rain | hold both ends of a bridge, wave after wave | blow it up at the last moment | **holding for long**, the blueprint: you place sandbags and guns; an **elephant** clears wrecks |
| 11 | train | 320 x 160 | skis or a snow sledge | village and station; then the train itself, wagon by wagon | stop it on the bridge | **fighting inside a moving train**; a **snow monkey** steals the keys |
| 12 | lightsout | 240 x 240 | a submarine's hatch in the ice | cut the generators, then the lab in the dark | the lab; something gets loose | **night vision and thermal** (N); a **polar bear** |
| 13 | fortress | 320 x 280 | everybody lands | three gates, each with somebody you helped; Scorn taken alive, in zip ties | hold the landing pad: overrun by hundreds, saved by air support, out by helicopter with Scorn | everything, and hundreds of enemies at once |

## Level 5, Gorilla Country (the owner's own idea)

The troop: **Tumbo** the silverback (his name means "belly"), **Mama Safi** and **Knuckles** (grown-ups), **Pepper** and **Moto**
(young, wild), and **Biscuit**, a baby who rides on Mama Safi's back and steals hats. Nothing can hurt them: bullets go into
the leaves, and Scorn's soldiers run when they come. They never use a gun and nobody is bitten.

1. **Up the river.** The patrol boat in the mist, you shoot from it (`carrier.gd` boat): two lookout towers on stilts, a
   pontoon with drums. Land at a broken jetty. Far away somebody drums on their chest.
2. **The troop.** A path of flattened leaves, nests, half-eaten fruit, then a clearing. Six gorillas; Tumbo stands up, beats
   his chest and runs at you, and stops two metres away. The screen: **"Don't shoot. Put your gun down and stand still."** (Your
   gun goes down by itself.) Then **E: give him a banana**: it's in your hand, he looks at it, sniffs, takes it, peels it
   (properly) and eats it. The others come. Everybody in the squad holds one out. Biscuit takes the medic's hat.
   **"You have a troop."** (Shooting near them before that: they go back into the leaves; come back slowly.)
3. **Practice.** A snare camp with a truck and ten soldiers on the way. **F: Tumbo's troop goes wild on what you look at**
   (a soldier, a truck, a wall, a tower). They thunder in on their knuckles, throw soldiers into the bushes (FAMILY: a puff of
   dust and leaves), turn the truck over, shake a sniper out of his tree house, throw barrels. After that they come back and
   need a banana or 20 seconds of rest. Bunches of bananas hang on trees all over the map (`finds.gd`), 6 in your pack.
4. **The fortress.** Old stone and thick palisades round a hill, three rings. Every wall has a weak place with a gold mark:
   look at it, F, and Tumbo charges: three hits, cracks, dust, and the wall comes down (`town` blasts; a hole you walk
   through). Two ways through each ring, so you choose. Machine guns on the wall: the troop throws logs at them.
5. **The courtyard.** Hold it for three waves, with six gorillas. Trucks come through the gate and get turned over.
6. **The keep.** Up the stairs, the safe, and the Marshal, hiding in a cupboard, because Tumbo is sitting in his chair,
   wearing his hat. (How everybody with a face is caught, on levels 3, 5, 6, 8, 11 and 13: `arrest.gd`.) Down to the boats; the troop stands on the broken wall and drums.

**New code:** `troop.gd` (the gorillas: follow you, charge, throw, break, rest, eat), `scripts/battle/models_animal_gorilla.gd`,
walls that break in `place_gorilla.gd`, bananas in `finds.gd` and in your hand (`view_extras.gd`).

## Level 7, Sloth Border: Flash and the giant sloth slap (the owner's idea)

2026-12-25: "the sloths can be somewhat cartoonish, so you can bribe them with like the leaves, and in addition to putting
charges, they can also get into places, but they can take people out with a kind of giant sloth slap. So they slap soldiers
till they're like unconscious... It's pretty funny." `sloth.gd` (what he does), kind "flash" (the model).

- **Leaves** are to Flash what bananas are to the gorillas: 5 in your pack, more on the trees. One leaf, one job.
- **F on a soldier:** Flash is suddenly behind him (nobody ever sees a sloth move), tiptoes the last two metres, lifts one arm
  in ridiculous slow motion while the hand grows enormous, and SLAP: the soldier spins away, stars round his head. FAMILY: he
  sits there dizzy and vanishes in a puff. REALISTIC: out cold on the ground.
- **F on a bulldozer or the fuel:** he carries the charge there and pats it; B sets it off once he's clear.
- **F with nothing in sight:** he goes up to the canopy and marks everybody (as before). F on a soldier brings him down again.

2026-12-26, after two children had played the whole campaign: "they did not understand the sloth level, you see the sloth but he is not
fighting. I would not change the map, but having the sloth do something where it has its own sloth slap cut scenes would be good. what would
make more sense is at the end have the sloth come in at the bulldozers... at the end you realize the reason the sloth is your ally is because
you have defeated the people that captured its family, so there is a cut scene of the soldiers and flash rescuing flash's family and also
saving their trees." So:

- **The first slap** comes by itself, 6 seconds after the clearing, and everybody watches it (`_first_slap`, `sloth.perform`). F has the same
  scene for whoever pressed it (`slap_seen`); Space skips it, your keys do nothing and nobody can hurt you meanwhile. Your squad leaves his man
  alone (`hands_off`), and the plants in front of the camera duck (`place_jungle_plants.part`).
- **He fights by himself** every 15 to 23 seconds, at the bulldozers every 9 to 14, without a leaf (`_by_himself`). Out of leaves he still does
  what you ask, and then has a nap of 20 seconds.
- **At the bulldozers** he's there before you, waving. When the last one burns, the driver stands behind you, and Flash behind him (`_last_slap`).
- **The keys** are in the Colonel's safe, with a tag: CAGES. Then `rescue.gd`: Mama with the flower, the baby with the leaf, Grandpa with the
  glasses (`models_animal_flash.gd` build("mama")...), one last guard, the red crosses on the trees, and all four on their own branch.

## Every animal says what it's for (2026-12-27)

The owner, after playing level 7: "it was great and clear. The role of the animals could be more clear on some levels." In level 7 you see what
Flash does; elsewhere one line of text was on the screen for ten seconds, and that was all. So `helper.gd` does it the same way everywhere:

- **A big card** the first time the animal can do something: its face, what it's for, what you do. Not before (Lotus: when the first truck comes).
- **A small card** over your guns: ready, at work, resting (with a bar), and what it has done for you so far ("enemies found: 14").
- **Its name over it**, with what it's doing; before its time comes, when that is ("has a big job later").
- **F in the list of buttons** says what F does here ("send Carmen to spit"), and only glows when it would work. Bruno has no F.
- **You see it at work once**, from close by, a few seconds (`see_job()`; Space: on with it; nobody can hurt you meanwhile).
- **It says what it has done** (`helped_by()`): "Pip found 9 of them: follow the red marks". The last page counts it, too.
- **Why it helps**: one line on the radio. Carmen's hill was dug away, the quay was Matilda's meadow, Lotus grew up in the village.

A new animal needs a row in `helper.gd WHO`, and `_helper()` in its mission for what's different there. Two things came to light: Matilda had
nothing to do until the fuel tanks (now she kicks soldiers over, all through the level), and Carmen's spit was never drawn.
Test, with the real F key: `scripts/dev/helper_check.gd --line-level=N`.

## Level 9: storm the cranes, open the boxes (the owner's ideas, 2026-12-29)

**The cranes** ("add some bad guys at the top? Like 8 on each crane and your team has to storm up", with "they have the high ground" and "a tactical
advantage" on the radio; "just don't make a bunch of people respawn up there"; "8 hostiles detected at the top of crane, as you're going up the
stairs"). `mission_port.gd` "the cranes":
- Eight on each, there from the start of the step, once. Nobody ever comes back up there, not after a restart either, and nobody from the quay runs up
  behind you (`may_go`): that looked as if new ones had come. (Mind the spots in mid-air next to somebody up there: the nearest place to stand is the stairs.)
- Two shoot from the windows in turn (up for 2 s, down for 3), the others keep low where nobody sees them from the ground (`brain.low`). When you're on the
  stairs, three come down to meet you, one to each of the upper landings.
- Your squad goes up with you, the gunner in front (`_storm`), and leaves the ones on top alone till it's on the stairs (`no_shot`), or it would do the job
  from the ground. The number on the radio is the real one: whoever picks somebody off through a window hears "seven".
- The lever only when nobody's left up there. Test: `scripts/dev/crane_check.gd` (real keys; `--looks=` for pictures).

**The boxes that say TOYS** ("the quokka bringing stuff didn't seem clear... maybe for the story they break open containers that are being used to illegally
export their marsupial friends for evil means and save them at the port"). They came while you were busiest, with something tiny in their paws, and
nobody said why. Now, `toy_box.gd`:
- When the quay is yours it's quiet, and somebody knocks: three purple boxes, eyes behind bars, NO PEEKING on the doors. No hurry, nobody comes before all
  three are open. E breaks the lock; you see from close by who comes out: quokkas; wallabies, with Matilda's little sister Tilly (that's why Matilda is
  here, and why she kicks so hard); a wombat with a koala asleep on his back.
- Then the Admiral wants his boxes back (that's the attack on the quay), and the quokkas help **because you let their friends out**: a scene with the first
  present, their own card, "A GRENADE FOR YOU" over each one that carries something, "+1 GRENADE from a quokka" when you have it. Later in the level they
  come when you've nearly run out.
- They wait behind the boxes till it's quiet, nobody can hurt them, and all of them are there at the goodbye. Test: `scripts/dev/toys_check.gd`.
- Koala and wombat are the quokka's model in another coat (`models_animal_quokka.gd build(3)` and `build(4)`; pictures: `scripts/dev/marsupials_show.gd`).

## Level 13: all of them (2027-01-01)

The owner, about the last scene: "there's like opening of the mountain. A lot of those soldiers aren't rendered well. I think it's good to have them, keep
coming out, and then you can also kill them for a little bit before they get airstriked."
- **What was wrong**: they were the roughest far-away shape in plain grey, and they *glided*: a skeleton that isn't in the scene doesn't move its bones,
  so every "moment of a stride" was the same one. From the middle of the landing pad you couldn't see the roads at all, the fixed guns looked at walls, and a
  bullet only counted where it hit the ground behind somebody.
- **Now** (`horde_look.gd`): Scorn's real soldiers, seven kinds, moved by the graphics card: every bone of every move (run, shoot, kneel, fall, fly, FAMILY:
  sit down) is one line in a small picture, and the shader bends each of them by his own clock. 550 of them cost about 1.5 ms a frame on this Mac, most of it working out
  where each one goes (`scripts/dev/army_cost.gd`; measure with nothing else running).
- **The fight** (`mission_fortress.gd` "all of them", `horde.gd`): after the pictures of the mountain they're nearly up here. About 65 seconds, flares over the
  roads, you're sent to the edge or to one of the four fixed guns (now where they see whole roads), your squad lines the edges. Every bullet, grenade, rocket
  and the knife counts, and for everybody who falls another one comes out of the mountain. Each one you stop pushes their front line back a little; some run
  for the top all the time, and whoever gets there becomes a real soldier. Then OVERRUN (they stand right in front of you), then the jets, and whoever lay on
  the ground is back on their feet. Numbers for Easy, Normal and Hard: `ARMY`.
- With friends every computer runs the same army (same seed); the host says who falls (`_army_down`).
- Tests: `scripts/dev/army_check.gd` (real keys: fixed gun, rifle, knife, grenade, to the end; `--looks=` for pictures), `horde_look.gd` (every kind, every move).

### The animals' half minute, just before the jets (2027-01-02, the owner's own scene)

"So you're fighting that giant army with your team of humans. About 30 seconds before air support all the team members but you get hit and go down. You're getting overrun and need to find
cover. Then you press B and the kangaroo kicks a demo charge into the crowd, they blow up, direct hit. Then there is GET TO FLASH!!!, you hit F on Flash and he takes your gun in position 2,
you pull out your pistol, shoot some more people, then the quokkas bring your grenades, you throw a lot of grenades, like 3 refills, to take out much more. Flash is shooting many the whole
time, with some cut scenes to him with the gun and the kangaroo kicking the bomb in and it going off. The whole time gorillas are also taking grenades from quokkas and raining them down. Air
support comes in and then we pick up with the new scenes. After air support comes in that dog gets your human team up and they get back to the chopper." And: "the gorillas need to be going
crazy, beating their chests while some throw grenades, and worth a short cut scene to them doing both."
- **`rally.gd`** does all of it (begins 18 s before the end of the fight, about 45 s with its pictures): HIT, BOMB, FLASH, THROW, OVER (the old OVERRUN and the jets), WAKE (Bruno), DONE. The host decides, `stage`
  is shared, everything else goes through `mission_fortress._rally_*` (a friend with an older version doesn't see it, nothing else happens to him).
- **Nobody can get stuck in it**: who doesn't press B or F sees it happen by itself after a while (13 s, 18 s; Flash turns up beside you after 11 s), and you can't go down yourself (`spares`): at 42% of your
  health nothing more happens to you. Your team can't be helped up by hand (`stays_down`), only by Bruno.
- **Your gun is really gone** (`game.lent`): key 2 says "Flash has it!", its little picture is dark, your pistol is full. It comes back clean when the jets have been.
- **Flash stands on a crate at the very edge of a road.** Two metres further in he couldn't see anybody: he stood there smiling and didn't shoot (72 instead of 10 in the same time now).
- **The gorillas** take turns: chest, throw, ground, chest, throw (`_ape_does`); Tumbo and Knuckles stand beside you. A quokka beside each of four of them holds up the next grenade.
- `quokkas.gd`: `gift` (grenades in one delivery), `every`, `quiet`. `calls.drop()`: what waits on the radio is old news. Flash's new pose: `st.gun` (`models_animal_flash.gd`).
- Tests: `scripts/dev/rally_check.gd` (the real keys; `--idle`: nobody presses anything; `--looks=`, `--family`), `army_check.gd`, `wire_check.sh army ending late13`.

### More of it, and the volcano (2027-01-02, the owner after playing 1.0.10: "huge improvement and great job")

"Can you show more of Flash shooting, maybe 5-10 seconds, more gorillas [going crazy] with the silverback taking grenades from the quokka and taking people out. Matilda the kangaroo gets a
stack of bombs, falls back on its tail, then kicks the pack down. On the way out, helicopter scene after the compound is destroyed by bombs, Magnus Scorn says, 'oh no my rare [cards]', Flash
slaps him and calls him a child, then the volcano erupts anyways and takes everything out. The team calls Magnus Scorn stupid for building a base in such an absurd location, the team jokes
about wasting the air strike when the whole thing was going to blow anyways. It is clear the lava got everything and no one should have been living there anyways. Otherwise the new ending plays well."
- **Matilda** (`rally._kick`, 8.8 s): three more demo charges land on the first one, she sits back on her tail with both feet in the air (`st.prop`, as real kangaroos do), kicks, and all four go off along
  the road, one after the other. 40 to 50 at once.
- **Flash** (`_film_flash_long`, 9.4 s): from in front, over his shoulder, from where they come, and right beside him, where the brass flies. He shoots twice as fast while everybody is looking.
- **The gorillas** (`_film_apes`, 14 s): all five of them, each where it stands; then a quokka holds one up to the silverback, he takes it (`st.reach` + `st.low`), throws it with one hand (`st.lob`), and it lands
  where most of them are (`_thickest`, decided at the last moment: `_rally_look` changes the next picture of a film that's already running). The others don't throw meanwhile, or smoke hides it all.
- **The cards** are "monster cards" with a shiny dragon, like the ones from our own Monster Hunt: the game is public, so no brand names from real trading cards.
- **The flight home is 109 s now** (`home.gd`): cards, slap, "You... are... a... child." (the only thing Flash has ever said, slowly and deeply: `calls.gd`), the volcano goes off behind them in the open door, the whole
  mountain, the lava over what the jets had left, the jokes, and off into the sun. Everybody turns round (`bench_look_l/r`), Scorn takes the slap (`bench_slapped`, `bench_dizzy`).
- **The eruption** (`volcano.gd`): everything is worked out from one number, the seconds since it began, so a film can jump back or ahead in it (`home.SINCE`) and every computer sees the same. The ash is made of solid
  round puffs that write their own depth (they push into each other like the real thing; see-through ones would flicker), the lava is one sheet over the whole island that comes up through the ground where it has arrived.
  It is the level's real volcano, and a second one opens under the Keep. Before the lava comes the boats are moved 190 m further out: nobody, and no animal, is anywhere near it.
- Tests: `scripts/dev/volcano_show.gd` (`--at=`, `--from=`, `--to=`), `home_show.gd` (`--cut=`, `--until=`: only some pictures), `rally_check.gd`.

### The tanks, and the flight home (2027-01-01)

The owner, after playing it: "the ending and play is much better. Keep it so that you can still fight through them. The only thing to add is that infantry
rushes up the hill first, there are many tanks etc behind them but they don't come into play, the air support gets them and then also bombs the whole compound";
and on the helicopter the team has its fun with Scorn: "look, we fixed your base now, or: looks much better, how do you like that".
- **Tanks** (`horde.gd COLUMN`): on each of the five roads a truck, two tanks, a truck and another tank, 13.5 m apart, 30 m behind the first soldiers. They never shoot
  and never get up here (their own people are in the way, and somebody of yours says so). A bullet makes sparks, a grenade or rocket needs five hits, a bomb one.
  The jets get every one: the turret flies off, and it burns.
- **The flight home** (`home.gd`, 48 s at first, 109 s with the volcano, see above, after the goodbye on the landing pad; Space skips it): off the pad; Scorn on the bench between the gunner and the engineer, the
  open door behind them; from the sea, the jets come and the fortress burns ring by ring; he turns round ("My fortress!"), an arm round his shoulder ("Look! We fixed your
  base for you!"); the Keep goes down; "Looks much better now. Open plan. Lots of fresh air."; and the helicopter flies into the sun past twenty columns of smoke.
  Everybody, the animals first, is off the island before the first bomb falls, and it's said so. FAMILY: the same, Scorn only calls them terrible decorators.
- **How a building comes down** (`place_fortress.gd bombed / _ruin`): it sinks into the ground round its own middle, a little crooked, a ring of dust rolls out, a heap of rubble
  is left (one MultiMesh each, made while the picture is black), and it burns. The Keep was the only thing in front of a hole in the rock: one burnt wall of it stays.
- **Its own smoke**: a hundred bombs fill the game's pool of smoke (7400 of 8192), and then nothing else gets any. So the scene has a second `effects.gd` for what burns.
- **A trap for tests**: a window nobody can see isn't always drawn, and smoke and fire live on the graphics card: they stood still in the pictures, and looked like a bug.
  `force_draw(false, dt)` every frame, with the real dt, moves them (see `home_show.gd`).
- Tests: `scripts/dev/home_show.gd` (to its end, every building down; `--skip`: the real Space key; `--looks=`, `--family`), the tanks in `army_check.gd`, `wire_check.sh ending`.

## Goodbye to the animals (the owner's idea)

2026-12-25: "where there is animal allies, there could be like a cool cutscene when the level is complete of the soldiers or fire
team saying goodbye to the animal, and you get some nice scenes of the animal with the fire team." `farewell.gd`: four
pictures, about twenty seconds, before the wall map; every animal has its own row in `WHO` (lines, medal, what it does). A
place can name the spot (`spots.goodbye`), otherwise it finds an open one near where the mission ended.

## How the code is split

| File | What it does | Who changes it |
|---|---|---|
| `levels.gd` | The list: id, name, plan, place, mission, light, what the start screen says | whoever adds a level, one row |
| `place_base.gd` | Turns a plan into nodes: houses, props, bodies, glass, the walking map, posts, covers, blasts | the main session |
| `level.gd` (harbour), `place_<id>.gd` | The ground, the edges and the special things of one place | the level's builder |
| `mission_base.gd` | Everything missions share: putting enemies down, waves, trucks, uses, tasks, checkpoints, supply drops, the ride, the end | the main session |
| `mission_<id>.gd` | The steps of one level | the level's builder |
| `light_<id>.gd` | Sun, sky, fog, weather of one place | the level's builder |
| `design/<id>.json` | The plan: ground heights, streets, buildings, props, truck roads, steps | the level's builder |
| `scenes/line/<id>_nav.res` | The walking map (baked by the level's check) | made by the check |

A level is finished when: its check passes (every room and roof can be walked to, 50 walkers don't get stuck), the test
player finishes it on Easy, Normal and Hard without script errors, its pictures have been looked at, and the start screen
offers it.


**Before the owner tests a level** (2026-12-25: "Make sure you do that again. Maybe a final security check once the repo's live, and
anything else with appearance, sound, making sure the maps don't trap players in buildings or walking through walls or
anything like that"):

1. `place_check` (walkers, doors, roads, posts) and `scripts/dev/wall_check.gd`: somebody who runs, jumps and leans against
   every wall of every room, like a child would. Nobody ends up inside or behind a wall, below the ground, or in a place
   with no way out.
2. Whole missions on Easy, Normal and Hard, no script errors; both versions (FAMILY and REALISTIC).
3. Pictures of every step looked at; frames a second in the biggest fight.
4. Sound: levels measured (`tools/sound_levels.py`), every line heard by the test to be spoken, nothing drowned out.
5. The keys (`line_hands.gd`) and the exported app itself, not only the editor.

**Before it goes live** (only when the owner says so): a security check of the whole repo and its history (names, addresses,
keys, saves, file paths inside pictures and the apps), of what the game sends over Wi-Fi, and of the downloads themselves.
