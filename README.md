# Orbit

Orbit is a small game library for [CLove](https://github.com/MuresanVladMihail/CLove), written in [FH](https://github.com/MuresanVladMihail/FH). Use its plain FH modules for simulation and saves. Add sprites, screen scaling, text, sound and touch controls for 2D games, or step a Box3D scene. Each object owns its methods, so `player.setVelocity(120, 0)` works without passing an extra argument.

This repository is the one home of Orbit. Games copy it from here at a commit they name, so every game, session and contributor works from the same source.

[Browse the visual guide](index.html) · [Reference](REFERENCE.md) · [Pulse source](examples/phone/main.fh) · [Sunskip source](examples/2d/main.fh) · [Harbor source](examples/3d/main.fh) · [Licence: MIT](LICENSE)

[![Sunskip 2D with six stars over a bay](docs/flight.png)](examples/2d/main.fh)

[![Harbor 3D with a rover and a lighthouse](docs/harbor.png)](examples/3d/main.fh)

## New in 0.4.0

* [Image queues](REFERENCE.md#image-queues) load images in the background and limit GPU uploads per frame. Change the list when a scene changes and reuse work already in progress.
* [Catalogs](REFERENCE.md#catalogs) filter a list of other games, hide unavailable pages and route selections to a callback you provide.

## New in 0.3.1

* [Gamepads](REFERENCE.md#gamepads) accept per-instance trigger and stick thresholds. Single-player games can give an active stick priority over other controllers.
* [Timed sequences](REFERENCE.md#timed-sequences) handle panel timing, manual advance, skip and pause in plain FH.

## New in 0.3.0

* [Gamepads](REFERENCE.md#gamepads) track the active controller, button labels, stick repeat and vibration.
* [Menu focus](REFERENCE.md#menu-focus) works with key and controller actions or pointer presses. [Options and settings](REFERENCE.md#options-and-settings) validate, apply and save changes immediately.
* [Motion roles](REFERENCE.md#motion-roles) and glides move values with game-defined curves and support reduced motion. [Frame timing](REFERENCE.md#frame-rate-and-time) measures FPS, mean and worst frame times, and work time.

## Pulse

[Pulse](examples/phone/) is a small example you can play with a keyboard, mouse or fingers. Move the square, press the orange button for a ripple and a sound, then leave the window. When you return, a fresh press resumes play. The square remembers its position across launches.

## Games made with Orbit

Three games use Orbit today. The pictures are frames from the games themselves unless the caption says otherwise.

### Aurelia: Station 07

A first-person 3D expedition to an abandoned coastal station, with a hauler, a tracked forklift and a storm. It uses the 3D part of Orbit and lives in the CLove repository as [an example game](https://github.com/MuresanVladMihail/CLove/tree/master/opt/examples/fh/aurelia).

![Aurelia: Station 07, the tracked forklift carrying a crate along the coast at dusk](docs/games/aurelia-station-07.jpg)

### Artisan Workshop

A calm wood-inlay game at one workbench: sort the veneers, sand them, fit them into a lid and finish it. No timer and no score. It uses Orbit's nodes and models. In development.

![Artisan Workshop, the home screen on the modelled workbench](docs/games/artisan-workshop-home.jpg)

![Artisan Workshop, a finished lid with a cat](docs/games/artisan-workshop-cat.jpg)

### Idolbreakers

A pixel-art siege game for up to four players: archaeologists break cursed idols that send creatures at them from far away. It uses the 2D part of Orbit. The first build has started; **this picture is a concept mockup made from the game's art, not a frame from the game.**

![Idolbreakers, concept mockup of a siege in the desert chapter](docs/games/idolbreakers-mockup.png)

## Also made with CLove and FH

**Stuck in the Box** is an arcade platformer about a courier in a box full of zombies. It runs on the same engine and language but does not use Orbit. In development.

![Stuck in the Box, a fight in a night box](docs/games/stuck-in-the-box.png)

## Run the examples

Use a CLove build with FH and the `love.*` API. Harbor also needs the `CLOVE_3D` build option enabled. Set `CLOVE` to the absolute path of your CLove executable and start each example from its own directory, from the root of this repository.

```sh
CLOVE=/absolute/path/to/clove
(cd examples/2d && "$CLOVE")
(cd examples/3d && "$CLOVE")
(cd examples/phone && "$CLOVE")
```

All art is included. Python is optional and only used to rebuild the Harbor asset with `python3 examples/3d/build_harbor.py`.

| Example | Goal | Controls |
| --- | --- | --- |
| Sunskip | Collect the six stars above the bay | WASD or arrows to fly, R to restart |
| Harbor | Inspect a lighthouse and a physics-driven rover | A/D or arrows to orbit, Space to drop the rover, R to reset the view |
| Pulse | Move, make a ripple and save your position | WASD, arrows or the left stick to move, Space or the right button to pulse or resume |

Escape closes the examples on desktop. Set `ORBIT_PREVIEW=1` for a phone layout in Pulse on desktop. See [the phone guide](REFERENCE.md#pulse-on-desktop-and-ios) for the standalone iOS example, scripted test and development builds.

## Use it in your game

Copy the files you need from one tag into `packages/orbit/` under your game's directory. Record the tag and commit beside the copy. Send fixes here so every game can pick them up.

| Goal | Include once | Files to copy |
| --- | --- | --- |
| Logic in plain FH | `packages/orbit/orbit_logic.fh` | That file and the files it lists |
| 2D with touch, gamepads, motion, audio and saves | `packages/orbit/orbit_2d.fh` | All root FH files except `orbit.fh` and `space.fh` |
| Original 2D and 3D interface | `packages/orbit/orbit.fh` | `orbit.fh`, `core.fh`, `sprites.fh` and `space.fh` |

For the full set, include `orbit_2d.fh` followed by `space.fh`. A small game can still use just `core.fh` and `sprites.fh`.

[The reference](REFERENCE.md) includes a first program, runnable examples and [verification commands](REFERENCE.md#verification). To build locally and run the plain FH tests, use a local CLove checkout with the pinned revision available.

```sh
CLOVE_REPO=/path/to/CLove tools/engine.sh
tools/check.sh
tools/shot.sh pulse-test.png 5 GAME=examples/phone ORBIT_PREVIEW=1
```

## Where Orbit came from

Orbit was written inside the CLove repository (`opt/packages/orbit/`, pull request 28, December 2026) and moved here unchanged; the first commit of this repository is that copy. CLove still carries a copy for its own examples.

## Licence

MIT, see [LICENSE](LICENSE). The pictures under `docs/games/` show games that belong to their authors and are here only to show what Orbit is used for; the licence covers the library, its examples, tests and guide.
