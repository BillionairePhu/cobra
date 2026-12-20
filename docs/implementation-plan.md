# Cobra — Implementation Plan

This plan translates `README.md` into concrete build steps for Godot 4.7.

## Guiding constraints (from README)

- Grid-based, **1 tick/sec**, 1 cell per tick. Global tick drives snake + animals.
- Infinite map via **16x16 deterministic chunks**.
- Cell size **32x32 px**. Camera follows snake head (~20x12 cells).
- Win at length **20**. +1 score/+1 length per animal eaten (whole animal at once).
- Death on Rock/Pond/self. No 180° reverse. 4-direction movement.

## Suggested architecture

- **Model (grid logic):** positions as `Vector2i`, snake body/occupancy/rules, world generation, spawn/move validation.
- **View (rendering):** `TileMapLayer`/sprites for terrain and entities, camera, UI.
- **Tick driver:** one global tick emits a signal; game systems resolve in a fixed order.

Suggested folder layout:

```text
res://
  scenes/
    main.tscn
    game.tscn
    ui/
      hud.tscn
      end_overlay.tscn
  scripts/
    main.gd
    game.gd
    constants.gd
    world/
      grid_types.gd
      grid_utils.gd
      world_generator.gd
      world_grid.gd
    entities/
      snake.gd
      animal.gd
    systems/
      game_tick.gd
      occupancy.gd
      game_state.gd
      animal_spawner.gd
  assets/
    tiles/
    sprites/
    ui/
```

## Phase 0 — Project scaffold (runnable baseline)

**Goal:** empty but runnable project with agreed structure.

**Tasks**
1. Create folders:
   - `scenes/`, `scenes/ui/`, `scripts/`, `scripts/world/`, `scripts/entities/`, `scripts/systems/`, `assets/tiles/`, `assets/sprites/`
2. Create `scenes/main.tscn` (root `Node` or `Node2D`, script `scripts/main.gd`).
3. Set main scene in `project.godot` (`application/run/main_scene="res://scenes/main.tscn"`).
4. Add input actions in Project Settings:
   - `move_up` (`W`, `Up`)
   - `move_down` (`S`, `Down`)
   - `move_left` (`A`, `Left`)
   - `move_right` (`D`, `Right`)
   - `restart` (`R`, `Enter`)
   - `pause` (`Esc`)
5. Add `scripts/constants.gd` for shared constants:
   - `CELL_SIZE = Vector2i(32, 32)`
   - `TICK_SECONDS = 0.75`
   - `CHUNK_SIZE = 16`
   - `WIN_LENGTH = 20`
   - `START_LENGTH = 2`
   - `VISIBLE_CELLS = Vector2i(20, 12)` (tunable)

**Acceptance**
- Pressing F5 launches `main.tscn` with no errors.
- Input actions exist.

## Phase 1 — Core grid model + game tick

**Goal:** deterministic grid logic, no visuals required beyond debug output.

**Files**
- `scripts/world/grid_types.gd` (enums/constants: `TileType {GRASS, BUSH, ROCK, POND}`)
- `scripts/world/grid_utils.gd` (helpers)
- `scripts/systems/game_tick.gd`

**Tasks**
1. Represent all positions as `Vector2i` grid cells.
2. Implement direction helpers:
   - `UP = Vector2i(0, -1)`, `DOWN = Vector2i(0, 1)`, `LEFT = Vector2i(-1, 0)`, `RIGHT = Vector2i(1, 0)`
   - `DIRS_4 = [UP, DOWN, LEFT, RIGHT]`
   - `is_reverse(a: Vector2i, b: Vector2i) -> bool`
3. Implement `GameTick` node:
   - `signal ticked(tick_index: int)`
   - 1-second timer (`wait_time = 1.0`, autostart when game running)
   - `start()`, `pause()`, `resume()`, `reset()`

**Acceptance**
- Tick signal fires once per second.
- Direction/reverse helpers behave correctly.

## Phase 2 — Snake model + movement

**Goal:** playable snake logic on the grid (model-first).

**Files**
- `scripts/entities/snake.gd`

**Data model**
```gdscript
class_name Snake
extends Node2D   # scene root of scenes/snake.tscn; also owns its rendering

var body: Array[Vector2i] = []      # index 0 = head
var direction: Vector2i = Vector2i.RIGHT
var pending_growth: int = 0
var alive: bool = true
```

**Tasks**
1. `reset(start_pos: Vector2i, start_dir := Vector2i.RIGHT, length := 2)` builds a consecutive body.
2. `set_direction(next: Vector2i)` rejects zero/diagonal/reverse moves.
3. `next_head() -> Vector2i`.
4. `advance(will_grow: bool = false)`:
   - compute new head
   - insert head at front
   - if `will_grow` or `pending_growth > 0`: keep tail (decrement pending as appropriate)
   - else remove tail
