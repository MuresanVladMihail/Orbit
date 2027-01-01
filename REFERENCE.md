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

### Timed sequences

`OrbitSequence(durations)` copies a non-empty array of positive durations in seconds. Show panel zero on entry. Read `index`, `time` on this panel and `age` across panels. The caller supplies the pictures, text, sound and completion actions.

```fh
let panels = OrbitSequence([1.5, 2, 0.75]);
assert(panels.update(0.5) == null && panels.index == 0);
panels.pause(true);
assert(panels.update(4) == null && panels.age == 0.5);
panels.pause(false);
assert(panels.update(0, "next") == "next" && panels.index == 1);
assert(panels.update(2) == "next" && panels.time == 0);
assert(panels.update(0.75) == "done" && panels.done);
panels.restart();
assert(panels.update(0, "skip") == "skip" && panels.done);
```

Call `update(dt, action)` once per frame. Omit the action to advance automatically. The result is null while waiting, paused or already finished. A timeout or `"next"` starts one new panel at time zero and returns `"next"`. A long frame still gives that panel its full duration. Leaving the final panel returns `"done"`. The `"skip"` action takes precedence and returns `"skip"`. Both completion results occur once. At that point `index` equals the panel count, so check `done` before indexing. `restart()` resets both clocks and clears pause.

### Catalogs

`OrbitCatalog(data, open_page=null, limit=null)` takes a trusted map supplied by the game. It keeps entries in list order, excluding the current game and entries without a usable ID or page. The game owns file loading, wording, layout and the action behind each page.

```fh
let data = {"here":"home", "all":"shelf", "mail":"news", "games":[
    {"id":"home", "page":"current"},
    {"id":"a", "page":"detail-a"},
    {"id":"b", "page":"detail-b"}
]};
let opened = [];
let catalog = OrbitCatalog(data, fn(page) { append(opened, page); return true; }, 1);
assert(catalog.any() && catalog.listed == 3 && catalog.total == 2);
assert(len(catalog.games) == 1 && catalog.games[0].id == "a");
assert(catalog.open(catalog.games[0].page) && opened[0] == "detail-a");
assert(!catalog.open("current") && !catalog.open("detail-b"));
assert(!OrbitCatalog(data).any());
```

* `data.games` is an array of maps. Each entry has a numeric or nonblank string `id` and a nonblank string `page`. Match `data.here` by ID. Extra fields are preserved. Treat returned entries as read-only and rebuild the catalog when the source changes.
* With a callback, `listed` counts all input rows and `total` counts eligible rows. A positive integer `limit` caps `games` after filtering. Omitting it shows all eligible rows.
* `mail` and `all` are optional page strings. A missing page becomes `""`. A mailing list alone can make `any()` true. A link to the full catalog alone cannot.
* `open(page)` calls the supplied function only for a visible entry, `mail` or `all`. Only a return value of `true` means success. A declined request or a callback error returns `false`. Orbit treats pages as opaque strings. The caller validates external destinations and decides when to ask for confirmation or save progress.

With no page handler the catalog is empty. The pinned CLove build lacks `love.system.openURL`. On builds that expose it, a game may pass it as the callback for trusted HTTPS links. The example uses a local callback and opens nothing outside the program.

### Options and settings

An `OrbitOption` describes a choice with a default and a callback. Its values must be distinct strings, numbers or booleans. A choice wraps by default. Pass `false` as the fourth argument for a slider that stops at either end. The game supplies labels and decides which options to offer.

```fh
let range = OrbitOption([0, 0.5, 1], 0.5, null, false);
assert(range.knows(0) && range.at(0.5) == 1 && range.at(2) == -1);
assert(range.next(1, 1) == 1);
let toggle = OrbitOption([false, true], false);
assert(toggle.next(true, 1) == false);
```

`OrbitSettings(registry, store, file)` reads version 1 from an `OrbitStore` and applies each value once in registry order with `start=true`. Invalid or missing values use the default. Omit the store to work in memory. With a store, select a writable platform folder first. The default file is `settings.json`. Its data map keeps settings under `values` by option ID.

