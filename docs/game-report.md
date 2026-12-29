# Cobra — Game Report

_Status as of 2026-12-20, `main` at `fdfb5d2`. Built and tested with Godot 4.7.2 (headless tests + one rendered screenshot)._

## 1. What the game is

Cobra is a 2D, grid-based, tick-driven Snake game. You steer a snake across an endless grassy field, eat animals to grow, and avoid rocks, ponds and your own body.

- **Adventure mode:** three stages. Each is won by reaching a target length: 6, then 12, then 20 (`WIN_LENGTH`). The unlocked stage is saved to `user://adventure.cfg`.
- **Free Mode:** endless, with rocks and ponds like Adventure and no win target.

## 2. How the project is structured

### Scenes
| Scene | Purpose |
|---|---|
| `scenes/main.tscn` | Main scene. It only instances `game.tscn`. |
| `scenes/game.tscn` | Game root: World (4 TileMapLayers), Entities (AnimalQueue + Snake), Camera2D, GameTick (+Timer), AnimalSpawner, audio players (BackgroundMusic, OnTurnSFX, EndGameSFX, BiteSFX) and UI (HUD, EndOverlay, StartScreen). |
| `scenes/snake.tscn` | Snake node, drawn as one textured triangle strip by `snake_skin.gdshader`. |
| `scenes/ui/start_screen.tscn` | COBRA title, mode picker (Adventure / Free) and level picker. |
| `scenes/ui/hud.tscn` | Top-left label showing level, length / target, score (and "Paused"). |
| `scenes/ui/end_overlay.tscn` | Result panel: title, score/length, primary button (Retry / Next level / Play again) and Modes button. |
| `scenes/ui/cobra_theme.tres` | Lilita One UI theme. |

### Scripts
| Folder | Files | Responsibility |
|---|---|---|
| `scripts/` | `game.gd` | Orchestrates everything: input, per-tick rules, modes/levels, camera, HUD/overlay, audio, chunk unloading. |
| | `constants.gd` | `CELL_SIZE` 32x32, `TICK_SECONDS` 0.75, `CHUNK_SIZE` 16, `WIN_LENGTH` 20, `START_LENGTH` 2, `VISIBLE_CELLS` 20x12. |
| | `main.gd` | Empty root script. |
| `scripts/systems/` | `game_tick.gd` | Global tick clock (Timer, 0.75 s): `start/pause/resume/stop/reset`, emits `ticked`. |
| | `game_state.gd` | READY / PLAYING / WON / LOST, score, and their signals. |
| | `occupancy.gd` | Single source of truth for which cells the snake and the animals occupy (cell → animal id, id → animal). |
| | `animal_spawner.gd` | Each tick: despawn far animals, move animals, maybe spawn one. |
| `scripts/world/` | `grid_types.gd` | Tile types GRASS / BUSH / ROCK / POND. Rock and Pond are impassable hazards. |
| | `grid_utils.gd` | Directions, reverse check, cell→chunk and cell→local math (works with negative coordinates). |
| | `world_generator.gd` | Deterministic 16x16 chunks seeded from (world seed, chunk). Weights: grass 80, bush 12, rock 5, pond 3. |
| | `world_grid.gd` | Generates chunks on demand, keeps the spawn area safe and unloads distant chunks in both modes. |
| | `world.gd` | Renders the visible area into the ground, terrain, shade and bush layers, with tile art variants. |
| `scripts/entities/` | `snake.gd` | Snake model (body, direction, growth, collisions) plus smooth skinned rendering with curved turns. |
| | `animal.gd` | Base class: id, kind, cells, head, footprint validation, sprite and footprint drawing helpers. |
| | `mouse_animal.gd`, `rabbit_animal.gd`, `hedgehog_animal.gd` | The three prey types (see §3). |
| `scripts/render/` | `animal_queue.gd` | Parents spawned animal nodes and frees the ones that despawned or were eaten. |
| `scripts/ui/` | `hud.gd`, `end_overlay.gd`, `start_screen.gd` | UI. |
| `shaders/` | `snake_skin.gdshader` | Snake head, body, curve and tail skin. `radial_reveal.gdshader` is a leftover that nothing references. |

### Order of work on each tick (`game.gd::_on_ticked`)
1. Apply the buffered direction (a 180° reverse is rejected). Play the turn SFX if the direction changed.
2. If the next cell is a Rock or Pond: game over.
3. If the next cell holds an animal: the snake will grow.
4. Self collision. The tail cell counts as free unless the snake is growing.
5. Eat: remove the whole animal, play the bite SFX, add +1 score.
6. Advance the snake (it keeps its tail when it grows).
7. Update occupancy.
8. Move the camera, run the spawner (despawn → move → spawn) and unload far chunks.
9. Win check against the level goal, then render and update the HUD.

