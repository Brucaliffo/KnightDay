#!/bin/zsh
# Finishers with the one-handed knight: art_src/mostri/<m>/finish_1mano.mp4 -> monsters/<m>/esecuzione_1mano/.
# Run from the project folder: tools/arte/armi/clip/finish_1mano.sh [monster ...]
# The export rewrites anim.json: blood/gush/prey/remains then come from finish_1mano_dati.py.
set -e
x() { local m=$1; shift; python3 -P tools/video_to_sprites.py art_src/mostri/$m/finish_1mano.mp4 --name esecuzione_1mano \
  --out assets/characters/monsters/$m --fps 24 --start 0 --end 5.99 --steel 652 "$@" | tail -1; }
melmoide() { x melmoide --hit 90 --place 407.81,650,0.7075; }   # second take (the first, finish_1mano_a.mp4, turned to the camera)
annegato() { x annegato --clean-edge --hit 100 --place 402.27,650,0.7212; }   # third take: hanged from its raised fist (_a punched the bell, _b pulled the chain flat)
troll() { x troll --clean-edge --hit 60 --place 483.17,650,0.7059 --px 480 --sharpen 70; }
guardiano() { x guardiano --clean-edge --hit 98 --place 417.68,650,0.5682 --px 480 --sharpen 70; }
spettro() { x spettro --clean-edge --hit 96 --place 371.33,650,0.75 --sharpen 70; }
cavaliere_caduto() { x cavaliere_caduto --clean-edge --hit 16 --place 415.04,650,0.7353 --sharpen 70; }   # third take: impaled and lifted (_a: chest, _b: back stab)
lupo_mannaro() { x lupo_mannaro --clean-edge --hit 28 --place 400.88,650,0.7212 --sharpen 70; }
cornuto() { x cornuto --clean-edge --hit 127 --place 461.9,650,0.6173 --px 480 --sharpen 70 --specks 0.002; }   # "sepolto" (_radici: the old roots)
(( $# )) || set -- melmoide annegato troll guardiano spettro cavaliere_caduto lupo_mannaro cornuto
for m in "$@"; do
  $m
  # the generator drew a sword on the ground: gone, the knight may hold an axe or a mace
  [[ $m == troll || $m == melmoide || $m == cornuto ]] || python3 -P tools/erase_ground_blade.py assets/characters/monsters/$m/esecuzione_1mano
  # green left in the thin blood drops of the spray
  if [[ $m == cavaliere_caduto || $m == lupo_mannaro ]]; then python3 -P tools/despill_blood.py assets/characters/monsters/$m/esecuzione_1mano; fi
done
python3 -P tools/arte/armi/clip/finish_1mano_dati.py "$@" --remains
