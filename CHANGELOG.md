# Changes

## Unreleased

* `OrbitTouch.touch_released(t)` cancels the interrupted finger without confirming its tap when CLove reports an OS cancellation. It returns the affected control name so a game can discard a preview.

## 0.4.0

* Add `OrbitImageQueue` to `orbit_2d.fh`. Set limits on concurrent jobs, uploads per frame and time spent starting work. Choose delivery in request order or as images become available.
* Add `OrbitCatalog` to `orbit_logic.fh`. Filter the current game and missing pages, limit visible entries and handle declined page requests in plain FH.
* Add runnable examples, two plain FH suites and a native image queue test. The original `orbit.fh` entry point is unchanged.

## 0.3.1

* Configure trigger and stick sensitivity per reader. Calling `OrbitPads()` retains the 0.3.0 thresholds and last-input selection.
* Enable `stick_priority` to keep walking or aiming while another controller sends a button press. Ignored presses must be released before they can act.
* Add `OrbitSequence` to `orbit_logic.fh` for timed panels. A manual advance and a timeout in the same update count once.

## 0.3.0

* Add gamepad discovery, active controller tracking, button labels, stick repeat and vibration levels to `orbit_2d.fh`.
* Add named motion curves, reduced motion and interruptible glides for numbers and arrays.
* Add options, persistent settings, menu navigation and frame timing to `orbit_logic.fh`. Each works without an engine window.
* Add plain FH tests, runnable examples and a native SDL controller test with virtual devices.

## 0.2.0

* Add `orbit_logic.fh` for plain FH and `orbit_2d.fh` for CLove games. The original `orbit.fh` entry point remains available.
* Add deterministic random streams, registries, events, pools, grids, fields, spatial queries, scene management and versioned saves.
* Add atlases, sprite layers, tilemaps, bitmap text, scaling, camera tracking, sound effects and music.
* Route fingers and mouse clicks through controls that the game positions and paints. Bind actions, move with a floating stick, detect pinch, tap and hold.
* Track focus and visibility together. Clear stale actions with `OrbitInput.forget()`. Use native phone safe areas and save folders or preview a phone layout on desktop.
* Add the Pulse example, plain FH tests, local engine builds, hidden screenshots and iOS development tools.
