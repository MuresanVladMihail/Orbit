# Orbit

Orbit is a small game library for [CLove](https://github.com/MuresanVladMihail/CLove), written in [FH](https://github.com/MuresanVladMihail/FH). Group sprites, models and custom objects, animate a sheet, bind keys to actions and step a Box3D scene. Each object owns its methods, so `player.setVelocity(120, 0)` works without passing an extra argument.

This repository is the one home of Orbit. Games copy it from here at a commit they name, so every game, session and contributor works from the same source.

[Browse the visual guide](index.html) · [Sunskip source](examples/2d/main.fh) · [Harbor source](examples/3d/main.fh) · [Licence: MIT](LICENSE)

[![Sunskip 2D with six stars over a bay](docs/flight.png)](examples/2d/main.fh)

[![Harbor 3D with a rover and a lighthouse](docs/harbor.png)](examples/3d/main.fh)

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
```

All art is included. Python is optional and only used to rebuild the Harbor asset with `python3 examples/3d/build_harbor.py`.

| Example | Goal | Controls |
| --- | --- | --- |
| Sunskip | Collect the six stars above the bay | WASD or arrows to fly, R to restart |
| Harbor | Inspect a lighthouse and a physics-driven rover | A/D or arrows to orbit, Space to drop the rover, R to reset the view |

Escape closes either example.

## Use it in your game

Copy `orbit.fh`, `core.fh`, `sprites.fh` and `space.fh` into `packages/orbit/` under your game's directory and include `packages/orbit/orbit.fh` once. A 2D game can take only `core.fh` and `sprites.fh`. Note beside the copy which commit of this repository it came from, and do not edit the copied files in the game: send the change here instead, so every game gets it.

[The reference](REFERENCE.md) has a complete first program and every object: groups and time, controls, 2D motion and animation, 3D models and physics, and how to run the tests.

## Where Orbit came from

Orbit was written inside the CLove repository (`opt/packages/orbit/`, pull request 28, December 2026) and moved here unchanged; the first commit of this repository is that copy. CLove still carries a copy for its own examples.

## Licence

MIT, see [LICENSE](LICENSE). The pictures under `docs/games/` show games that belong to their authors and are here only to show what Orbit is used for; the licence covers the library, its examples, tests and guide.
