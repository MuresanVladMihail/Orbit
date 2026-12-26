# Orbit reference

Every object of [Orbit](README.md), with a complete first program. [The visual guide](index.html) covers Sunskip and Harbor. [Pulse](examples/phone/main.fh) shows touch, pausing and saves.

## Install

Copy the files you need from one Orbit tag into `packages/orbit/`. Record the tag and commit beside the copy. Send changes to the library repository. The game owns callbacks, window configuration and assets. Paths to assets are relative to the game's working directory.

| Include once | Files to copy |
| --- | --- |
| `orbit_logic.fh` | That file and the files it lists. Runs in plain FH without a `love` global. |
| `orbit_2d.fh` | All root FH files except `orbit.fh` and `space.fh`. Includes logic, core and sprites. |
| `orbit.fh` | Original entry point with `core.fh`, `sprites.fh` and `space.fh`. |
| `orbit_2d.fh` and then `space.fh` | Full library including 3D. |

FH includes are textual. Avoid loading the same file twice. Individual files also work. For example, use `random.fh` alone, or `util.fh` with `text.fh` and an atlas. The sections below assume one of the entry points.

This complete `main.fh` moves a rectangle with A and D and exits with Escape. It needs no artwork.

```fh
include "packages/orbit/orbit.fh"

fn love_load() {
    let actors = OrbitGroup();
    let player = actors.add(OrbitRect(80, 90, 32, 24, [51, 218, 201]));
    let input = OrbitInput().bind("left", "a").bind("right", "d").bind("quit", "escape");
    return {"actors":actors, "player":player, "input":input};
}

fn love_update(dt, game) {
    game.input.update();
    if (game.input.pressed("quit")) { love.event.quit(); }
    let speed = 180;
    game.player.setVelocity(game.input.axis("left", "right") * speed, 0);
    game.actors.update(dt);
}

fn love_draw(game) {
    game.actors.draw();
}

fn main() {}
```

## Groups and time

- `OrbitNode()` gives an object `alive`, `visible` and `active` flags. Add your own `update(dt)` and `draw()` closures. `kill()` and `revive()` preserve visibility and activity.
- `OrbitGroup()` is a node that can contain groups, nodes and plain FH maps. `add(item)` returns the item. `size()` includes dead entries. `remove(item)` unlinks the first match. Iteration follows insertion order. Removing a future entry skips it immediately. New entries wait for the next traversal.
- `update(dt)` skips inactive or dead entries. `draw()` skips hidden or dead entries. `each(visit)` visits live entries and `each(visit, true)` includes dead entries.
- `recycle(factory)` revives the first reusable dead node, or calls the zero-argument factory and adds its result. Reset any state specific to the next use. Keep separate pools for different node types.
- `OrbitClock(hz=60, maxSteps=6)` accumulates seconds. `clock.update(dt, tick)` invokes `tick(stepSeconds)` and returns the number of steps. Catch-up is capped after long stalls. `time` is simulated time and `alpha` is the leftover fraction for interpolation.

```fh
let sparks = OrbitGroup();
let makeSpark = fn() { return OrbitRect(0, 0, 3, 3, [255, 195, 91]); };
let spark = sparks.recycle(makeSpark).setPosition(40, 60).setVelocity(0, -30);
spark.kill();
```

## Controls

Bind a string or an array of equivalent keys. Call `update()` once per input sample. `pressed` and `released` are edges, while `down` stays true as long as any bound key is held. Opposite directions cancel. A supplied `readKey(name)` can combine keyboard, touch and pad input. Call `input.forget()` when leaving and when coming back. It clears the current actions without generating edges. The next update samples keys already down and ignores each one until it lifts. A second binding still works.

```fh
let input = OrbitInput().bind("left", ["a", "left"]).bind("right", ["d", "right"]);
input.update();
let horizontal = input.axis("left", "right");
```

## 2D motion and animation

Positions use the top-left corner in world units. Velocity and acceleration use seconds. Rectangles and sprites share `x`, `y`, `width`, `height`, `vx`, `vy`, `ax`, `ay`, `setPosition(x, y)`, `setVelocity(vx, vy)` and `setScale(factor)`. Changing scale updates the bounds from the original dimensions. `a.overlaps(b)` checks for positive overlap of live, axis-aligned bounds. It does not resolve collisions.

```fh
let sheet = OrbitSheet("skimmer.svg", 120, 60);
let pilot = OrbitSprite(sheet, 120, 236).animate("glide", [0, 1], 8).play("glide");
let star = OrbitSprite("star.svg", 315, 204);
if (pilot.overlaps(star)) { star.kill(); }
```