5. Helpers: `head()`, `length()`, `occupies(cell)`, `occupies_except_tail(cell)` (useful for collision resolution).
6. Enforce rules:
   - no 180° reverse
   - 4-adjacent moves only
   - start length 2

**Acceptance**
- Manual test can step ticks and print body positions.
- Reverse input is ignored; normal turns work.
- Growth keeps tail for one tick per growth unit.

## Phase 3 — World generation (infinite chunks)

**Goal:** deterministic terrain for any cell coordinate.

**Files**
- `scripts/world/world_generator.gd`
- `scripts/world/world_grid.gd`

**Data model**
- `WorldGrid` stores generated chunks: `Dictionary` keyed by chunk coord (`Vector2i`).
- Each chunk stores tile data for 16x16 cells.

**Tasks**
1. Coordinate conversion:
   - `cell_to_chunk(cell: Vector2i) -> Vector2i`
   - `cell_to_local(cell: Vector2i) -> Vector2i` (handles negatives consistently)
2. `WorldGenerator.generate_chunk(chunk_coord: Vector2i, seed: int) -> Dictionary/Array`:
   - deterministic RNG seeded from world seed + chunk coord hash.
   - place `GRASS/BUSH/ROCK/POND` by configurable probabilities (`WorldConfig`).
3. `WorldGrid.get_tile(cell: Vector2i) -> TileType` generates chunk on demand.
4. `WorldGrid.is_passable(cell: Vector2i) -> bool` returns false for Rock/Pond.
5. Add `unload_far_chunks(center_chunk: Vector2i, radius: int)` for performance.

**Suggested starting probabilities (tune later)**
- Default weights: Grass 80%, Bush 12%, Rock 5%, Pond 3%. Terrain weights are configurable via `WorldConfig` (`scripts/world/world_config.gd`) and passed through `WorldGrid`/`WorldGenerator`.
- Adventure levels increase obstacle density: Level 1 = 8% Rock+Pond (80/12/5/3), Level 2 = 16% (72/12/10/6), Level 3 = 24% (64/12/15/9).

**Acceptance**
- Same seed + same cell => same tile.
- Moving far from origin generates new chunks without errors.
- Negative coordinates work.

## Phase 4 — Rendering + camera (visible game)

**Goal:** see the snake and terrain; camera follows head.

**Files**
- `scenes/game.tscn`
- `scripts/game.gd`

**Scene tree (suggested)**
```text
Game (Node2D, game.gd)
  World (Node2D)
    TerrainLayer (TileMapLayer)
  Entities (Node2D)
    AnimalQueue (Node2D, animal_queue.gd)
    Snake (instance of scenes/snake.tscn)
      Head (Sprite2D)
      Body (Node2D)
        Template (Sprite2D)
      Tail (Sprite2D)
  Camera2D
  GameTick
  UI (CanvasLayer)
```

**Tasks**
1. Use `TileMapLayer` for terrain (Godot 4.7; avoid deprecated `TileMap`).
2. Create a placeholder `TileSet` (colored tiles are fine for MVP).
3. Render visible chunks around camera/head:
   - compute visible cell rect from viewport/camera.
   - ensure needed chunks exist.
   - paint tiles into `TerrainLayer`.
4. Render snake:
   - simple MVP: sprites/ColorRects per segment, or an entity `TileMapLayer`.
   - redraw on movement.
5. Camera2D follows snake head: `position = head * CELL_SIZE + CELL_SIZE / 2`.
6. Input handling in `game.gd`:
   - read `move_*` actions.
   - buffer latest valid direction for next tick.
7. Connect tick -> movement -> render.

**Acceptance**
- Snake is visible and moves 1 cell per second.
- Camera follows snake.
- Terrain appears as snake moves into new chunks.

## Phase 5 — Occupancy, collisions, eating, win/lose

**Goal:** complete core loop.

**Files**
- `scripts/systems/occupancy.gd`
- `scripts/systems/game_state.gd`
- `scenes/ui/hud.tscn`
- `scenes/ui/end_overlay.tscn`

**Tasks**
1. `Occupancy` tracks blocked cells:
   - snake cells
   - animal cells by entity id
   - queries: `is_free(cell)`, `is_free_for_animal(cell, ignore_id = -1)`, `get_animal_id_at(cell)`
2. Define per-tick resolution order:
   1. read buffered input direction
   2. compute next head
   3. check hazard collision (rock/pond) => lose
   4. check self collision (allow moving into tail only if tail vacates this tick)
   5. check animal collision => consume prey
   6. advance snake (apply +1 pending growth if prey eaten)
   7. update occupancy
   8. check win (`snake.length >= WIN_LENGTH`)
   9. emit UI/state signals
