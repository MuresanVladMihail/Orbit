#!/bin/bash
# Prepare the phone example as a standalone game for CLove's iOS bundler.
set -eu
cd "$(dirname "$0")/.."
dest=.engine/phone-example
mkdir -p "$dest/packages/orbit"
cp examples/phone/{config.fh,paint.fh,pulse.fh,ping.wav} "$dest/"
sed 's|../../orbit_2d.fh|packages/orbit/orbit_2d.fh|' examples/phone/main.fh > "$dest/main.fh"
for source in *.fh; do
    case "$source" in orbit.fh|space.fh) continue ;; esac
    cp "$source" "$dest/packages/orbit/"
done
if [ "${1:-}" = "--test" ]; then
    # Keep the application callbacks, replacing only the frame driver
    # and counting native finger presses before forwarding them.
    sed -e 's/pulse = Pulse();/pulse = Pulse(true);/' -e '/^fn love_update(/d' -e 's/^fn love_touchpressed(/fn pulse_press(/' \
        "$dest/main.fh" > "$dest/driver.fh"
    cat tests/phone_driver.fh >> "$dest/driver.fh"
    mv "$dest/driver.fh" "$dest/main.fh"
fi
