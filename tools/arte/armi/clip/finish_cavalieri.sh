#!/bin/zsh
# Knight-against-knight finishers (art_src/armi/finish_cavalieri/<executor>_<victim>.mp4, Kling):
# -> the executor's set, clip esecuzione_cavaliere_<1mano|robusto> (scripts/finish_cavalieri.gd).
# The shot is composed (tools/arte/armi/finish_cavalieri.py): the executor's feet at 300,650, a standing
# knight 384 px tall in the film, 300 in the stored frames. Run from the project folder:
#   tools/arte/armi/clip/finish_cavalieri.sh [ascia_1mano ...]
set -e
SRC=art_src/armi/finish_cavalieri
typeset -A SET=(spadone knight_sprites spada knight_spada ascia knight_ascia mazza knight_mazza)
typeset -A HIT=(ascia_1mano 48 ascia_robusto 54 mazza_robusto 60 mazza_1mano 60 spada_1mano 36 spada_robusto 42
  spadone_1mano 64 spadone_robusto 60)
# the axe's fountain above the cut neck and the trail of the head: only blood there (stored pixels)
typeset -A FOUNTAIN=(ascia_1mano "--zone 320,0,900,345,49 --zone 470,0,900,524,49"
  ascia_robusto "--zone 340,0,900,325,55 --zone 520,0,900,538,55")
(( $# )) || set -- ascia_1mano ascia_robusto mazza_robusto spada_1mano spada_robusto spadone_1mano spadone_robusto
for f in "$@"; do
  exe=${f%_*}; vic=${f#*_}
  out=assets/characters/${SET[$exe]}
  touch=()
  # the head the generator drew back on the fallen body
  [[ -f tools/arte/armi/clip/ritocchi/$f.json ]] && touch=(--retouch tools/arte/armi/clip/ritocchi/$f.json)
  python3 -P tools/video_to_sprites.py $SRC/$f.mp4 --name esecuzione_cavaliere_$vic --out $out --fps 24 \
    --start 0 --end 7.0 --clean-edge --sharpen 70 --hit ${HIT[$f]} --place 300,650,0.78125 $touch | tail -1
  # the Robusto's sword the generator drew lying in front of him, from the hilt left in the start frame
  [[ $vic == robusto ]] && python3 -P tools/erase_ground_blade.py $out/esecuzione_cavaliere_$vic
  python3 -P tools/despill_blood.py $out/esecuzione_cavaliere_$vic ${=FOUNTAIN[$f]}
done
python3 -P tools/arte/armi/clip/finish_cavalieri_dati.py