## 3. Implemented features

| Feature | Where |
|---|---|
| Grid movement, 1 cell per 0.75 s tick, WASD/arrows, no 180° reverse | `game.gd`, `snake.gd`, `game_tick.gd` |
| Infinite deterministic chunked map (grass / bush / rock / pond) with tile art | `world_generator.gd`, `world_grid.gd`, `world.gd` |
| Camera follows the head smoothly; zoom fits about 20x12 cells | `game.gd::_sync_camera`, `_update_camera_zoom` |
| Death on rock, pond or own body | `game.gd::_on_ticked` |
| Eating removes the whole animal: +1 length, +1 score | `game.gd::_consume_animal` |
| **Mouse** 1x1, roams randomly when far and flees away from the snake when within 3 cells (70% rest chance), stands vertically | `mouse_animal.gd` |
| **Rabbit** 1x1 with a facing direction; flees using 8-directional hops (cardinal + diagonal) when the snake is within 5 cells (40% rest chance).| `rabbit_animal.gd` |
| **Hedgehog** 1x2 vertical, static; eating either half removes both | `hedgehog_animal.gd` |
| Spawner: 55% chance per tick, max 18 animals, mix mouse 47 / rabbit 33 / hedgehog 20, spawns just off-screen | `animal_spawner.gd` |
| Despawn relative to the snake's head | `animal_spawner.gd` |
| Far map chunks unloaded (they regenerate identically) | `game.gd` |
| Start screen, Adventure (3 stages, saved unlocks) and Free Mode | `start_screen.gd`, `game.gd` |
| HUD (level, length / goal, score, paused) | `hud.gd` |
| End overlay ("You died" / Level complete / Adventure complete) with Retry/Next and Modes | `end_overlay.gd` |
| Restart (R / Enter), Esc back to modes, **Pause (P)** | `game.gd`, `project.godot` |
| Audio: background music, turn SFX, game-over SFX, **bite SFX** | `game.tscn` |
| Snake skin shader with curved turns | `snake.gd`, `snake_skin.gdshader` |

## 4. Work done in this session

| Commit | Change | Details |
|---|---|---|
| `e73e0a8` | **Bite sound** | Added `assets/audio/bite_sfx.mp3` and a `BiteSFX` AudioStreamPlayer at -6 dB (the same level as the other SFX). It plays in `_consume_animal`. Verified headless: the stream loads (AudioStreamMP3, 0.62 s) and `playing == true` after eating. I couldn't listen to it, because the test run had no audio output. |
| `6223162` | **Despawn closer to the snake** | Before: animals despawned only beyond a fixed 36 cells from the view centre, and spawned 3–9 cells past the view. Most of the 18-animal cap sat out of sight. Now: spawns land 2–5 cells past the view, and despawn is measured from the snake's **head**. An animal is removed once it is more than `DESPAWN_MARGIN` = 6 cells beyond the view's half-size, which is about 18 cells left/right and 14 up/down with the 20x12 view. The margin is kept above the spawn distance (plus 1 for camera lag), so fresh spawns are never culled and nothing on screen ever vanishes (both checked: 0 cases over 6,400 simulated ticks). With the snake moving, the average number of animals on screen went from 3.2 to 4.0 (+25%). |
| `d1d8805` | **Vertical animals** | Mice and rabbits used to always face right. They now spawn facing up or down at random. The hedgehog was already vertical (1x2). Rabbits still turn toward the direction they run when they flee: about 3% of rabbit frames end up horizontal. Checked with a rendered screenshot. |
| `ce08876` | **Pause (MVP gap)** | The `pause` action was bound to Esc, which already returns to the mode picker, so pause could never fire. It's now on **P**. While paused, the tick stops, moves are ignored and the HUD shows "Paused (P to resume)". Restart, Esc and a new game all clear it. |
| `fdb6b2e` | **Chunk unloading (MVP gap)** | `unload_far_chunks` existed but was never called, so memory grew with distance travelled. Each tick now drops chunks more than 3 chunks (48 cells) from the head. Tested: chunk count stays bounded (≤ 49), and the regenerated tiles match the originals. |
| `6c252d4` | **Removed the frog** | `FrogAnimal`, `KIND_FROG` and the frog spawn branch are gone, and README and the plan are updated. Its 25% spawn share was spread proportionally: mouse 47% / rabbit 33% / hedgehog 20% (was 35 / 25 / 15). Tested: 20,000 rolls gave 47.0 / 33.2 / 19.8%, and a 600-tick game spawned only mice, rabbits and hedgehogs, with no overlaps and no errors. |

