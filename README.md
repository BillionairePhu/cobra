# Cobra

Cobra is a 2D grid-based game inspired by the classic Snake game. The player controls a snake on an infinite grassy field, hunts animals to grow longer, and wins by reaching a target length.

## Tech

- **Engine:** Godot 4.7 (Forward Plus)
- **Language:** GDScript
- **Targets:** Desktop and Web
- **Main scene:** `res://scenes/main.tscn` (set this as the project main scene when created)

## How to Run

1. Open the project in **Godot 4.7**.
2. Run the main scene (`F5`).

## How to Export

`export_presets.cfg` has three presets: **Windows Desktop**, **Linux** and **Web** (single-threaded, so it runs on any static host without special headers). Install the Godot 4.7 export templates (Editor > Manage Export Templates), then use Project > Export, or from a terminal:

```sh
godot --headless --export-release "Web"              # -> build/web/index.html
godot --headless --export-release "Windows Desktop"  # -> build/windows/cobra.exe
godot --headless --export-release "Linux"            # -> build/linux/cobra.x86_64
```

Exported files under `build/` are git-ignored, and `build/.gdignore` keeps Godot from importing them. To play the Web build locally, serve `build/web/` (for example `python -m http.server -d build/web`) and open it in a browser.

## Project Structure

```text
res://
  scenes/
	main.tscn
	game.tscn
	snake.tscn
	ui/
	  hud.tscn
	  end_overlay.tscn
  scripts/
	constants.gd
	game.gd
	main.gd
	world/
	  grid_types.gd
	  grid_utils.gd
	  world_generator.gd
	  world_grid.gd
	  world.gd               # attached to World node
	entities/
	  animal.gd              # base animal class
	  mouse_animal.gd
	  frog_animal.gd
	  rabbit_animal.gd
	  hedgehog_animal.gd
	  snake.gd
	systems/
	  game_tick.gd           # uses a Timer child node (global tick)
	  occupancy.gd
	  game_state.gd
	  animal_spawner.gd
	render/
	  animal_queue.gd        # attached to AnimalQueue node
	ui/
	  hud.gd
	  end_overlay.gd
  assets/
	tiles/
	sprites/
	ui/
```

Guidelines:
- Keep gameplay rules/data separate from rendering where practical (grid logic vs. nodes).
- `World` owns terrain/map rendering. Snake and animals render themselves: each concrete `*_animal.gd` draws its own footprint via `_draw()`, and `AnimalQueue` parents spawned animal nodes and frees despawned ones.
- The snake owns its own model and rendering: `scripts/entities/snake.gd` is attached to the `scenes/snake.tscn` root (`Head`, `Body/Template`, `Tail`). `game.tscn` instances that scene under `Entities/Snake`. `Body/Template` is the authored body sprite; the snake clones it at runtime to cover up to `WIN_LENGTH - 1` body pieces.
- `Game` (`scripts/game.gd`) orchestrates input, tick flow, rules, and UI.
- Do not hardcode gameplay constants in multiple places; keep shared constants in `scripts/constants.gd`.


## Core Gameplay

### Grid & Movement
- The world is a **2D grid** of square cells.
- **Cell size:** 32x32 pixels.
- Movement is **tick-based** (discrete, classic Snake style).
- **Global tick rate:** 1 tick every 0.75 seconds (`TICK_SECONDS` in `scripts/constants.gd`).
- On each tick, entities that move advance by **1 cell**.

