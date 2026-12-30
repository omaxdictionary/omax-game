# Slice 0.1.0 — one block, one car, one delivery loop

Built 2026-12-30/31. The point of this slice is not a city: it is proof that the
core loop of the game holds together on a phone-sized device.

## What is in it

- **One chunked block.** The world is a grid of 100 m chunks built from a seeded
  random generator. Roads run along the chunk borders, so a street grid appears
  across chunks. Nine chunks stay loaded around the player, chunks outside a
  2-chunk radius are freed.
- **Walking.** Third-person character, camera-relative movement, run, jump.
- **One car.** Enter with the CAR button (or E), drive with the stick or WASD,
  get out again. Arcade handling on purpose: predictable beats physical.
- **Pick up and deliver.** A yellow beam marks a package. Walk or drive into it,
  then take it to the green beam. Each delivery pays $50 + $10 per delivery.
- **Touch HUD.** Analog stick bottom left, GRID / CAR / TAKE / RUN bottom right,
  drag the right half of the screen to look around.

## What is deliberately not in it

Day/night, weather, interiors, ragdoll, real-time shadows, heavy post, traffic
AI, destruction, missions, voice, any art beyond primitives.

## How it was verified

- `godot --headless --path . -- selftest` runs an automated pass: chunks load,
  the player walks, the car drives, chunks stream when the player jumps two
  chunks over, a package is picked up and delivered, cash is paid. It prints
  `SELFTEST PASS`.
- `godot --path . -- capture` runs the game and writes the five screenshots in
  `docs/screenshots/` from the running build.
- The same exported pack that ships inside the APK was run and passed the
  selftest, so the shipped data is the tested data.

## Known limits

- No Android device in the build environment: the APK is signed and its payload
  passes the selftest, but it has not been installed on a physical phone here.
- The screenshots come from the mobile renderer running on a software Vulkan
  driver, so the frame counter in them (7 fps) says nothing about a real device.
- Buildings have no interiors and the car has no wheels collision or damage.

## Web / PWA build

    python3 tools/build_web.py /path/to/godot /tmp/pwa

Exports the Web preset and post-processes it into an installable PWA: manifest
with 192/512/maskable icons, standalone landscape display, theme colour, and
Godot's service worker for offline re-open. Serve the output directory over
HTTPS (a service worker needs a secure context); `python3 -m http.server` on
localhost is enough to test it.

Host limits worth knowing: index.wasm is ~38 MB uncompressed, so hosts that cap
individual files at 25 MB (Cloudflare Pages direct upload) reject a plain
upload of it.

    tools/deploy_gh_pages.sh /tmp/pwa https://<token>@github.com/omaxgames/omax-game.git

publishes the built site to the repo's `gh-pages` branch.

## Where it is hosted

Live at https://omax-game.web.app (Firebase Hosting, project `omax-game`, default
site). Install it from Chrome's menu (Install app) to run it standalone.

    python3 tools/build_web.py <godot-binary> build/web
    cd deploy && firebase deploy --only hosting --project omax-game

`deploy/firebase.json` pins the wasm and pck content types and keeps index.html
and the service worker out of the cache, so a redeploy never serves a stale
shell against a new wasm. The deploy needs a Firebase credential; none belongs
in this repo.