```fh
let volume = 0;
let apply = fn(v, start) { volume = v; };
let options = OrbitRegistry("options", [
    ["volume", fn() { return OrbitOption([0, 0.5, 1], 0.5, apply, false); }]
]);
let store = OrbitStore({"save_dir":fn() { return ".engine/"; }});
let prefs = OrbitSettings(options, store, "example-settings.json");
prefs.reset();
assert(volume == 0.5);
assert(prefs.change("volume", 1) && volume == 1);
let restored = OrbitSettings(options, store, "example-settings.json");
assert(restored.get("volume") == 1);
restored.reset();
```

`set(id, value)`, `change(id, -1 or 1)` and `reset()` return whether anything changed. A change runs the callback with `start=false` and saves immediately. Reset writes once. If a write fails, the new value remains active. Check `dirty` and `error` and retry with `save()`. A newer schema is protected from overwrites. Unrelated fields survive a write.

### Menu focus

Pass a list of items with unique string IDs. Optional fields are `enabled` and `box` in the game's own coordinates. Send keyboard and controller actions to `action`. Up and down skip disabled rows. For grids supply `cols` to enable left and right and step vertically by column. In lists the game can use left and right for option changes. Set `wrap` to allow cycling within a row or column.

```fh
let menu = OrbitMenuFocus([
    {"id":"first", "box":[0,0,120,56]},
    {"id":"second", "enabled":false},
    {"id":"third", "box":[0,112,120,56]}
], {"back":"close"});
menu.action("down");
assert(menu.action("confirm") == "third");
menu.press(7, 12, 4);
assert(menu.release(7, 18, 30) == "first");
assert(menu.action("back") == "close");
```

`id()` gives the current ID or null. `focus` is the zero-based index or -1. Use `focus_id(id)` for a specific enabled item and `refresh()` after changing availability. Rebuild the menu if the order or IDs change. Pass actual pointer movement to `hover(x,y)`. Only the pointer that pressed a row can choose it on release. Use `cancel()` on focus loss or layout change. A key or pad action cancels a pending pointer press.

### Frame rate and time

`OrbitFPS(period, clock)` defaults to half a second and `os_monotonic`. Call `tick()` at the same point in each frame. It returns null until a period closes. Read `last` to draw the latest result. Bracket work with `begin()` and `finish()` to separate time spent updating or drawing from the full frame. Call `reset()` after an absence. This example injects a clock in seconds.

```fh
let now = 0.0;
let meter = OrbitFPS(0.5, fn() { return now; });
meter.tick();
for (let i=0; i<10; i++) {
    meter.begin();
    now = now + 0.01;
    meter.finish();
    now = now + 0.04;
    meter.tick();
}
assert(meter.last.count == 10 && math_abs(meter.last.fps - 20) < 0.001);
assert(math_abs(meter.last.work_ms - 10) < 0.001);
```

`mean_ms` and `worst_ms` include all elapsed time between ticks. `work_ms` is mean work time per frame.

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

### Image queues

Use `OrbitImageQueue()` for a scene that can show images as they become ready. Use `OrbitImageQueue(true)` to deliver results in the order of the latest request list. The queue owns pending work. The caller keeps the resulting images and decides how to handle failures.

```fh
let queue = OrbitImageQueue(true);
queue.replace(["near.png", "far.png", "near.png"]);
let images = {};
let step = fn() {
    let rows = queue.step(2, 1);
    for (let i=0; i<len(rows); i++) {
        let row = rows[i];
        assert(row.error == null, row.path);
        images[row.path] = row.image;
    }
};
step();
assert(!queue.idle());
step();
step();
assert(queue.idle() && images["near.png"] != null && images["far.png"] != null);
```

The example uses the stand-in engine, where the first call schedules both paths and each subsequent call loads one. In CLove, call `step` once per update until `idle()` is true. Worker times vary. See the [native test](tests/images/main.fh) for a complete loop.

