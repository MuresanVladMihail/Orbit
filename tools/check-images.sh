#!/bin/bash
# Keep the guide images in one place. Stage a disposable native test beside the build.
set -euo pipefail
cd "$(dirname "$0")/.."
export SDL_AUDIO_DRIVER=dummy SDL_AUDIODRIVER=dummy CLOVE_HIDDEN=1 CLOVE_NO_ERROR_SCREEN=1
if [ ! -x .engine/clove ]; then tools/engine.sh; fi
mkdir -p .engine/image-test
cp tests/images/{config,main}.fh docs/{flight,harbor}.png .engine/image-test/
(cd .engine/image-test && ../clove) | tee .engine/images.log
grep -q '^ORBIT_IMAGES_OK' .engine/images.log