3. `GameState` signals/data:
   - `score_changed(score: int, length: int)`
   - `game_over(score: int, length: int)`
   - `game_won(score: int, length: int)`
4. HUD shows length, target (20), score.
5. End overlay shows result + restart.
6. Restart resets snake, animals, score, occupancy, and tick state (new seed optional).

**Acceptance**
- Rock/pond/self kills snake.
- Eating prey removes it and grows snake by exactly 1.
- Win triggers at length 20.
- Restart works cleanly with no stale occupancy.

## Phase 6 — Animals + spawning

**Goal:** all animal types behave per spec.

**Files**
- `scripts/entities/animal.gd`
- `scripts/systems/animal_spawner.gd`

**Data model**
```gdscript
class_name Animal
extends Node2D   # renders itself; each concrete animal overrides _draw()

var id: int
var kind: StringName                  # &"mouse", &"rabbit", &"hedgehog"
var cells: Array[Vector2i] = []      # occupied footprint
var head: Vector2i = Vector2i.ZERO   # used by rabbit
```

**Tasks**
1. Extend occupancy to support multi-cell entities (add/remove all cells atomically).
2. Spawner:
   - evaluates on ticks/intervals.
   - picks random cells outside visible rect + margin.
   - validates footprint: passable, unoccupied, not on snake (and preferably not near head).
   - enforces max population around active area.
   - despawns animals far outside active radius.
3. Implement behaviors (global tick):
   - **Mouse (1x1):** when no snake cell is within 3 cells (Manhattan distance), picks a random free adjacent cell and walks there. If a snake cell is within 3 cells, it is alert: each alert tick it has a 40% chance to rest; otherwise it picks a free adjacent cell that does not move closer to the snake (preferring the farthest), turns to face it, and moves 1 cell.
   - **Hedgehog (1x1):** if any snake cell is within 5 cells (Manhattan distance), it is alert: each alert tick it has a 70% chance to rest; otherwise it picks a free adjacent cell that does not move closer to the snake (preferring the farthest), turns to face it, and moves 1 cell. Otherwise it stays still.
   - **Rabbit (1x1):** if any snake cell is within 5 cells (Manhattan distance), it is alert. Each alert tick it has a 20% chance to rest; otherwise it picks a free adjacent cell that does not move closer to the snake (preferring the farthest), turns to face it, and moves 1 cell. Otherwise it stays still.
4. Movement validation:
   - remove/mask self occupancy before validating destination.
   - apply move atomically.
5. Eating integration:
   - snake head on any animal cell => find entity id => remove whole footprint.
   - score += 1, pending_growth += 1.

**Edge cases**
- Do not spawn on invalid or occupied cells.
- All animals now occupy a single cell; footprint validation still applies all-or-nothing.
- Tick order: resolve snake first, then animal movement (or choose and document one order; keep consistent).

**Acceptance**
- All 3 animal types (mouse, rabbit, hedgehog) spawn.
- Rabbits never overlap or enter hazards.
- Eating any animal removes it and gives +1 growth only.

## Phase 7 — Polish, balancing, export

**Goal:** playable MVP quality.

**Tasks**
1. Replace placeholders with simple art (tiles, snake head/body/tail/turns, animals).
2. Tune constants: spawn rates, population cap, terrain probabilities, camera zoom, tick pacing feel.
3. Add pause/resume.
4. Optional: show world seed for debugging deterministic generation.
5. Configure Web/Desktop export presets; test browser input.
6. Performance pass:
   - render/update active chunks only
   - unload distant chunks/entities

**Acceptance**
- Desktop and Web exports run.
- No noticeable stutter when moving across chunks.
- Manual test checklist from README passes.

## Recommended build order (small, verifiable commits)

1. Phase 0 scaffold + main scene.
2. Phase 1 tick + grid utils.
3. Phase 2 snake model.
4. Phase 4 minimal rendering (snake + grass only) for early visual feedback.
5. Phase 3 terrain generation.
6. Phase 5 collisions/growth/win-lose/UI.
7. Phase 6 mouse, then rabbit, then hedgehog + spawner.
8. Phase 7 polish/export.

## Key implementation notes

- Use `Vector2i` everywhere for grid logic; convert to pixels only in view (`cell * CELL_SIZE`).
- Keep one source of truth for occupancy to prevent overlap bugs.
- Centralize constants in `scripts/constants.gd`.
- For Godot 4.7, prefer **`TileMapLayer`** over deprecated `TileMap`.
- Deterministic world gen: use `RandomNumberGenerator` seeded from `(world_seed, chunk_x, chunk_y)`.
- Suggested tick order: `input -> snake resolve -> eat/collide -> animal moves -> spawn/despawn -> render/signal UI`.
- Handle negative cell coordinates correctly in chunk/local math.