* `replace(paths)` replaces the batch with an array of nonempty file paths. Supply only images you still need, excluding cached ones. The first occurrence of each path sets its position. Matching jobs and undelivered results survive a replacement. A path requested again after delivery starts new work.
* `step(max_jobs, max_uploads, seconds=null)` first collects earlier jobs, then fills free slots. Both limits are positive integers. Reducing the job limit lets existing jobs finish. The upload limit also caps the number of results returned and counts failed or discarded completions. Each row has `path` and either `image` or `error`. The time limit is checked between operations. A single upload can overrun it. A zero budget does no work.
* CLove decodes images on workers and uploads them on the main thread. A build without `love.asset` uses `love.graphics.newImage` on the main thread under the same limits. A failed worker request reports an error once. The pinned engine retains failed jobs until shutdown, even after a call to `love.asset.take`. Prefer a placeholder for a missing file and avoid retrying every frame.
* To stop requesting the batch, call `replace([])` and **keep stepping the queue until idle**. Unstarted paths disappear immediately. CLove cannot cancel submitted jobs, so the queue collects and discards unwanted results. Keep the queue alive across scene changes.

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

On an OS cancellation (`t[7] == true`), `touch_released(t)` cancels only that finger's capture, clears its queued press and returns the control name. An ordinary lift, a legacy seven-field event or a missing capture returns `null`. Buttons with a `tap` option discard the pending tap automatically. If you drive a separate recognizer from action edges, cancel its matching source before the next sample. For example, `if (layer.touch_released(t) == "go") { tap.cancel("go"); }` clears the pending action in the zone example below.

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

### Motion roles

An `OrbitMotion` instance resolves names from a game-supplied table. Each role has a CLove easing name and duration in seconds. Use `ease(name, fraction)` for normalized time, `at(name, elapsed, delay)` for elapsed seconds, or `loop(name, elapsed)` for a repeating round trip. Zero duration finishes immediately after any delay.

```fh
let motion = OrbitMotion({"slide":{"ease":"outBack", "time":1, "off_time":0.2, "travel":0}});
assert(motion.at("slide", 0.8) > 1);
motion.reduce(true);
assert(motion.role("slide").ease == "outCubic");
assert(motion.at("slide", 0.2) == 1 && motion.loop("slide", 1) == 0.5);
```

Reduced motion replaces back, elastic and bounce curves with cubic curves in the same direction. Supply `off` to choose another easing. `off_time` defaults to 60% of the original duration. Use `role(name).travel` to scale decorative displacement. It defaults to 1. Loops rest at 0.5.

### Gliding to a goal

`OrbitGlide(motion, role, value)` takes a scalar or a numeric array. Repeating the same goal keeps the current trip. Changing the goal restarts from the current value. Each trip uses the motion setting in effect when it begins. Use `set(value)` to settle immediately, or `to_as(goal, role)` to select a role for one trip.

```fh
let motion = OrbitMotion({"move":{"ease":"linear", "time":1}});
let cursor = OrbitGlide(motion, "move", [0,0]);
cursor.to([40,20]);
assert(cursor.update(0.5) && cursor.value[0] == 20);
cursor.to([60,80]);
assert(!cursor.update(1) && cursor.value[1] == 80);
```

### Gamepads

Call `poll(dt)` once per update. Forward `love_joystickpressed(j)` to `pads.pressed(j[0],j[1])` and `love_joystickreleased(j)` to `pads.released(j[0],j[1])` to keep taps between polls. The same transition seen twice counts once. `list()` gives connected devices. By default, `active()` selects the last device used. `shown()` falls back to the first connected device, then null. Read `label(pad, button)` for a prompt. The engine's label takes precedence over the family fallback.

```fh
let pads = OrbitPads();
let device = headless_pad_plug("ps5");
device.buttons.a = true;
device.axes[1] = 0.8;
pads.poll(0.016);
let pad = pads.active();
assert(pads.label(pad, "a") == "cross" && pads.held(pad, "a"));
let menu = OrbitMenuFocus([{"id":"a"}, {"id":"b"}]);
# Read all events, including frames with zero or several presses.
pads.take_plugged();
let moves = pads.take_moves();
for (let i=0; i<len(moves); i++) { menu.action(moves[i].direction); }
let edges = pads.take_edges();
let choice = null;
for (let i=0; i<len(edges); i++) {
    if (edges[i].down && edges[i].button == "a") { choice = menu.action("confirm"); }
}
assert(choice == "b");
pads.set_level(0.5);
assert(pads.vibrate(pad, 0.25, 0.75, 0.1));
headless_pad_unplug(device);
pads.poll(0.016);
let gone = pads.take_gone();
assert(len(gone) == 1 && gone[0].was_active);
```

