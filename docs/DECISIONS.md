# Decisions

Record each locked decision here with its date, so finished work is never reopened by accident.

- 2026-12-28 — Project created. Godot 4.5, mobile renderer, GLB assets from Meshy. Repo private.
- 2026-12-31 — Slice 0.1.0 shape locked: one chunked block around the player,
  streaming proven while walking and driving, a pick-up-and-deliver loop, and
  touch-first controls. Cut for now: day/night, weather, interiors, ragdoll,
  real-time shadows, heavy post, traffic AI, destruction. Chunk = 100 m, 3x3
  loaded, freed past a 2-chunk radius. Android export needs ETC2/ASTC texture
  import enabled in project settings.