All six commits are pushed to `main`. README was updated alongside the despawn and vertical changes.

**Export presets:** I tested a Web preset (no threads) locally, and the Web export succeeded. Another thread then committed the presets for Windows, Linux and Web (`e70327c`). The Windows and Linux exports still need their export templates installed on this PC: only the web templates are there.

## 5. Earlier history (from git log)

- **Dec 10:** project scaffold, README and implementation plan, grid model + game tick, snake model, world generation, rendering + camera.
- **Dec 12:** occupancy, collisions, eating and win/lose; animals and spawning; renderers split into their own files.
- **Dec 13:** snake sprites and rendering; animals draw themselves.
- **Dec 17:** tile art and rendering; new rabbit/hog logic; snake assets; fix for curves during turns (including a 2-cell snake); background music, end-game SFX and turn SFX.
- **Dec 19:** COBRA start screen; three Adventure stages and Free Mode; mode/level pickers with saved unlocks; Lilita One theme; animal sprites, with the hog replaced by a 1x2 hedgehog. `6bade27` also **fixed an occupancy bug**: `is_free_for_animal` had its check inverted, so animals could spawn and move on top of each other. I reproduced that overlap on the old code.
- **Dec 20 (other threads, same day):** Windows/Linux/Web export presets (`e70327c`), "You died" game-over title (`ea81511`), `start_screen.gd.uid` tracked (`061deb4`), README brought in line with the game (`f7a2812`).
- **Dec 20, 13:52 (Tsumiki):** the snake head on the "CHOOSE MODE" title is drawn at 65% size (`fdfb5d2`). The "COBRA" title is unchanged. Tested: runs with no errors; the smaller head sits slightly low against the "E".

## 6. MVP status

Checked against `README.md` and `docs/implementation-plan.md` with headless test scripts (19 checks, run several times). Every check passes, including pause since `ce08876`.

| MVP item | Status | Evidence |
|---|---|---|
| Main scene runs with no errors | Done | Headless run: no script/scene errors |
| Tick loop, 1 cell per tick | Done | 0.75 s tick |
| Turning, no 180° reverse | Done | Test |
| Infinite deterministic chunked map | Done | Regeneration test |
| Chunk unloading | Done (today) | `fdb6b2e` |
| Camera follows head | Done | `_sync_camera` |
| Hazards and self-collision kill | Done | Tests (rock tile, body loop) |
| Eating: whole animal, +1 length, +1 score | Done | Mouse and hedgehog tests |
| All 3 animal kinds (mouse, rabbit, hedgehog) spawn; never overlap, sit on hazards or sit on the snake | Done | 400- and 600-tick invariant tests |
| Spawn outside view, population cap, despawn far | Done | Spawner tests |
| Win at length 20 | Done | Adventure stage 3 test (stages 1–2 win at 6 and 12) |
| Lose / win overlay with restart | Done | Tests |
| HUD: length, target, score | Done | Test |
| Pause (optional) | Done (today) | `ce08876` |
| Art for all animals | Done | The frog (the only animal without art) was removed; mouse, rabbit and hedgehog all have sprites |
| Web / Desktop export presets | Partial | Presets committed (`e70327c`). Web export works locally. Windows and Linux need export templates installed |

## 7. Known issues

1. **Screen often feels empty.** The despawn change helps (+25% on screen), but mice and hedgehogs never move and every animal spawns off-screen. About 4 animals are visible on average, out of 15–18 alive. Spawning a few animals inside the view (away from the snake) would help most.
2. **Junk files committed to git:** `scenes/game.tscn*.tmp` (3 files), `assets/sprites/*.png~` (4 files) and `assets/tiles/tiles_design.xcf`. These are editor backups and source art. They should be removed and added to `.gitignore`.
3. `shaders/radial_reveal.gdshader` is unused.
4. Every run prints a harmless leak warning on quit ("2 ObjectDB instances leaked, 1 resource still in use"). This happens without today's changes too.

## 8. Recommended next steps (priority order)

1. Spawn some animals on screen, away from the snake, or slow the despawn of static prey, so the field feels alive.
2. Install the Windows and Linux export templates (Editor → Manage Export Templates). Then test every build, including keyboard input in a browser.
3. Clean the repo: remove the `.tmp`, `~` and `.xcf` files and extend `.gitignore` (`*.tmp`, `*~`, `build/`).
4. Balance pass: tick speed, spawn chance and cap, terrain weights for each Adventure stage.
