#!/bin/zsh
# takes.sh W|T all | <scenes...>: the takes, best quality; 60 pictures a second only where the speed changes
HERE=${0:A:h}; export QU=2
f=$1; [[ $f == W ]] && r=1920x1080 || r=1080x1920; x=(); [[ $f == T ]] && x=(--tall)
s() { n=$1; shift; export FPS=30; [[ $n == h[178] ]] && export FPS=60; $HERE/shoot.sh ${f}_$n $r 280 $x "$@"; }
[[ $2 == all ]] && set -- $f hook fight fight2 squad slap bye kick spit bear push wild wild2 bridge train h{1..8} v{1..9} v12 v13 team cover
for g in ${@:2}; do case $g in
hook) s hook --line-level=1 --shots=team,donkey;;
fight) s fight --line-level=1 --shots=fight1,fight3;;
team) s team --line-level=1 --shots=team;;
cover) s cover --line-level=1 --shots=cover;;
squad) s squad --line-level=1 --shots=squad;;
fight2) s fight2 --line-level=1 --shots=fight2;;
slap) s slap --line-level=1 --shots=slap;;
bye) s bye --line-level=1 --shots=byedonkey;;
kick) s kick --line-level=9 --line-step=2 --shots=kick;;
spit) s spit --line-level=8 --shots=spit;;
bear) s bear --line-level=12 --shots=spit;;
push) s push --line-level=10 --line-step=3 --shots=push;;
wild) s wild --line-level=5 --line-step=3 --shots=wild;;
wild2) s wild2 --line-level=5 --line-step=3 --shots=wild --outside;;
bridge) s bridge --line-level=10 --shots=bridge;;
train) s train --line-level=11 --shots=train;;
h[1-8]) k=(lizard ape golem worm snake moth crane dragon); s $g --line-mode=hunt --hunt=${g#h} --shots=${k[${g#h}]};;
v1) s v1 --line-level=1 --shots=view --view=150:-10:14:130:120:16:60;;
v2) s v2 --line-level=2 --shots=view --view=from_north;;
v3) s v3 --line-level=3 --shots=view --view=square_up;;
v4) s v4 --line-level=4 --shots=view --view=tower;;
v5) s v5 --line-level=5 --shots=view --view=clearing;;
v6) s v6 --line-level=6 --shots=view --view=cliff_far;;
v7) s v7 --line-level=7 --shots=view --view=plaza;;
v8) s v8 --line-level=8 --shots=view --view=digger;;
v9) s v9 --line-level=9 --shots=view --view=boat_ship;;
v12) s v12 --line-level=12 --shots=view --view=sky;;
v13) s v13 --line-level=13 --shots=view --view=from_sea --secs=${END:-6.5};;
esac; done; echo "TAKES $f DONE"
