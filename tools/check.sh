#!/bin/bash
# Run all plain FH suites, or pass one or more test file names.
set -eu
cd "$(dirname "$0")/.."
export SDL_AUDIO_DRIVER=dummy SDL_AUDIODRIVER=dummy CLOVE_HIDDEN=1 CLOVE_NO_ERROR_SCREEN=1
if [ ! -x .engine/fh ]; then tools/engine.sh; fi
.engine/fh tests/fixtures.fh
if [ "$#" = 0 ]; then
    set -- tests/world/kit_*.fh tests/headless/kit_*.fh
fi
for test in "$@"; do
    echo "$test"
    .engine/fh "$test"
done
echo "$# suites passed"
