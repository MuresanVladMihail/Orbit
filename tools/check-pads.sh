#!/bin/bash
# Test through CLove's own virtual SDL controllers in a separate build.
set -euo pipefail
cd "$(dirname "$0")/.."
export SDL_AUDIO_DRIVER=dummy SDL_AUDIODRIVER=dummy CLOVE_HIDDEN=1 CLOVE_NO_ERROR_SCREEN=1
if [ ! -f .engine/src/tests/input/gamepad.c ]; then tools/engine.sh; fi
cmake -S "$(cd .engine/src && pwd -P)" -B .engine/input -DCMAKE_BUILD_TYPE=Release \
    -DSTATIC_LIB=OFF -DCLOVE_TEST_INPUT=ON -DCLOVE_3D=OFF
cmake --build .engine/input --target clove -j 3
root="$PWD"
cd tests/pads
SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS=1 CLOVE_TEST_INPUT=gamepad \
    "$root/.engine/input/clove" | tee "$root/.engine/pads.log"
grep -q '^ORBIT_PADS_OK' "$root/.engine/pads.log"
