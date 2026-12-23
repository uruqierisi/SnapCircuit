#!/bin/sh
# Encodes the music loops for iOS (macOS only: uses the system afconvert).
#
# Apple's AVPlayer cannot decode Ogg Vorbis, so iOS plays AAC copies of
# the same loops (D-100). Run again after regenerating any file in
# assets/audio/music/. The length stays sample-exact, so the layers keep
# in step.
set -eu
cd "$(dirname "$0")/../.."
mkdir -p assets/audio/music_ios
for src in assets/audio/music/*.ogg; do
  name=$(basename "$src" .ogg)
  afconvert -f m4af -d aac -b 160000 -q 127 -s 0 \
    "$src" "assets/audio/music_ios/$name.m4a"
  echo "wrote assets/audio/music_ios/$name.m4a"
done
