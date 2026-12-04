#!/bin/zsh
# Frames of the one-handed weapon sets (knight with shield) from the Kling clips in art_src/armi/<arma>/.
# Run from the project folder: tools/arte/armi/clip/export.sh [spada|ascia|mazza ...]
# Attacks, hits and dodges use --pin: the body stays where the arena puts the fighter, the arena's
# own lunge moves him (otherwise the blade reaches the monster on screen while the blow misses).
set -e
x() { python3 -P tools/video_to_sprites.py "$@" | tail -1; }

spada() {
  local V=art_src/armi/spada_scudo O=assets/characters/knight_spada
  x $V/guardia.mp4 --out $O --name guardia --fps 12 --start 0.2917 --end 2.4573
  x $V/camminata.mp4 --out $O --name camminata --fps 24 --start 1.4167 --end 2.62 --steps 10,24 --stride 255
  x $V/fendente_2.mp4 --out $O --name fendente --fps 12 --start 0.5833 --end 2.1 --hit 8 --pin
  x $V/rovescio_3.mp4 --out $O --name rovescio --fps 12 --start 0.75 --end 2.5 --hit 5 --pin
  x $V/affondo_2.mp4 --out $O --name affondo --fps 12 --start 0.5833 --end 2.1 --hit 5 --pin
  x $V/pesante_2.mp4 --out $O --name pesante --fps 12 --start 1.0833 --end 3.6 --hit 17 --hold 7 --pin
  x $V/spallata_3.mp4 --out $O --name spallata --fps 12 --start 0.25 --end 2.5 --hit 16 --pin
  x $V/colpito_3.mp4 --out $O --name colpito --fps 12 --start 0.125 --end 2.0 --drop 1-3 --hit 0 --specks 0.15 --pin   # from his guard: the bolt and the flash cut out
  x $V/parata.mp4 --out $O --name parata --fps 12 --start 0.5833 --end 2.25 --hit 4 --loop-from 5 --pin
  x $V/schivata.mp4 --out $O --name schivata --fps 12 --start 0.8333 --end 1.92 --hit 4 --pin
  x $V/esecuzione.mp4 --out $O --name esecuzione --fps 24 --start 0.5 --end 1.75 --hit 16 --pin
  x $V/ferito_2.mp4 --out $O --name ferito --fps 12 --start 0.9167 --end 4.92 --hit 8 --loop-from 21
  x $V/vittoria_2.mp4 --out $O --name vittoria --fps 12 --start 0.25 --end 2.0 --hit 7 --loop-from 9
  x $V/crollo.mp4 --out $O --name crollo --fps 24 --start 1.6667 --end 3.99 --hit 14 --height 211   # starts kneeling
  python3 -P tools/behead_frames.py crollo --set knight_spada
}

ascia() {
  local V=art_src/armi/ascia O=assets/characters/knight_ascia
  x $V/guardia.mp4 --out $O --name guardia --fps 12 --start 0.0 --end 0.66 --pingpong   # he steps forward after 1 s: only the still part
  x $V/camminata.mp4 --out $O --name camminata --fps 24 --start 0.4167 --end 1.82 --steps 2,23 --stride 210
  x $V/fendente.mp4 --out $O --name fendente --fps 12 --start 0.4167 --end 1.8333 --hit 8 --pin
  x $V/rovescio.mp4 --out $O --name rovescio --fps 12 --start 0.75 --end 2.1667 --hit 7 --pin
  x $V/affondo.mp4 --out $O --name affondo --fps 12 --start 0.4167 --end 2.25 --hit 5 --pin
  x $V/pesante.mp4 --out $O --name pesante --fps 12 --start 1.0833 --end 3.6667 --hit 20 --hold 8 --pin
  x $V/spallata_2.mp4 --out $O --name spallata --fps 12 --start 0.5 --end 2.0 --hit 8 --pin
  x $V/colpito.mp4 --out $O --name colpito --fps 12 --start 0.0833 --end 1.3333 --drop 1-2 --hit 0 --specks 0.15 --pin   # from his guard: the spear frames cut out, then the whole recoil
  x $V/parata.mp4 --out $O --name parata --fps 12 --start 0.5 --end 2.0833 --hit 3 --loop-from 5 --pin
  x $V/schivata_2.mp4 --out $O --name schivata --fps 12 --start 0.5 --end 1.92 --drop 4-10 --hit 4 --specks 0.15 --pin   # the flip frames cut out
  x $V/esecuzione.mp4 --out $O --name esecuzione --fps 24 --start 0.1667 --end 1.3333 --hit 12 --pin
  x $V/ferito.mp4 --out $O --name ferito --fps 12 --start 0.5 --end 4.92 --hit 12 --loop-from 27
  x $V/vittoria.mp4 --out $O --name vittoria --fps 12 --start 0.1667 --end 1.4167 --hit 2 --loop-from 3
  x $V/crollo.mp4 --out $O --name crollo --fps 24 --start 1.5833 --end 3.99 --hit 22 --height 238   # head tracking fails: no headless copy
}

mazza() {
  local V=art_src/armi/mazza O=assets/characters/knight_mazza
  x $V/guardia.mp4 --out $O --name guardia --fps 12 --start 0.4167 --end 2.03 --advance 56,0
  x $V/camminata.mp4 --out $O --name camminata --fps 24 --start 1.1667 --end 2.57 --advance 62,0 --steps 6,19 --stride 195
  x $V/fendente.mp4 --out $O --name fendente --fps 12 --start 0.5833 --end 1.8333 --hit 7 --pin
  x $V/rovescio.mp4 --out $O --name rovescio --fps 12 --start 0.4167 --end 2.0 --hit 8 --pin
  x $V/affondo.mp4 --out $O --name affondo --fps 12 --start 0.4167 --end 2.0 --hit 5 --pin
  x $V/pesante.mp4 --out $O --name pesante --fps 12 --start 1.1667 --end 3.5 --drop 17-18 --hit 16 --hold 6 --pin
  x $V/spallata.mp4 --out $O --name spallata --fps 12 --start 0.25 --end 2.5833 --hit 16 --pin
  x $V/colpito.mp4 --out $O --name colpito --fps 12 --start 0.125 --end 1.6667 --drop 1-3 --hit 0 --specks 0.15 --pin   # from his guard: the spear frames cut out
  x $V/parata.mp4 --out $O --name parata --fps 12 --start 0.5 --end 1.6667 --hit 3 --loop-from 5 --pin
  x $V/schivata_2.mp4 --out $O --name schivata --fps 12 --start 0.5 --end 1.92 --drop 11-14 --hit 3 --specks 0.15 --pin   # the backward run cut out
  x $V/esecuzione.mp4 --out $O --name esecuzione --fps 24 --start 0.4167 --end 1.6667 --hit 18 --pin
  x $V/ferito.mp4 --out $O --name ferito --fps 12 --start 0.4167 --end 4.92 --hit 15 --loop-from 25
  x $V/vittoria.mp4 --out $O --name vittoria --fps 12 --start 0.25 --end 1.9167 --hit 5 --loop-from 6
  x $V/crollo.mp4 --out $O --name crollo --fps 24 --start 1.4167 --end 3.99 --hit 14 --height 245   # head tracking fails: no headless copy
}

(( $# )) || set -- spada ascia mazza
for w in "$@"; do $w; done
