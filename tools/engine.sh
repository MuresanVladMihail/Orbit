#!/bin/bash
# ============================================================================
#  tools/engine.sh -- take the CLove engine at one fixed commit and build it
#  inside this folder.
#
#    tools/engine.sh            build .engine/clove and .engine/fh if missing
#    tools/engine.sh rebuild    throw .engine/ away and build again
#    tools/engine.sh where      print the paths and the commit, build nothing
#
#  The source comes out of the CLove checkout with `git archive`, which only
#  reads the repository's objects: no file, branch or index of that checkout
#  is touched, and nothing is built inside it. The build downloads nothing
#  (every library is vendored in CLove).
#
#  CLOVE_REPO=/path overrides where the checkout is (default ../CLove).
#  PIN selects a local commit. The default builds both 2D and 3D examples.
# ============================================================================
set -euo pipefail

PIN="${PIN:-32810a3a}"

root="$(cd "$(dirname "$0")/.." && pwd)"
repo="${CLOVE_REPO:-$root/../CLove}"
dir="$root/.engine"
src="$dir/src"
mode="${1:-build}"

say() { echo "engine.sh: $*"; }

if [ "$mode" = "where" ]; then
	echo "pin    $PIN"
	echo "clove  $dir/clove"
	echo "fh     $dir/fh"
	echo "source $src"
	[ -f "$dir/COMMIT" ] && echo "built  $(cat "$dir/COMMIT")"
	exit 0
fi

if ! git -C "$repo" cat-file -e "$PIN^{commit}" 2>/dev/null; then
	say "commit $PIN is not in $repo. Fetch it there, or set CLOVE_REPO." >&2
	exit 1
fi
full="$(git -C "$repo" rev-parse "$PIN^{commit}")"

if [ "$mode" = "rebuild" ]; then
	rm -rf "$dir"
fi

if [ -x "$dir/clove" ] && [ -x "$dir/fh" ] && [ "$(cat "$dir/COMMIT" 2>/dev/null)" = "$full" ]; then
	say "up to date ($PIN)"
	exit 0
fi

rm -rf "$dir"
mkdir -p "$src"
say "taking $full out of $repo"
# Only what the build and the game need: the build file and its cmake/
# helpers, the sources, the native plugin folder the build file globs, the
# licences and the packages.
# A path the commit does not have is left out (cmake/ and tests/shaderxc/,
# which the build file names, are newer than some pins; since 0f86b7b5 the
# build file also names the graphics backends' test drivers and the input
# fixture, tests/gfx_* and tests/input, even for targets it never builds).
paths=""
for p in CMakeLists.txt LICENSE.md licenses src native cmake tests/shaderxc tests/gfx_cases \
	tests/gfx_gl tests/gfx_metal tests/input tests/linux_libs tests/aurelia/frustum.c platform/ios opt/packages SKILLS.md docs; do
	git -C "$repo" cat-file -e "$full:$p" 2>/dev/null && paths="$paths $p"
done
# shellcheck disable=SC2086
git -C "$repo" archive "$full" $paths | tar -x -C "$src"

jobs="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)"
[ "$jobs" -gt 4 ] && jobs=4

say "building clove ($jobs jobs)"
mkdir -p "$dir/build"
( cd "$dir/build" &&
  cmake "$src" -DCMAKE_BUILD_TYPE=Release -DSTATIC_LIB=OFF -DCLOVE_3D=ON > "$dir/cmake.log" 2>&1 &&
  cmake --build . --target clove -j "$jobs" > "$dir/build.log" 2>&1 ) || {
	say "the engine did not build; see $dir/cmake.log and $dir/build.log" >&2
	tail -n 30 "$dir/build.log" >&2 || true
	exit 1
}
cp "$dir/build/clove" "$dir/clove"

say "building fh (the plain language, for tests without a window)"
( cd "$src/src/3rdparty/FH" && make -j "$jobs" fh > "$dir/fh.log" 2>&1 ) || {
	say "fh did not build; see $dir/fh.log" >&2
	tail -n 30 "$dir/fh.log" >&2 || true
	exit 1
}
cp "$src/src/3rdparty/FH/fh" "$dir/fh"

echo "$full" > "$dir/COMMIT"
say "done: $dir/clove and $dir/fh at $PIN"