- `OrbitRect(x, y, width, height, color)` accepts RGB or RGBA components in the range 0–255. Omit the color for white.
- `OrbitSprite(source, x=0, y=0, frameWidth=null, frameHeight=null)` takes an image path, a native image or an `OrbitSheet`. The whole image is one frame by default. Share a sheet to reuse the image and quads across many sprites.
- Sheet frames start at zero and run left to right, then top to bottom. Cells must divide the image exactly. `animate(name, frames, fps, loop=true)` registers a clip. `play(name)` preserves playback if already playing. `play(name, true)` restarts. A non-looping clip holds its last frame and sets `finished` after the last frame duration.
- For a custom drawing function, create `OrbitActor2D(x, y, width, height)` and assign its `paint(screenX, screenY, screenWidth, screenHeight)` closure.
- Assign an `OrbitCamera(width, height, zoom=1)` to each scrolling actor's `camera` field. Call `camera.follow(player)` after movement or `centerOn(x, y)` at any time. `worldToScreen(x, y)` and `screenToWorld(x, y)` return coordinate pairs. Keep the HUD camera null for fixed placement.

## 3D models and physics

The following setup uses the named meshes inside [harbor.glb](examples/3d/harbor.glb). Put the asset alongside your game's `main.fh`. Coordinates use metres with +Y up, camera forward along −Z and angles in radians.

```fh
let world = OrbitWorld3D("harbor.glb");
world.add(OrbitModel("station").setPosition(3, 0, -3)
    .setRotation(0, 0.45, 0).setScale(0.9));
world.spawn("static", null, 0, -0.5, 0, 7, 0.5, 7);
let rover = world.spawn("rover", "rover", 0, 4, 0, 1.2, 0.84, 1.6);
let view = OrbitView3D(-4, 3, 8).lookAt(0, 1.8, 0);
view.sky = "sky";
view.water = "sea";
```

Call `world.update(dt)` from `love_update` and `view.draw(world, world.clock.time)` from `love_draw`. Store the world and view on your game state between callbacks. Draw your 2D overlay after the view returns.

- `OrbitWorld3D(path)` loads the engine's single active scene and acts as a group. Loading a new scene invalidates previous models and body IDs. The world steps its children and Box3D at 60 Hz. Set `world.active = false` to pause simulation.
- `OrbitModel(mesh)` wraps a named mesh. Chain `setPosition(x, y, z)`, `setRotation(pitch, yaw, roll)` and `setScale(scale)`. Draw it inside an active 3D pass.
- `world.spawn(kind, mesh, x, y, z, hx, hy, hz, yaw=0)` adds a body at its centre with half-extents. Supported kinds are `static`, `player`, `cargo`, `rover` and `patrol`. Use a null mesh for an invisible collider. The player capsule needs a half-height greater than its radius.
- `OrbitBody(id, mesh)` wraps an existing native body. `position()` returns an XYZ array. `move(vx, vz, jump=0, yaw=0)` controls a player, rover or patrol. `place(x, y, z, yaw=0)` resets velocity and enables the body. `kill()` disables physics. `revive()` restores the saved position with zero yaw. Use `place` for another orientation. Removing a body from a group alone leaves its physics enabled.
- `OrbitView3D(x, y, z)` exposes `setPosition(x, y, z)`, `lookAt(x, y, z)`, `yaw` and `pitch`. Optional `sky` and `water` names select the sky and water layers. `draw(scene, time=0)` brackets the rendering pass and closes it even on a drawing error.

## Run the short examples

Each FH block below fits inside `fn main() { ... }`. Run it from the Orbit root with `.engine/fh demo.fh`. Put `include "orbit_logic.fh"` above the function for plain FH. For the 2D examples use these two lines instead. Run `.engine/fh tests/fixtures.fh` once first. It writes a synthetic atlas description and empty audio paths under `.engine/fixtures`. Only the test engine uses these files. Real CLove needs real images and sound.

```fh
include "tests/headless/love.fh"
include "orbit_2d.fh"
```

### Registry and events

Constructor order defines the zero-based number of each member. Append new members to preserve saved numbers. The registry calls each factory once. `emit` queues the supplied map. Dispatch after the simulation step so listeners see a complete update.

