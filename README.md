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
- **Speed:** Each move takes 0.75 seconds. In Free Mode, eat three mice in a row to unlock the Speed button for the rest of the run. Click it or press Space to switch between normal and 1.5× speed (0.5 seconds per move). Animals and spawning follow the same clock.
- On each tick, entities that move advance by **1 cell**.

### Map
- The map is an **infinite** low-grass field (the snake's natural habitat), generated in **chunks**.
- **Chunk size:** 16x16 cells.
- Generation is deterministic per world seed (same seed => same map).
- Terrain weights are configurable through `WorldConfig` (`scripts/world/world_config.gd`); Adventure stages make obstacles denser while keeping Bush at 12% and Grass as the remainder:
  - **Level 1:** Grass 80%, Rock 5%, Pond 3% (8% obstacles)
  - **Level 2:** Grass 72%, Rock 10%, Pond 6% (16% obstacles)
  - **Level 3:** Grass 64%, Rock 15%, Pond 9% (24% obstacles)
- Free Mode uses Level 1 terrain weights (5% rocks and 3% ponds).
- Chunks load/generate around the player and may unload when far away.

### Camera & Visibility
- Camera follows the snake's **head**.
- Visible area is approximately **20x12 cells** (tunable).
- Animals spawn outside the visible area (see [Spawning](#spawning)).

### Controls
- **Move:** Arrow keys or `WASD`
- **Pause / resume:** `P` or `Esc` (stops the game timer; resume from the pause overlay or with `P`/`Esc`)
- **Restart / continue:** `R` or `Enter`
- **Back to the main menu:** from the pause overlay (`Main Menu`) or the end screen (`Choose Mode`, returns to mode picker)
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
- When the snake eats an animal, the **whole animal** is consumed at once.
- Each prey increases the snake length by **+1 segment**.
- Growth is applied as +1 pending tail segment (classic Snake rule: do not remove the tail on the tick(s) where growth is pending).

### Collisions / Death
The snake dies if its head moves into:
- a **Rock**
- a **Pond**
- its **own body**

## Animals

Animals spawn on unoccupied, passable cells. One cell cannot be occupied by two or more animals. Animals also cannot occupy cells used by the snake or hazard tiles.

All animals except the hedgehog are **edible**. Eating one gives **+1 length**.

| Animal | Size (cells) | Movement (on global tick) | Notes |
|---|---:|---|---|
| Mouse | 1x1 | Walks randomly to a free adjacent cell when the snake is not nearby. If the snake is within 3 cells, runs away from it. | Has a 40% chance each alert tick to stop and rest instead of fleeing. |
| Rabbit | 1x1 | If the snake is within 5 cells, runs to a free adjacent cell away from the snake. Otherwise stays still. | Has a 20% chance each alert tick to stop and rest instead of moving. |
| Hedgehog | 1x1 | If the snake is within 5 cells, runs to a free adjacent cell away from the snake. Otherwise stays still. | **Inedible**: the snake bounces off instead of eating it. Has a 70% chance each alert tick to stop and rest instead of fleeing. |

### Animal Rules
- Animals move on the **global game tick** (same tick clock as the snake).
- **Mouse details:** it spawns facing up or down. Each tick, if any snake cell is within 3 cells (Manhattan distance), the mouse is alert. An alert mouse has a 40% chance to rest and stay still; otherwise it picks a free adjacent cell that is farther from the snake (or tied for farthest without moving closer), turns to face that direction, and moves 1 cell. When the snake is farther than 3 cells, it picks a random free adjacent cell and walks there. If no valid cell is available, it stays still.
- **Rabbit details:** it spawns facing up or down. Each tick, if any snake cell is within 5 cells (Manhattan distance), the rabbit is alert. An alert rabbit has a 20% chance to rest and stay still; otherwise it picks a free adjacent cell that is farther from the snake (or tied for farthest without moving closer), turns to face that direction, and moves 1 cell. If no valid cell is available, or the snake is farther than 5 cells, it stays still.
- **Hedgehog details:** it is **inedible**; if the snake's head moves into it, the hedgehog hops and the snake is pushed back instead of eating it. It starts facing up. Each tick, if any snake cell is within 5 cells (Manhattan distance), the hedgehog is alert. An alert hedgehog has a 70% chance to rest and stay still; otherwise it picks a free adjacent cell that is farther from the snake (or tied for farthest without moving closer), turns to face that direction, and moves 1 cell. If no valid cell is available, or the snake is farther than 5 cells, it stays still.
- If a move is invalid/blocked, the animal remains in place for that tick.

## Spawning

- Animals spawn **outside the camera's visible area** (with a small margin).
- Spawn only on valid cells: passable tile, not occupied by snake, not occupied by another animal.
- Maintain a population cap (tunable) around the active area.
- Despawn animals that are far from the snake's head: more than `DESPAWN_MARGIN` (6) cells beyond the visible area's half-size (about 18 cells left/right and 14 cells up/down with the default 20x12 view).
- Spawning and despawning are evaluated on ticks/intervals (implementation detail, but must respect occupancy rules).

## Win / Lose / Score

- **Modes:** **Adventure** has three stages with length targets of **6**, **12** and **20**. The highest unlocked stage is saved to `user://adventure.cfg`. **Free Mode** is endless with no win target. Rocks and ponds end a run in both modes.
- **Win:** Snake length reaches the stage goal (**20** on the final stage).
- **Lose:** Snake hits Rock, Pond, or its own body.
- **Score/Growth:** Every animal eaten gives **+1 length** (and +1 score).
- On win or lose, show an end-game overlay with result and score/length, and allow restart.

## UI (MVP)

- HUD: current length, target length (20), score.
- Game over screen: "You died" + score + restart action.
- Win screen: "Level N complete!" (next stage) or "Adventure complete!" (final stage) + score + continue action.
- Start screen with mode and level pickers.
- Pause on `P` or `Esc` (the timer stops and the pause overlay offers Resume / Main Menu; the HUD also shows "Paused").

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
  - eating any edible animal removes it and grows snake by 1; colliding with a hedgehog bounces the snake back instead
  - rabbits move only into valid unoccupied cells
  - win triggers at length 20

## Roadmap

1. **Scaffold:** create `scenes/main.tscn`, set main scene, add base folder structure.
2. **Core snake:** grid utilities, tick loop, snake movement/input, camera follow.
3. **Infinite world:** chunked terrain generation/loading (grass/bush/rock/pond).
4. **Core loop:** collisions, eating/growth, HUD, win/lose/restart.
5. **Animals:** occupancy manager, spawning/despawning, Mouse/Rabbit/Hedgehog behaviors.
6. **Polish/export:** art placeholders/final assets, tuning, Web/Desktop export presets.