The example plugs in a test device. Real controllers are discovered automatically. Drain each queue every frame, even when discarding events.

| Queue | Each record |
| --- | --- |
| `take_plugged()`, `take_gone()` | A pad with `id`, `name`, `kind`, `gamepad`, `motor`, `connected`, `was_active` |
| `take_edges()` | `pad`, `button`, `down`. Map button names to actions in the game. |
| `take_moves()` | `pad`, `direction` from the active left stick, ready for `menu.action` |

Read `stick(pad, "left")` or `stick(pad, "right")` for two axes. The default trigger thresholds are 0.5 and 0.4. Menu repeat defaults to `set_repeat(0.6, 0.4, 0.4, 0.12)` for enter threshold, exit threshold, initial delay and interval in seconds. It emits at most one move per poll. Raw devices use numbered buttons, their first two axes and the first hat.

Pass a map to `OrbitPads` to tune one reader. A trigger presses at or above `trigger_on` and releases below `trigger_off` (`0 < off < on <= 1`). By default, radial tilt activates either stick at `wake_on` and resets its activation at or below `wake_off` (`0 <= off < on <= 1`, defaults 0.45 and 0.25). Supply a single `wake_off` or a pair `[left, right]` for different dead zones. The left stick uses the lower of each wake and menu threshold. Axis values are unchanged. Apply movement curves in the game.

```fh
let pads = OrbitPads({"trigger_on":0.30, "trigger_off":0.20,
                      "wake_on":0.30, "wake_off":[0.20,0.25], "stick_priority":true});
let first = headless_pad_plug("standard");
let other = headless_pad_plug("standard");
first.axes[0] = 0.35;
other.buttons.a = true;
pads.poll(0.016);
assert(pads.active().id == first.id && len(pads.take_edges()) == 0);
first.axes[0] = 0;
other.buttons.a = false;
pads.poll(0.016);
other.buttons.a = true;
pads.poll(0.016);
assert(pads.active().id == other.id && len(pads.take_edges()) == 1);
```

For one player with several controllers, `stick_priority` resolves input at the end of `poll`. Read events and held buttons after that call. The active device keeps control while either stick has nonzero tilt at or above its neutral threshold, even if the player switches sticks. In a tie, the active controller wins, then the first in the device list. A press on another device during that interval is ignored until released and pressed again. Releases of previously accepted buttons still arrive. When all sticks rest, a fresh button press can select any device.

If the active device disconnects or a read fails in this mode, another tilted controller can take over. A read failure releases accepted buttons. A device still listed by the engine stays connected. Its first complete sample after a failure establishes which controls must return to neutral before acting again.

`set_level(0..1)` scales future pulses. Zero stops vibration. `vibrate(pad, low, high, seconds)` reports whether the motors accepted a pulse. Use `stop(pad)` or `stop()` for all. Call `reset()` on focus loss and return to stop motors, clear actions and suppress held controls until neutral. Discovery events remain available.

## Verification

Build from a local CLove checkout and run the plain FH tests from the Orbit root.

```sh
CLOVE_REPO=/path/to/CLove tools/engine.sh
tools/check.sh
tools/check.sh tests/world/kit_random.fh
CLOVE="$PWD/.engine/clove"
```

The build uses CLove `32810a3a` by default. Override with `PIN` to check a different local revision. The build directory `.engine/` is disposable, including the test fixtures inside it.

Run `tools/check-images.sh` after the local build to load two images through CLove workers in a hidden window. It needs a graphics context. Expect `ORBIT_IMAGES_OK`.

For a native controller test run `tools/check-pads.sh` after the local build. It builds a separate CLove executable with its SDL input fixture in `.engine/input/`. This test needs a working graphics context. It opens a hidden window with dummy audio and checks startup devices, hot-plug events, menu input, tween updates, vibration levels and disconnection. Expect `ORBIT_PADS_OK`.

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