```fh
let kinds = OrbitRegistry("shape", [["disk", fn() { return {"radius": 4}; }]]);
let events = OrbitEvents(["created"]);
let radius = 0;
events.on("created", fn(e) { radius = kinds.at(e.kind).radius; });
events.emit("created", {"kind": kinds.get("disk").n});
assert(radius == 0);
events.send(events.take());
assert(radius == 4 && events.count("created") == 1);
```

### Random streams and reusable objects

A seed is one integer or an array of nonnegative 32-bit words. Seed order matters. Save the stream state alongside your world. `below(n)` excludes n, `between(a,b)` includes both ends. `shuffle` works in place. Reset every field you need after taking an object from a pool.

```fh
let r = OrbitRandom([1, 2, 7]);
let state = r.save();
let value = r.below(20);
r.load(state);
assert(r.below(20) == value);
let pool = OrbitPool(fn() { return {}; });
let dot = pool.get();
dot.x = value;
pool.give(dot);
let next = pool.get();
next.x = 0;
assert(pool.made == 1);
```

### Helpers and environment

Read settings once at startup. An unset variable reads as an empty string. `orbit_env_on` is false for that string and for `"0"`. Angles use degrees clockwise from the positive X axis. `orbit_same` returns the empty string for equal data or the first difference.

```fh
let size = orbit_clamp(orbit_env_int("DEMO_SIZE", 4), 1, 10);
assert(size >= 1 && orbit_floor(-0.2) == -1);
assert(orbit_approach(2, 8, 3) == 5 && orbit_turn(350, 10) == 20);
assert(orbit_same([orbit_round(2.5)], [3]) == "");
```

### Grid and flow field

The grid keeps its row-major array. Coordinates are pixels except for `set`, `tile_at` and the row-major source indices. A set bit blocks a matching mask. `move` slides a box along a wall. `flood` costs 5 per straight step and 7 per diagonal. A field uses four directions with unit costs. Finish a new field in slices before swapping it in.

For replay compatibility, `clear` keeps the original floating-point traversal. A line exactly grazing a tile corner can give different answers in reverse if the crossing times round differently. Keep the endpoint order consistent when replaying a query.

```fh
let grid = OrbitGrid(3, 2, [0, 1, 0, 0, 0, 0], 16);
assert(!grid.clear(8, 8, 40, 8, 1));
assert(grid.flood([0], 1, 100, null)[2] == 20);
let field = OrbitField(grid, 1);
field.start([0]);
while (!field.step(2, 10)) {}
field.swap();
assert(field.steps(40, 8) == 4);
```

### Spatial hash

Rebuild after movement, then query that snapshot. Reuse an output array and read only its first `n` entries. `push(i, reach)` writes a bounded separation vector to the indexed object's `px` and `py`.

```fh
let index = OrbitHash(100, 100, 16);
index.rebuild([{"x": 4, "y": 2}, {"x": 80, "y": 60}]);
let out = [];
let n = index.near(5, 2, 3, out);
assert(n == 1 && out[0].x == 4);
```

### Versioned saves

The platform returns a writable folder ending in a slash. Check it before writing. The example uses the local build folder. Writes go through a new file, retaining one older copy. A damaged or missing file can fall back to that copy (`error == "old"`). A newer schema returns null and `"newer"`. Pass an array of upgrade functions indexed from zero for the step from version 1 to 2. Reading does not rewrite a file.

```fh
let store = OrbitStore({"save_dir": fn() { return ".engine/"; }});
assert(store.write("demo.json", 1, {"x": 7}));
let p = store.read("demo.json", 2, [fn(d) { d.y = 4; return d; }]);
assert(p.x == 7 && p.y == 4);
```

### Scene stack

Only the top scene updates. Transparent scenes also show the scene below. Changes requested by callbacks wait for the callback to finish.

```fh
let stage = OrbitStage();
stage.push({"update": fn(dt) { stage.push({"see_through": true}); }});
stage.update(0.01);
assert(stage.depth() == 2);
stage.pop();
assert(stage.depth() == 1);
```

## 2D examples

### Platform, screen and following camera

The desktop platform can create a per-user folder with `save_dir("YourGame")`. Subsequent calls without an argument return that path. Resize the screen on startup and each window resize. `safe` is in virtual pixels. Pass the top-left world camera to the scene and leave the HUD fixed. The following camera extends `OrbitCamera` with bounds, look-ahead, kick, freeze and shake.

