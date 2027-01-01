#!/bin/bash
# Builds assets/audio. Needs fluidsynth, the FluidR3 GM soundfont, ffmpeg, and
# the Kenney "Casino Audio" sounds as mp3 in the folder given as first argument.
set -e
here=$(cd "$(dirname "$0")" && pwd); casino=$(realpath "$1"); out=$(realpath "$here/../../assets/audio")
work=$(mktemp -d); cd "$work"; python3 "$here/compose.py"
render() { # name, loudness, length
  fluidsynth -q -ni -g 0.7 -r 44100 -F $1.wav /usr/share/sounds/sf2/FluidR3_GM.sf2 $1.mid >/dev/null 2>&1
  # one gain for the whole file: the quiet passages stay quiet
  local now=$(ffmpeg -i $1.wav -t $3 -af ebur128 -f null - 2>&1 | grep -E '^ +I:' | tail -1 | awk '{print $2}')
  local gain=$(python3 -c "print($2 - ($now))") fade=$(python3 -c "print($3 - $4)")
  ffmpeg -v error -y -i $1.wav -t $3 -af "volume=${gain}dB,alimiter=limit=0.85:level=false,afade=t=out:st=$fade:d=$4" -b:a $5 "$out/$1.mp3"
}
render menu -18 63.5 1.5 112k &
render table -21 87 1.5 112k &
render hand_won -19 3 1.2 96k &
render hand_lost -18 3.2 1.2 96k &
render game_won -15 6 1.8 96k &
render game_lost -18 5.6 1.2 96k &
wait
short() { # name, peak in dB, length
  fluidsynth -q -ni -g 0.7 -r 44100 -F $1.wav /usr/share/sounds/sf2/FluidR3_GM.sf2 $1.mid >/dev/null 2>&1
  effect $1.wav $1 $2 $3
}
effect() { # source, name, peak in dB, length, seconds to skip before the card is heard
  ffmpeg -v error -y -i "$1" -ac 1 -ar 44100 -af "silenceremove=start_periods=1:start_threshold=-45dB,atrim=start=${5:-0},asetpts=PTS-STARTPTS,afade=t=in:d=0.005" -t $4 t-$2.wav
  local now=$(ffmpeg -i t-$2.wav -af volumedetect -f null - 2>&1 | grep -oE 'max_volume: [-0-9.]+' | cut -d' ' -f2)
  local cut=$(python3 -c "print($4 - 0.06)")
  ffmpeg -v error -y -i t-$2.wav -af "volume=$(python3 -c "print($3 - ($now))")dB,afade=t=out:st=$cut:d=0.06" -b:a 96k "$out/$2.mp3"
}
short suit -6 1.0; short refuse -5 0.7; short tap -9 0.25; short attack -2 1.3
place=(0 0.03 0 0.07 0.22) slide=(0 0.02 0.04 0.05 0.08)
for i in 1 2 3 4; do
  effect "$casino/card-place-$i.mp3" place$i -3 0.5 ${place[$i]}
  effect "$casino/card-slide-$i.mp3" slide$i -7 0.45 ${slide[$i]}
done
effect "$casino/card-slide-6.mp3" pick -8 0.35 0.1
effect "$casino/card-shove-2.mp3" unpick -11 0.35 0.18
effect "$casino/card-shuffle.mp3" shuffle -5 1.1
rm -r "$work"
