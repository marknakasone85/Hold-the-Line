#!/bin/zsh
# shoot.sh <out name> <WxH> <limit secs> <game args...>: films in movie mode, in a hidden window, silent for the room
HERE=${0:A:h}; REPO=${HERE:h:h}; T=${TRAILER:?set TRAILER to a working folder}
n=$1; r=$2; lim=$3; shift 3; w=${r%x*}; h=${r#*x}
P=$T/film_${w}x${h}                                    # one project folder per picture size: the size is the project's viewport size
if [[ ! -d $P ]]; then mkdir -p $P; (cd $REPO; git ls-files -c -o --exclude-standard | tar -cf - -T -) | tar -xf - -C $P; cp -R $REPO/.godot $P/.godot; printf "\n[editor]\n\nmovie_writer/video_quality=0.96\nmovie_writer/mix_rate=48000\nmovie_writer/speaker_mode=0\n" >> $P/project.godot; sed -i '' -e "s/viewport_width=.*/viewport_width=$w/" -e "s/viewport_height=.*/viewport_height=$h/" $P/project.godot; fi
cp $REPO/scripts/dev/trailer.gd $P/scripts/dev/trailer.gd
mkdir -p $T/raw; : > $T/raw/$n.log
if [[ -n $TURNS && -z $HELD ]]; then slot=$(python3 $HERE/slot.py take $$); [[ $slot == 0 ]] && { echo "no turn to film: $n"; exit 1; }; trap 'python3 $HERE/slot.py free $slot' EXIT; fi
timeout $lim open -g -j -n -W --stdout $T/raw/$n.log --stderr $T/raw/$n.log -a /Applications/Godot.app --args --path $P --write-movie $T/raw/$n.avi --fixed-fps ${FPS:-60} -s res://scripts/dev/trailer.gd -- \
  --line-hands --family --profile=test_film_$n --quality=${QU:-2} --render-scale=1 --tts-volume=0 --difficulty=easy --film-fps=${FPS:-60} "$@"
echo "$n exit $? $(grep -E '^(ROLL|CUT|FILMED)' $T/raw/$n.log | tr '\n' ' ')"; grep -E "SCRIPT ERROR|Parse Error" -A2 $T/raw/$n.log | head -8
