# OMAX Game

3D open-world game project. Godot 4.5, mobile renderer. Assets generated with Meshy, imported as GLB.

## Status

Slice 0.1.0 playable: one streamed city block, a walking character, one drivable
car, and a pick-up-and-deliver loop. See `docs/SLICE.md`.

APK: `omax-game-slice-0.1.0.apk` (arm64, signed, Android 7+).

## Structure

- `scenes/` — Godot scenes. `main.tscn` is the entry scene.
- `scripts/` — GDScript.
- `assets/models/` — Meshy exports (`.glb`) and their textures.
- `assets/textures/` — materials and textures not packed in a model.
- `assets/audio/` — music, voice, SFX.
- `docs/` — design notes, world and character bibles, decisions.

## Opening it on the tablet

1. Install Godot 4.5 (Android editor build) if it is not already installed.
2. Clone this repo with the GitHub app or a terminal app, or download the ZIP from the repo page.
3. In Godot, choose Import, pick the `project.godot` file inside the folder, then press Play.

## Controls

Touch: left stick walks, right-half drag looks, GRID shows chunk borders,
CAR enters/leaves the car, TAKE interacts, RUN sprints.
Keyboard: WASD, Shift, Space, E, F.

## Working rules

- The repo is the source of record. Every change lands as a commit, so nothing is lost and any version can be reopened.
- Large binary assets (audio, big models) go in `assets/` and stay out of git history rewrites; do not amend or force-push shared branches.
- `main` always opens and runs.

## Ownership

Public repo owned by the OMAX games GitHub account (`omaxgames`, github.com/omaxgames/omax-game).

No keys, tokens or credentials belong in this repo. Push credentials live outside the code.