```fh
let desktop = OrbitPlatform("desktop");
let screen = OrbitScreen(desktop, {"base_w": 320, "base_h": 180, "max_w": 400});
screen.resize(960, 540);
let camera = OrbitFollowCamera(screen.w, screen.h);
camera.target(160, 90);
camera.update(1.0 / 60);
screen.begin_scene(camera);
screen.end_scene();
screen.begin_hud();
screen.end_hud();
screen.present();
assert(screen.to_virtual(480, 270)[0] == 160);
```

### Atlas and sprite layers

A JSON atlas names a sibling image. Each frame has `x,y,w,h,ox,oy` in pixels. An animation gives frame names, fps and a loop flag. Frame maps and quads are shared. A layer takes a capacity and a height in sorting rows. Sort by the last argument to `add` below, with ties in insertion order. Extra submissions increment `dropped`.

```fh
let atlas = OrbitAtlas(".engine/fixtures/atlas.json");
let layer = OrbitLayer(atlas, 16, 180);
layer.begin(0);
layer.add(atlas.at(atlas.anim("alternate"), 0.4), 24, 50, 50);
layer.draw();
assert(layer.count == 1);
```

### Tilemap

The painter runs once per tile when a chunk is built. Draw a visible rectangle in world pixels. Mark a changed tile with `redo(tx,ty)`. Set `budget` to limit chunk builds per draw.

```fh
let atlas = OrbitAtlas(".engine/fixtures/atlas.json");
let floor = OrbitTilemap(atlas, 8, 8);
let tile = atlas.frame("tile");
floor.set_painter(fn(x, y, put) { put(tile, x * 16, y * 16); });
floor.draw(0, 0, 128, 128);
assert(floor.built == 1);
```

### Batched text

Each font sheet supplies printable ASCII glyphs starting at space, `cell_w`, `cell_h` and `line_h`. Name the frames `font_small/c32` through `font_small/c126` for the default font. Use `plain` for a simple Latin fallback. Flush before changing canvases, transforms or shaders.

```fh
let text = OrbitText(OrbitAtlas(".engine/fixtures/atlas.json"));
let lines = text.wrap("one two", "font_small", 18);
assert(text.width(lines) == 18);
text.draw(lines, 2, 2);
text.flush();
```

### Sound effects

Provide a table and a folder ending in a slash. A row controls simultaneous voices, priority, pitch and level. Call `update` once per frame. `play` returns false when no voice can start. `prepare` loads several files per update. The test engine is silent.

```fh
let row = {"files": ["tone.wav"], "level": 0.5, "voices": 2,
           "priority": 3, "pitch": [1.0, 1.0]};
let sound = OrbitSound({"master": 1.0, "mix": {}, "sounds": {"hit": row}}, ".engine/fixtures/");
sound.play("hit");
sound.update(0.016);
sound.stop("hit");
```

### Music

Supply a single Ogg file or three streams with suffixes `_calm`, `_light` and `_fight`. Start them together by track name without the extension. Pressure ranges from 0 to 1. Call `tune(false)` to fade the light layer out at the next loop. `duck` takes a level and seconds. A stinger plays separately.

```fh
let music = OrbitMusic(".engine/fixtures/");
music.play("first");
music.pressure(0.5);
music.tune(true);
music.update(0.016);
music.mute(true);
```

### Touch controls and pinch

Construct `OrbitTouch(platform, readKey)` with a platform and an optional fallback reader for keys or gamepads. Add controls in drawing order. The topmost available control under a press owns it until release. Forward the whole event array to `touch_pressed`, `touch_moved`, `touch_released`, `mouse_pressed` and `mouse_released` from the corresponding CLove callbacks. Keep the mouse event's fourth field so synthetic clicks are ignored. Call `update()` before sampling actions. It polls for missed releases. A quick press between frames lasts one sample. Call `cancel_all()` on focus loss.

The safe rectangle is `[x,y,width,height]` in absolute points. Each control accepts a final optional paint function `fn(control, pixelsPerPoint)`. Call `draw()` once per frame. Multiply coordinates by the scale when drawing in pixels. Resizing repositions controls and drops existing contacts. Use `resize()` to check immediately. Set `enabled` to false to hide and disable a control.

