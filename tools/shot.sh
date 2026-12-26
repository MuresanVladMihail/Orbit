#!/bin/bash
# tools/shot.sh OUTPUT.png FRAME [GAME=examples/2d] [NAME=value ...]
# The game directory is relative to the project. Pass any fixed-tick,
# mute or seed variables under the names your game uses. The engine is
# always hidden and muted. For Xvfb set CLOVE_LINUX to a Linux build tree
# with build/clove and SHOT_IMAGE to an already installed Docker image.
set -u
if [ $# -lt 2 ]; then
	echo "usage: $0 <out.png> <picture> [VAR=value ...]" >&2
	exit 2
fi
out=$1; frame=$2; shift 2
case "$out" in
	/*) ;;
	*) out="$(pwd)/$out" ;;
esac
root="$(cd "$(dirname "$0")/.." && pwd)"
clove="${CLOVE:-$root/.engine/clove}"
CLOVE_LINUX="${CLOVE_LINUX:-}"
SHOT_IMAGE="${SHOT_IMAGE:-clove-ci-u24:latest}"
[[ "$frame" =~ ^[1-9][0-9]*$ && "$out" == *.png ]] || exit 2
for arg in "$@"; do
    [[ "$arg" =~ ^[A-Za-z_][A-Za-z_0-9]*= ]] || exit 2
done

engine_hides_window() {
    LC_ALL=C grep -aq CLOVE_HIDDEN "$clove"
}

run_window() {
	local limit="$1"; shift
	"$@" &
	local pid=$! waited=0
	while kill -0 "$pid" 2>/dev/null; do
		if [ "$waited" -ge $((limit * 5)) ]; then
			kill "$pid" 2>/dev/null; sleep 1; kill -9 "$pid" 2>/dev/null
			wait "$pid" 2>/dev/null
			return 124
		fi
		sleep 0.2
		waited=$((waited + 1))
	done
	wait "$pid"
}
docker_ready() {
	[ -n "$CLOVE_LINUX" ] && [ -x "$CLOVE_LINUX/build/clove" ] && command -v docker > /dev/null 2>&1 &&
		docker image inspect "$SHOT_IMAGE" > /dev/null 2>&1
}

way="${SHOT_WAY:-}"
if [ -z "$way" ]; then
	if [ -x "$clove" ] && engine_hides_window; then way=mac
	elif docker_ready; then way=docker
	fi
fi
case "$way" in
	mac)
		if [ ! -x "$clove" ] || ! engine_hides_window; then
			echo "shot.sh: the Mac engine cannot hide its window (no CLOVE_HIDDEN in binary)" >&2
			exit 3
		fi ;;
	docker)
		if ! docker_ready; then
			echo "shot.sh: no Docker way: needs docker, the image $SHOT_IMAGE and $CLOVE_LINUX/build/clove" >&2
			exit 3
		fi ;;
	*)
		echo "shot.sh: no way to take a picture without a window (no CLOVE_HIDDEN in the Mac" \
			"engine, no Docker image $SHOT_IMAGE or Linux engine); nothing was run" >&2
		exit 3 ;;
esac

game_rel="${GAME:-}"
for arg in "$@"; do
	case "$arg" in GAME=*) game_rel="${arg#GAME=}" ;; esac
done
game="$root"
[ -n "$game_rel" ] && game="$root/$game_rel"
if [ ! -f "$game/main.fh" ]; then
	echo "shot.sh: no main.fh in $game" >&2
	exit 2
fi
mkdir -p "$(dirname "$out")" || exit 2
temp="$(mktemp -d "${TMPDIR:-/tmp}/orbit-shot.XXXXXX")" || exit 2
trap 'rm -rf "$temp"' EXIT
log="$temp/engine.log"
capture="$temp/frame.png"
SHOT_COPY="$temp/game"
lock="${TMPDIR:-/tmp}/orbit-shot.lock"
waited=0
while ! mkdir "$lock" 2>/dev/null; do
    if [ "$waited" -ge "${SHOT_LOCK_WAIT:-300}" ]; then
        echo "shot.sh: timed out waiting for $lock" >&2
        exit 3
    fi
    sleep 1
    waited=$((waited+1))
done
trap 'rmdir "$lock"; rm -rf "$temp"' EXIT

if [ "$way" = mac ]; then
	cd "$game" || exit 2
	run_window "${SHOT_SECONDS:-60}" env "$@" CLOVE_NO_ERROR_SCREEN=1 \
		CLOVE_HIDDEN=1 SDL_AUDIO_DRIVER=dummy SDL_AUDIODRIVER=dummy \
		CLOVE_SCREENSHOT="$capture" CLOVE_SCREENSHOT_FRAME="$frame" "$clove" > "$log" 2>&1
	code=$?
else
	# a copy of what the game reads; the container may write only there and in /out
	mkdir -p "$SHOT_COPY"
	rsync -a --exclude '.git' --exclude '.engine' --exclude 'shots' \
		--exclude 'docs' --exclude 'tools' \
		"$root/" "$SHOT_COPY/" || exit 2
	envs=(-e CLOVE_HIDDEN=1)
	for arg in "$@"; do
		case "$arg" in GAME=*) ;; *=*) envs+=(-e "$arg") ;; esac
	done
	workdir="/g"
	[ -n "$game_rel" ] && workdir="/g/$game_rel"
	docker run --pull=never --rm --init \
		-v "$CLOVE_LINUX:/w:ro" -v "$SHOT_COPY:/g" -v "$temp:/out" -w "$workdir" \
		-e SDL_AUDIO_DRIVER=dummy -e SDL_AUDIODRIVER=dummy -e LIBGL_ALWAYS_SOFTWARE=1 \
		-e SDL_VIDEO_SYNC_WINDOW_OPERATIONS=1 "${envs[@]}" -e CLOVE_NO_ERROR_SCREEN=1 \
		-e CLOVE_SCREENSHOT="/out/frame.png" -e CLOVE_SCREENSHOT_FRAME="$frame" \
		"$SHOT_IMAGE" bash -lc "timeout ${SHOT_SECONDS:-180} xvfb-run -a -s '-screen 0 1920x1200x24' /w/build/clove" \
		> "$log" 2>&1
	code=$?
fi
grep -v -e '^Platform' -e '^Sdl version' -e '^OpenGL version' -e '^GLSL version' -e '^Vendor' \
	-e '^Renderer' -e '^OpenAL version' -e '^CLove version' -e '^FH version' -e 'window icon' \
	-e 'was built for newer' -e "can't open 'config.fh'" "$log"
rm -f "$log"
if [ "$code" -eq 124 ]; then
	echo "shot.sh: the game did not end by itself and was stopped" >&2
elif [ "$code" -ne 0 ]; then
	echo "shot.sh: engine exited with $code ($way)" >&2
elif [ ! -s "$capture" ]; then
	echo "shot.sh: no picture written ($way)" >&2
	code=1
else
	mv "$capture" "$out" || exit 1
fi
exit "$code"