### Map
- The map is an **infinite** low-grass field (the snake's natural habitat), generated in **chunks**.
- **Chunk size:** 16x16 cells.
- Generation is deterministic per world seed (same seed => same map).
- Chunks load/generate around the player and may unload when far away.

### Camera & Visibility
- Camera follows the snake's **head**.
- Visible area is approximately **20x12 cells** (tunable).
- Animals spawn outside the visible area (see [Spawning](#spawning)).

### Controls
- **Move:** Arrow keys or `WASD`
- **Pause / resume:** `P`
- **Restart / continue:** `R` or `Enter`
- **Back to the mode picker:** `Esc`
- The snake can only move to an **adjacent cell** of its head (up/down/left/right).
- **No 180° reverse** (the snake cannot move directly back into its own neck).
- Input is read for the current/next tick; movement resolves on the tick.

## Environment (Tiles)

Each cell has one environment type:

| Tile | Passable | Effect |
|---|---|---|
| Low-grass | Yes | Empty/default ground. |
| Bush | Yes | Visual/cover tile; no gameplay blocking effect. |
| Rock | No | Solid hazard. Snake dies on collision. Blocks animal movement/spawning. |
| Pond | No | Hazard. Snake dies on collision. Blocks animal movement/spawning. |

- A cell occupied by an environment hazard (Rock/Pond) is not available for animals or the snake to enter.
- Bush and Low-grass are available for movement (subject to entity occupancy rules).

## Snake (Player)

- The player controls one snake.
- **Starting length:** 2 cells.
- The snake occupies **consecutive** grid cells (head to tail).
- On each tick, the snake moves 1 cell in the chosen direction unless the game is over/won.

### Eating & Growth
- The snake hunts animals by moving its head onto an animal's occupied cell(s).
- When the snake eats an animal, the **whole animal** is consumed at once (including multi-cell animals).
- Each prey increases the snake length by **+1 segment**.
- Growth is applied as +1 pending tail segment (classic Snake rule: do not remove the tail on the tick(s) where growth is pending).

### Collisions / Death
The snake dies if its head moves into:
- a **Rock**
- a **Pond**
- its **own body**

## Animals

Animals spawn on unoccupied, passable cells. One cell cannot be occupied by two or more animals. Animals also cannot occupy cells used by the snake or hazard tiles.

All animals are **edible**. Eating any animal gives **+1 length**.

| Animal | Size (cells) | Movement (on global tick) | Notes |
|---|---:|---|---|
| Mouse | 1x1 | Does not move. | Static prey. Stands vertically (faces up or down). |
| Frog | 1x1 | 50% stay still, 50% jump 1 cell in one of 4 directions to an **unoccupied** passable cell. | If no valid jump target, it stays still. |
| Rabbit | 1x1 | If it sees the snake, turns to a free adjacent cell (not its facing direction) and moves there. Otherwise stays still. | Vision is 3 cells ahead of its facing direction; blocked by Rock or Bush (Bush does not block if the rabbit is standing in a Bush). |
| Hedgehog | 1x2 rectangle | Does not move. | Static prey. |

### Animal Rules
- Animals move on the **global game tick** (same tick clock as the snake).
- The hedgehog occupies two vertically adjacent cells. Both must be free when it spawns. Eating either half removes the whole hedgehog.
- **Rabbit details:** one cell is the head, and it has a facing direction. It spawns standing vertically (facing up or down). Each tick it looks up to 3 cells ahead: a Rock or Bush stops its vision, unless the rabbit itself is standing in a Bush. If any visible cell is occupied by the snake, the rabbit picks a free adjacent cell in a direction other than its facing direction, turns that way, and moves 1 cell. If no such cell is free, or it does not see the snake, it stays still.
- **Frog details:** direction is chosen from up/down/left/right; it only jumps when the target cell is valid.
- If a move is invalid/blocked, the animal remains in place for that tick.

## Spawning

- Animals spawn **outside the camera's visible area** (with a small margin).
- Spawn only on valid cells: passable tile, not occupied by snake, not occupied by another animal.
- Maintain a population cap (tunable) around the active area.
- Despawn animals that are far from the snake's head: more than `DESPAWN_MARGIN` (6) cells beyond the visible area's half-size (about 18 cells left/right and 14 cells up/down with the default 20x12 view).
- Spawning and despawning are evaluated on ticks/intervals (implementation detail, but must respect occupancy rules).

## Win / Lose / Score

- **Modes:** **Adventure** has three stages, won at length **6**, **12** and **20**; the highest unlocked stage is saved to `user://adventure.cfg`. **Free Mode** is endless, with no hazards and no win target.
- **Win:** Snake length reaches the stage goal (**20** on the final stage).
- **Lose:** Snake hits Rock, Pond, or its own body.
- **Score/Growth:** Every animal eaten gives **+1 length** (and +1 score).
- On win or lose, show an end-game overlay with result and score/length, and allow restart.

## UI (MVP)

- HUD: current length, target length (20), score.
- Game over screen: "You died" + score + restart action.
- Win screen: "Level N complete!" (next stage) or "Adventure complete!" (final stage) + score + continue action.
- Start screen with mode and level pickers.
- Pause on `P` (the HUD shows "Paused").

## Development Notes (for AI agents)

- This README is the **gameplay source of truth**. If behavior changes, update this README.
- Prefer small, testable systems: grid/world data, snake movement, occupancy/spawning, rendering, UI.
- Keep movement and collision deterministic on the tick.
- When implementing:
  - represent positions as grid coordinates (`Vector2i`).
  - centralize occupancy checks (snake + animals + hazards).
  - avoid placing/spawning entities on invalid cells.
- Manual checks to run after changes:
  - snake moves 1 cell per tick and cannot reverse 180°
  - camera follows snake across generated chunks
  - snake dies on rock/pond/self
  - eating any animal removes it and grows snake by 1
  - frog/rabbit move only into valid unoccupied cells
  - win triggers at length 20

## Roadmap

1. **Scaffold:** create `scenes/main.tscn`, set main scene, add base folder structure.
2. **Core snake:** grid utilities, tick loop, snake movement/input, camera follow.
3. **Infinite world:** chunked terrain generation/loading (grass/bush/rock/pond).
4. **Core loop:** collisions, eating/growth, HUD, win/lose/restart.
5. **Animals:** occupancy manager, spawning/despawning, Mouse/Frog/Rabbit/Hedgehog behaviors.
6. **Polish/export:** art placeholders/final assets, tuning, Web/Desktop export presets.