```fh
let touch = OrbitTouch(OrbitPlatform("desktop"));
let middle = fn(a) { return [a[0]+a[2]*0.75, a[1]+a[3]*0.5]; };
let button = touch.add(OrbitTouchButton("dash", {"center":middle}));
let stick = touch.add(OrbitStick("move", {"dead_zone":5}));
let input = OrbitInput(touch.read_key).bind("dash", ["space","touch:dash"]);
input.bind("right", "touch:move:right");
touch.touch_pressed([1,button.x,button.y,0,0,1,false]);
touch.touch_pressed([2,40,50,0,0,1,false]);
touch.update([[1,button.x,button.y,1,false],[2,80,50,1,false]]);
input.update();
assert(input.pressed("dash") && input.down("right") && stick.axis_x > 0);
assert(touch.pinch().factor < 1);
touch.cancel_all();
```

* `OrbitStick` starts under the finger in its `zone(safe)` rectangle, by default the left half. `center(safe)` places it at rest. `dead_zone`, `reach`, `leash` and `radius` are points. Beyond the leash the ring follows. The normalized axes are `axis_x` and `axis_y`. Draw the knob at `x+offset_x, y+offset_y`. Bind `touch:move` for contact or append `:left`, `:right`, `:up` or `:down` for the `digital` threshold.
* `OrbitTouchButton` takes `shape` of `"circle"` or `"box"`, `size` (56 points by default), optional box `width` and `height`, and extra hit margin `slop`. No dimension falls below 44 points.
* `pinch()` returns null or a snapshot of the first pair with center `x,y`, displacement `dx,dy`, distance in points and relative scale `factor`. A stationary finger counts. An explicit array passed to `update` replaces the poll for tests. Deliver press events first.

### Half-screen zones, taps and holds

`OrbitTouchZone` turns one half of the safe area into a button. Forward the action's edges to `OrbitTap` to handle all bindings alike. The hold callback runs once at the threshold. Only a shorter release fires a tap. For direct pointer handling, supply the recognizer as a button's `tap` option instead. An outside release then cancels. Use a string or integer source ID. Call `cancel()` on interruption.

```fh
let layer = OrbitTouch(OrbitPlatform("desktop"));
layer.add(OrbitTouchZone("go", "right"));
let input = OrbitInput(layer.read_key).bind("go", ["touch:go", "space"]);
let result = "";
let tap = OrbitTap(0.25, fn(id) { result = "tap"; }, fn(id) { result = "hold"; });
let sample = fn(dt, contacts) {
    layer.update(contacts);
    input.update();
    if (input.pressed("go")) { tap.press("go"); }
    if (input.released("go")) { tap.release("go"); }
    tap.update(dt);
};
layer.touch_pressed([7,800,100,0,0,1,false]);
sample(0.3, [[7,800,100,1,false]]);
layer.touch_released([7,800,100,0,0,0,false]);
sample(0.01, []);
assert(result == "hold");
```

### Focus and visibility

Forward `love_focus(on)` to `away.focus(on)` and `love_visible(on)` to `away.visible(on)`. Call `update(dt)` every frame, including while paused. The first loss calls `on_leave("focus")` or `on_leave("hidden")`. When both signals are back, `on_back()` runs once. Keep the menu up until a new press. Check `accepts_input()` at the press callback to discard the click that returned focus.

```fh
let input = OrbitInput().bind("resume", "space");
let pauses = 0;
let paused = false;
let away = OrbitAway(fn(why) {
    pauses++;
    paused = true;
    input.forget();
}, fn() { input.forget(); }, {"test":true, "has_window":false});
away.focus(false);
away.visible(false);
away.focus(true);
assert(away.away && pauses == 1);
away.visible(true);
assert(!away.away && !away.accepts_input());
for (let i=0; i<4; i++) { away.update(0.1); input.update(); }
assert(away.accepts_input() && paused);
```

By default Orbit checks desktop focus after two seconds if no focus event arrived. Pass `has_window` from the platform to skip this on phones. Hidden runs, screenshots and `{"scripted":true}` suppress the callbacks. Use `{"test":true}` to exercise them anyway. Call `mode_change()` before changing window mode, or `purchase(true)` before opening a system purchase dialog and `purchase(false)` when it closes. Visibility loss still counts. The game decides what to save, silence or pause.

### Phone platform

`OrbitPhone()` gets its safe rectangle in pixels from CLove. Divide by `pixels_per_point()` to place controls. `OrbitTouch` already does that. Set `c.organization` and `c.identity` in the game's `love_config`. Pass the platform to `OrbitStore` after checking `save_dir()`. An empty result means the engine has no writable directory available. The following example supplies the two phone calls to the test engine.

```fh
love.graphics.getDPIScale = fn() { return 3.0; };
love.filesystem = {"getSaveDirectory":fn() { return "fixture"; }};
let phone = OrbitPhone();
assert(!phone.has_window() && !phone.can_quit());
assert(phone.save_dir() == "fixture/");
assert(phone.safe_area()[2] / phone.pixels_per_point() == 320);
```

### Phone preview on desktop

`OrbitPhonePreview()` defaults to 852 by 393 points in landscape, insets of 59, 0, 59 and 21 points (left, top, right, bottom) and scale 1.5. `window_size()` gives the requested pixel size. At runtime the safe rectangle follows the actual window, rounded inward. Call `save_dir(game)` once to select a separate desktop save folder with a `-phone-preview` suffix.

```fh
let p = OrbitPhonePreview({"points":[393,852], "insets":[0,59,0,34], "scale":2});
let pixels = p.window_size();
love.graphics.getWidth = fn() { return pixels[0]; };
love.graphics.getHeight = fn() { return pixels[1]; };
assert(p.pixels_per_point() == 2);
assert(p.safe_area()[1] == 118 && p.safe_area()[3] == 1518);
```

## Verification

Build from a local CLove checkout and run the plain FH tests from the Orbit root.

```sh
CLOVE_REPO=/path/to/CLove tools/engine.sh
tools/check.sh
tools/check.sh tests/world/kit_random.fh
CLOVE="$PWD/.engine/clove"
```

The build uses CLove `32810a3a` by default. Override with `PIN` to check a different local revision. The build directory `.engine/` is disposable, including the test fixtures inside it.

Run from the directory that holds `orbit.fh` with `CLOVE` set to the absolute path of your CLove executable. Both commands need a working graphics context. The first suite can run with a 2D build.

```sh
(cd tests && CLOVE_NO_ERROR_SCREEN=1 "$CLOVE")
(cd examples/3d && ORBIT_TEST=1 CLOVE_NO_ERROR_SCREEN=1 \
    CLOVE_SCREENSHOT_FRAME=30 CLOVE_SCREENSHOT="$PWD/harbor-test.png" "$CLOVE")
```

The core and 2D tests print `CLOVE_TEST_OK` after drawing. Harbor prints `ORBIT_3D_OK` after checking model transforms, errors, fixed stepping, pause, body movement and revival. Check that the screenshot was written to confirm rendering completed.

### Pulse on desktop and iOS

For a desktop preview run `tools/shot.sh pulse-test.png 5 GAME=examples/phone ORBIT_PREVIEW=1`. For an iOS build, `tools/stage-phone.sh` copies the example and its dependencies to `.engine/phone-example`. This is a standalone game directory with a local `packages/orbit/`. Run the staging command again after a source change.

To exercise the scripted driver, stage with `tools/stage-phone.sh --test`. It replaces the update loop in the copy, enables focus testing and counts native finger presses. With an iOS simulator build of CLove configured with `-DCLOVE_TEST_INPUT=ON`, set `CLOVE_TEST_INPUT=touch` on first launch. The driver checks native callbacks, drags the stick, taps the button, loses both focus and visibility, tests the return click and resumes on a fresh press. Expect `ORBIT_SAVED` with the horizontal position and `ORBIT_PAUSE_OK`. Relaunch the same installation with `ORBIT_READ` set to that position and the input fixture disabled. Expect `ORBIT_RESTORED`. Re-stage without `--test` for play.

For a signed development build, run `tools/phone.sh GAME_DIR [SETTINGS_FILE]` on a Mac with Xcode, CMake and a configured signing team. Only `tools/phone.sh --install GAME_DIR [SETTINGS_FILE]` installs. It uses the chosen device and the game's existing bundle identifier to update the app in place. The helper never uninstalls or launches the app.

Keep the settings file local and out of version control. The default is `GAME_DIR/tools/phone.settings`. Add `tools/phone.settings` and `.engine/` to your game’s `.gitignore` before entering any IDs. If you choose a custom path, keep it outside the checkout or ignore it too. Write one plain `KEY=value` per line without shell quoting. Spaces in values are allowed.

| Setting | Meaning |
| --- | --- |
| `ENGINE_REPO`, `ENGINE_COMMIT` | Local CLove repository (absolute path or relative to the game) and a commit hash |
| `APP_NAME`, `DISPLAY_NAME` | Executable name and optional home screen label |
| `BUNDLE_ID`, `TEAM_ID` | App identifier and Xcode development team |
| `VERSION`, `BUILD_NUMBER` | Release version and build number |
| `DEVICE_ID` | Device identifier required only for installation |
