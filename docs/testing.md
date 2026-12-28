# Testing

## Focused headless regressions

Run tests from the project root with a Godot 4.7 console executable. Local qualification uses Godot 4.7.2.

```powershell
./tools/run_tests.ps1 -GodotPath 'C:/path/to/Godot_console.exe' -TestName @('block_test', 'area_streaming_test')
```

Test scenes and their scripts live together in folders by system under `tests/`. Shared scenes, helpers, and reference data live in `tests/fixtures/`. The runner searches all test folders and selects scenes by their unique `*_test.tscn` basenames, such as `block_test`.

Logs go to `.godot/validation`. The runner requires exit code zero, a `PASS:` or `<scene>_test: PASS` marker, and no engine errors or warnings. A printed PASS does not override an earlier assertion or engine error.

For direct diagnosis:

```powershell
& 'C:/path/to/Godot_console.exe' --headless --path . res://tests/levels/transition_test.tscn --max-fps 60 --quit-after 1800
```

Run tests for changed behavior and affected integrations. Omitting `-TestName` discovers every regression scene; use that only for an explicitly requested full-suite run. Rendered-only scenes report SKIP in the headless run. Scenes with headless assertions can pass and still report that their rendered checks or image captures were skipped. The summary counts both kinds of skip. A missing result, nonzero exit code, or engine error or warning fails the scene. Run the rendered checks separately.

## Rendered checks

Run a scene without `--headless` to exercise its image assertions. The project defaults to D3D12 Forward+ on Windows. OpenGL Compatibility is an additional useful check:

```powershell
& 'C:/path/to/Godot_console.exe' --path . res://tests/rendering/shadow_style_test.tscn --max-fps 60 --quit-after 1800
& 'C:/path/to/Godot_console.exe' --path . res://tests/rendering/window_render_test.tscn --rendering-method gl_compatibility --rendering-driver opengl3 --max-fps 60 --quit-after 1800
```

`shadow_style_test` checks Game and standalone Soft/Crisp/Outer Blur/null composition, replacement, bypass, and restoration. Its image reads map logical pixel centers into the actual fitted image. `window_render_test` checks fitted dimensions and all styles at 768×720, 1024×960, and 1000×700. Both pass their focused rendered checks on OpenGL Compatibility and D3D12 Forward+.

`koopa_shadow_test` compares both walking poses at integer placements; headless execution skips its image checks. Fractional-position rasterization differences and the natural moving-Koopa pixel report remain open. Rendered checks and listening comparisons are required for visual/audio fidelity; headless playback assertions alone do not establish it.

## Fixtures and ownership boundaries

[Level completion coordinator test](../tests/sequences/level_completion_coordinator_test.tscn) checks direct and presentation-driven attempts, duplicate requests, wrong or missing presenters, weak reference expiry, cancellation before and after dispatch, successful reset and stale callbacks after reuse. Copy these files into an empty Godot project, preserving their paths.

- `scripts/sequences/level_completion.gd`
- `tests/sequences/level_completion_coordinator_test.gd`
- `tests/sequences/level_completion_coordinator_test.tscn`

Run `godot --headless --path . res://tests/sequences/level_completion_coordinator_test.tscn`. No autoloads or game assets are required. The [level completion test](../tests/levels/level_completion_test.tscn) checks that observers see COMPLETING before presentation startup or dispatch. It exercises rejected startup, transition cancellation, retry, direct and warp dispatch, stage routing and replacement during notification. During an animated retry it invokes the previous operation and finish callbacks and checks that the source stage, COMPLETING flow and dispatched ticket remain intact until the retry advances. Use `flagpole_ending_test` for cancellation after player retirement, `castle_rescue_test` for both bridge routes and `pipe_opening_test` for stage warps.

[Death sequence test](../tests/sequences/death_sequence_test.tscn) covers both callback orders, silent fallback, missing actors, timeouts, duplicates, cancellation inside a listener and reuse. Copy `scripts/sequences/death_sequence.gd` and both `tests/sequences/death_sequence_test.gd` and `tests/sequences/death_sequence_test.tscn` into an empty Godot project with the same paths. Run `godot --headless --path . res://tests/sequences/death_sequence_test.tscn`. No autoloads are needed.

For an integration comparison, drive the original and integrated LevelDeath with separate victims, identical deltas and the same callback schedule. Compare elapsed time, deadlines, active state, victim retirement and ordered signal timestamps after each input. Include immediate and missing presentations, early and missing audio callbacks, repeated callbacks, cancellation before completion and cancellation from the presentation listener. Use `death_test`, `pause_test` and `sound_mix_test` for the real player, suspension and audio path. The pause fixture reads `LevelDeath.elapsed`. Use `level_timer_test`, `halfway_restart_test` and `game_over_test` to check restart routing after completion.

[Countdown timer test](../tests/timing/countdown_timer_test.tscn) checks duplicate and skipped tick IDs, warning crossings and low starts, restarts, custom intervals and both expiration modes. To run it in an empty Godot project, copy `scripts/timing/countdown_timer.gd` and the `.gd` and `.tscn` files for `tests/timing/countdown_timer_test` with their paths intact. Run `godot --headless --path . res://tests/timing/countdown_timer_test.tscn`. No autoloads are required.

For an integration parity check, run LevelTimer alongside the pre-integration version with independent copies of the GameHandler time setter and session change signal. Record the timer properties seen inside each session, hurry and expiry callback. Compare phase, remaining value, warning state, expiry and ordered events at start and after every call. Include the start tick, duplicate IDs, suspended intervals, external time changes, the 100-to-99 crossing and the full interval at zero. The game tests `level_timer_test`, `hurry_music_test` and `time_score_test` cover the integrated countdown, music handoff and separate ending score conversion.

[Player screen bounds test](../tests/camera/player_screen_bounds_test.tscn) checks both edges, reversal momentum, fractional positions, independent zoom axes, oversized insets and equality at the fall threshold. To run in isolation, copy `scripts/player/player_screen_bounds.gd` and the `.gd` and `.tscn` files for `tests/camera/player_screen_bounds_test` into an empty Godot project, preserving their paths. Run `godot --headless --path . res://tests/camera/player_screen_bounds_test.tscn`. `camera_bounds_test` exercises the integration through BaseLevel at both zooms and checks reversal momentum, vertical motion and the clamp opt-out. `death_test` checks the exact fall cutoff in the main and lower areas. `coin_heaven_arrival_test` verifies the return to the main area without life loss, including camera framing, control during the fall and landing.

[Restart selector test](../tests/levels/restart_selector_test.tscn) checks opening priority, disabled or unavailable checkpoints, fractional boundaries, equality, repeated decisions and independent level thresholds. For an isolated run, copy `scripts/levels/restart_selector.gd` and `tests/levels/restart_selector_test.{gd,tscn}` into an empty Godot project with their relative paths intact. Run `godot --headless --path . res://tests/levels/restart_selector_test.tscn`. The test needs no autoloads, scenes from the game or camera.

[Player spawner test](../tests/player/player_spawner_test.tscn) checks invalid scenes, detached configuration, placement across transformed parents, the position seen in `_ready()` and rejection of a second placement. For an isolated run, copy `scripts/player/player_spawner.gd` and `tests/player/player_spawner_test.{gd,tscn}` into an empty Godot project with the same relative paths. Run `godot --headless --path . res://tests/player/player_spawner_test.tscn` from that project. No autoloads, level or player assets are needed.

[Transport data test](../tests/transport/transport_data_test.tscn) checks weak reference expiry, trip retention across handoff and independent arrival defaults. For a standalone check, copy the test scene and its script plus `scripts/levels/transport/transport_trip.gd` and `scripts/levels/transport/transport_arrival.gd` into an empty Godot project, preserving their paths. Run `godot --headless --path . res://tests/transport/transport_data_test.tscn` from that project. No autoloads or Mario scripts are required.

Use `transport_test` and `transport_lifecycle_test` for in-game resolution, cancellation and stale callbacks. Check the game-specific lock and camera handoff with `arrival_control_test` and `camera_arrival_test`. The opening, swimming and Coin Heaven tests cover animated exits, stage warps and marker arrivals.

Configure single-stage fixtures through `game.stages.assign([scene])` and reload through `game.stages[0]`. There is no `initial_level` alias. Assign timer settings and `player_start_configuration` before adding a fixture to the tree. `level_timer_test` explicitly selects enabled/disabled timer behavior, and `mario_form_test` explicitly selects Super; neither assumes the sandbox's defaults.

Use typed GameHandler setters such as `set_score()`, `set_coins()`, and `set_lives()`, with reads through `player_status`. Generic session access is for area/arrival IDs and custom run metadata. `state_machine_test`, `level_completion_test`, and `transport_lifecycle_test` cover metadata retention/reset and synchronous observer replacement.

The four Mesen transformation datasets used by `growth_handoff_test` are committed as `tests/fixtures/transformation_reference/transformation-mesen-*.csv`. They cover growth/damage while running/jumping, with the same bytes as the original captures. The fixture subfolder has a `.gdignore` so Godot does not import raw captures as translation tables; FileAccess reads them directly. Tests must not depend on ignored local research folders.

| Boundary | Focused checks |
| --- | --- |
| Area content and progress | `area_progress_store_test`, `block_test`, `level_progress_test`, `area_streaming_test`, `layout_grid_test`, `area_theme_test` |
| Spawn registry and policy | `enemy_spawn_test`, `one_up_test`, `super_mushroom_test`, `question_block_test`, `nested_entity_activity_test` |
| Entity theme application | `area_theme_test`, `mario_form_test`, `climbing_test`, `fireworks_test`, `animation_clock_test` |
| Entity activity and input | `entity_activity_test`, `nested_entity_activity_test`, `entity_input_test`, `enemy_contract_test` |
| UI theme binding | `area_theme_binding_test`, `hud_test`, `hud_scroll_test`, `title_test`, `player_status_test` |
| Lifecycle and presentation | `death_test`, `game_over_test`, `level_timer_test`, `transition_test`, `title_backdrop_test`, `mario_form_presentation_test` |
| Authored scene structure | `scene_hierarchy_test`, `entity_registry_test` |

[Area lifecycle test](../tests/levels/area_lifecycle_test.tscn) checks the exact sequence of runtime and storage calls using two rooms. It covers startup without a save, duplicate requests, a separate save, simultaneous population during handoff and restoration after teardown. For an isolated run, copy the scene and its companion script plus `scripts/levels/area_lifecycle.gd` and `scripts/levels/area_progress_store.gd` into an empty Godot project, preserving paths. Run `godot --headless --path . res://tests/levels/area_lifecycle_test.tscn`. This verifies the coordinator independently of BaseLevel.

[Area progress store test](../tests/levels/area_progress_store_test.tscn) covers nested snapshot copies, independent areas, wrong keys, forced resets, level changes and session clearing. To verify portability, copy the scene, its companion script and `scripts/levels/area_progress_store.gd` into an empty Godot project with the same paths. Run `godot --headless --path . res://tests/levels/area_progress_store_test.tscn`. No autoloads are required.

`level_progress_test` checks same-level recreation, stale level instances and title cleanup through GameHandler. `death_test` exercises both settings of `save_entity_state_through_death`. `game_over_test` checks when progress is cleared on return to the title.

BaseLevel delegates to LevelAreaLifecycle through its existing area methods. `area_streaming_test` checks layout and entity restoration across transfers and level replacement. `halfway_restart_test` checks player parenting and GameHandler registration at regular and halfway starts alongside camera limits and enemy cutoffs. `castle_bridge_test` covers ending reconstruction. `pipe_opening_test` exercises the intro, respawn and bonus routes. `block_test` re-enters `_load_area(active_area)` and checks count plus original entity identity. `title_backdrop_test` injects markers through `level.area_content.populate_layout()`; ordinary runtime population uses the coordinator's per-instance guard. Slot assertions inspect `level.spawn_registry` while normal capacity/claim calls stay on BaseLevel.

`pipe_opening_test` checks the 1-2 Warp Zone immediately before and at its reveal marker. It also checks a load at the marker, the three display labels, removal of the pipe spawners, and entry into 1-1 through each nested pipe.

Activity tests check both suspension orders, preservation of collision/state, processing restoration, and animation resynchronization. Nested tests verify that sleeping placements do not stop their live Goombas/shells, parent wake does not override child suspension, and cleanup releases spawn capacity. `AreaThemeBinding` checks cover idempotent startup, missing-theme fallback, instance-resource isolation, preserved HUD animation phase, old-area disconnection, and full subscription cleanup.

## Movement, contact, and rewards

- `swimming_test` replays 17 Mesen traces for both Mario and Luigi in the isolated `tests/fixtures/swim_sandbox.tscn`. It checks per-tick position, speed, stroke timing, seabed movement, and the surface limit. It also checks facing through reversals and swim pose cadence across Small, Super, and Fire. Open the sandbox directly to try the shared Swim state.
- `whirlpool_test` compares the sideways and vertical pull against 2,990 Mesen frames from the first 2-2 current. Ten input replays check tap and hold strokes, strokes on entry, both escape directions, delayed strokes, and the raw Y207/Y208 input boundary in the whirlpool sandbox.
- `blooper_test` paints a Blooper in the swim sandbox and compares its movement and knockout traces with Mesen. It checks the underwater atlas, both slot-turn rules, the fixed contact box, and the shared fireball, Starman, and player-damage paths. Its defeat replay samples every physics tick so delayed score checks remain aligned.
- Both Cheep Cheep spawner tests hold enemy spawns during pipe travel and player transformations, then check that the clocks resume on the next eligible tick. The swimming test also checks that disabling swimming preserves the cooldown and height history while area deactivation or unloading resets both. The flying test checks that suspension freezes both the cooldown and the late column clock.
- [Swimming Cheep Cheep test](../tests/enemies/swimming_cheep_cheep_test.tscn) compares 10 Mesen spawns and 1,100 movement ticks for both colors. It checks all eight spawn heights, cooldown and shared-slot contention, and third-slot bobbing in both directions. Open the [Cheep Cheep sandbox](../tests/fixtures/cheep_cheep_sandbox.tscn) and press F6 to play it in isolation.
- [Flying Cheep Cheep test](../tests/enemies/flying_cheep_cheep_test.tscn) compares 804 Mesen flight and defeat ticks, including retained fractions, both directions, bridge pass-through, above-camera knockouts and delayed shell hits. It checks fixed 200-point stomps, the smaller rebound with Jump held or released, both animation phases and flight-facing directions, native knockout-facing handoffs from both sides, damage, Starman priority, double stomps, pause, and slot reuse. Open the [flying fish sandbox](../tests/fixtures/flying_cheep_cheep_sandbox.tscn) and press F6 to try its two placed fish.
- [Flying Cheep Cheep spawner test](../tests/enemies/flying_cheep_cheep_spawner_test.tscn) checks all 28 saved Mesen cases directly against the launch calculator and again through the spawned fish. It verifies origin, velocity and delay, including leftward movement. It also checks that a full registry prevents an attempt while a free fourth slot consumes the cooldown without spawning. The test replays 3,465 normal/fast/halfway route ticks in both the isolated sandbox and the actual 2-3 scene (6,930 comparisons). It checks queued start/stop timing, cooldowns, all five shared slots, retained fractions after cleanup, spawn-frame movement, configurable enemy limits, pause, and suspended gameplay. The below-screen fish matches 137 native ticks in slot 0 and 65 in slot 3, including vertical retirement and fraction handoff. Activation edges, full-registry delays, missed entries, non-respawn and runtime pause are also covered. Native random bytes are replayed to compare the selection rules; the game uses its normal random source. Open the [stream sandbox](../tests/fixtures/flying_cheep_cheep_spawner_sandbox.tscn) and press F6 to try continuous spawning. `halfway_restart_test` checks activation after a real 2-3 death, then clean state after another death with the below-screen fish active.
- `swimming_area_test` checks the 2-2 opening, underwater arrival lock, bubbles, and surface pipe exit for Mario and Luigi. It verifies that a fresh Jump uses land movement after emergence. The neutral drop compares position and vertical speed through landing, including the one-tick hold at 49 px. The held-input replay checks that Right begins accelerating and Jump starts exactly one stroke on the first controllable tick. The stage test also checks Cheep Cheep activation and cutoff at the traced camera positions, the first spawn location, and continued movement of fish after the cutoff.
- `swimming_bubble_test` replays 355 Mesen ticks in the swim sandbox and checks the shared spawn timer, both facings, fractional rise, reuse of all three slots, HUD cutoff, and pause.
- `grounded_start_test` checks Mesen walk and run starts in both directions through top speed, including the signed horizontal fractions. It verifies 24 takeoffs around the existing jump speed bands. `running_gap_test` checks ten seeded one-tile crossings, two runs from rest, and a two-tile fall.
- `jump_benchmark_test` checks six takeoff positions, launch displacement/speed, exact 83-pixel logical rise from the rounded takeoff baseline, and expected reach/miss outcomes.
- `landing_rejump_test` compares 20 Small/Super, both-direction flat-ground cases with recorded reference data: immediate/delayed re-jumps, tapped/held Jump, contact-frame rejection, initial velocity, early horizontal samples, apex tolerance, and one integration per tick. It does not establish all-terrain parity or input buffering.
- `down_direction_test` checks grounded Down/direction filtering and coasting, low-speed stop rules, crouch release, jump eligibility, and airborne steering. `super_mario_movement_test` retains crouch-jump/landing coverage.
- `canvas_terrain_test`, `super_mario_corner_test`, and `enemy_canvas_test` exercise head/side contact, block/ground response, real hurtbox overlaps, and block-hit shape queries across canvas hierarchies.
- `vertical_fraction_test` compares 313 captured arithmetic steps exactly. `vertical_jump_reference_test` checks a natural stationary jump/break sequence. `brick_seam_reference_test` compares 182 post-break vertical samples from 14 running/seam routes while replaying recorded horizontal positions; it does not independently verify horizontal integration.
- `brick_neighbor_test` checks 20 full-jump cases, reaction gating, and directional outcomes. It also runs ten input-only approaches and checks head penetration and first descent on the 56 px run-ups in both directions. `brick_break_test` / `brick_debris_test` cover capability selection, temporary collision, scoring, theme, pause, and effect cleanup.
- `block_top_coin_test` covers Small bumps and Super breaks across both canvas hierarchies. It checks same-cell pickup, adjacent coin exclusion, duplicate collection, rollover, effect origin and pause, and coin persistence after an area round trip.
- `enemy_boundary_test` covers activation-column rounding, cleanup thresholds, and simultaneous paired movement. `shell_spawn_contact_test` verifies retry after rejected contact, exactly-once chain rewards, and a moving shell passing the far Goomba of a pair beyond the right edge.
- `score_popup_test` checks placement, one-pixel rise, the 48-tick lifetime, pause, display-only lifetime, and absence of reward side effects. Entity callers retain reward ownership; flagpole and block-coin lifetimes remain separate.
- `camera_arrival_test`, `corner_correction_test`, and `area_background_test` cover return-pipe framing, correction-excluded camera progress, background bounds, and shadow routing.

Pipe entry/transfer, sideways-pipe, climbing, and flagpole-ending tests also accept `-- --super` for their Super configuration. Their timing/contact assertions should remain meaningful when fixtures are isolated from authored stage settings.

`jump_benchmark_test`, `super_mushroom_test`, `pipe_transfer_test`, and `flagpole_ending_test` accept `-- --luigi` to use Luigi's inherited scene. Add `--trace` to the jump benchmark to compare per-tick position, velocity, and state.

`fire_form_test` checks Fire artwork for Overworld, Underground, and Castle, 63-update palette timing, pause, walking atlas alignment, cancellation, and character-specific Fire-to-Small damage. Run it with rendering enabled to capture each character during the palette cycle.

`fire_flower_test` checks block emergence and crop, four global palette phases, stationary motion, pickup for both characters in all three forms, and the delayed 1,000-point reward. A rendered run captures the flower partway through emergence.

`tiered_reward_test` holds each mushroom and the Fire Flower in overlapping contact on an eligible tick. It checks that collection is rejected through three pixels of rise and accepted at four, with a one-pixel rise every four updates.

`starman_test` checks release from painted reward data, all four item frames in each theme, emergence clipping, collection at four pixels of rise, the five-tick score delay, and bounce and wall-reversal positions from Mesen.

`starman_effect_test` checks two complete Mesen timing traces, enemy damage protection, the music handoff, refresh, and pause. Run it with a renderer to also check the recolored sprite pixels and Fire throw overlay. The pipe transfer and flagpole ending tests check that protection, palette, and music clear at their respective handoffs.

`starman_enemy_test` checks contact priority, the hit-frame pose and body movement, the next-update reveal, and the five-tick score award. It includes a Koopa hit at exact box-edge contact before Godot refreshes its cached overlap. It covers walking and squashed Goombas, walking Koopas, and idle, moving, and stunned shells.

`hurry_music_test` checks the warning at 100 → 99, starts at 101, 100, 75 and zero, a disabled timer, pulse priority during the warning, pause, Starman handoff, fast music through the secret pipe, and flagpole cancellation during the warning and fast music.

`fireball_test` compares per-tick positions, vertical speeds, and bounce flags with the Mesen right, left, and wall traces. It checks shots passing beneath a one-tile-high gap in both directions and bursting when the probe enters the brick. It also checks burst frame selection and release timing, the vertical cleanup boundaries with an offset camera, fresh versus held Run input, alternating slot rejection and reuse, and player limits of zero, one, and two. Throw-pose cases also check the first shot position and its absolute draw priority.

The same test checks Fire throw duration and pose selection for both characters while standing, walking, running, and jumping with or without horizontal movement. A rendered run checks each pixel of the full throw and the two partial compositions in both directions.

The enemy impact fixtures use captured Goomba, Koopa, and shell positions to compare contact timing, the initial knockout step, the early launch arc, delayed scoring, and burst release. They also check the left and right eligibility cutoffs and a shot that defeats two enemies in descending slot order.

`title_test` checks the HUD name and lives portrait on the initial and restart intro cards and the Mario reset on title return. The Time Up and Game Over tests check the active name on those cards, including Game Over after the player level is removed.

Pipe entry and transfer checks cover simultaneous Up+Down, grounded Down with a horizontal direction, and Down+Right on the landing tick. The sideways check walks to the lower mouth, releases Right, and verifies entry with neutral input when facing right and rejection when facing left.

## Deterministic audio teardown

Successful scenes call `await preload("res://tests/fixtures/finish_test.gd").finish(get_tree())` after assertions and ordinary cleanup. This stops remaining non-positional audio and waits for two observed AudioServer mix boundaries, with a one-second timeout. A cooperative one-millisecond pacing step prevents accelerated frames from exhausting the test limit while the audio thread waits. Timeout fails the test; warnings are not suppressed. Only final test teardown pauses the test tree.

`audio_shutdown_test` verifies stopped stream/playback weak references become invalid. This addresses the isolated deferred-audio cleanup warnings; native shutdown failures still need investigation if reproducible.

## Manual play and listening

- Exercise keyboard/controller movement, quick reversals, landing/re-jumps, and pipe/ledge contact at different window sizes and refresh rates.
- Pause during jumps, item release, pipe animation, death, and endings. Verify frozen world/audio, the pause cue, and fresh-press resume; repeat in F6.
- Travel through 1-1's secret area and return. Check camera, artwork, HUD, music, and retained rewards.
- Test Super growth/shrink while running and airborne, crouch release inside terrain, damage protection, and subsequent collection.
- Verify question/hidden/reward-brick contents, coin rollover, depletion, ordinary brick debris and 50 points, then revisit the area.
- Verify life loss by enemy/pit/timeout, restart, and final-life return to a clean title.
- Finish with timer endings 1, 3, and 6; check fireworks, 500 points per burst, pause, score conversion, and music handoff.
- Compare audio with Mesen at the same playback level. Investigate note period, envelope, cutoff, retrigger, and channel interaction before changing pitch or amplitude.

`arrival_control_test` verifies exactly 17 locked movement ticks followed by held-input response, continued falling, controller disconnection/reconnection, pause preservation, direct-placement timing, a stationary 17-tick pre-emergence hold, immediate control after animated exit, cancellation, and unchanged start/respawn eligibility for ordinary levels. Pipe entry/transfer, sideways travel, camera return, transport lifecycle, death, title, and pause scenes cover the affected integrations.

`pipe_opening_test` clears 1-1 through the flagpole and verifies that the configured Game advances to the 1-2 castle doorway. It checks the automatic walk in standalone and game flow, including an alternate entrance ID and opposing input. It also verifies the underground input handoff, the early restart at PlayerSpawn, and the surface flagpole handoff to 1-3.

`piranha_plant_test` checks all seven authored pipe mouths, camera activation, the themed sprite, the traced movement and 32-pixel proximity cutoff, live contact bounds, fireball and Starman defeats, shell and block immunity, damage from above, delayed scoring, and slot release on cleanup.

`bowser_test` checks camera activation at the authored 1-4 position and the Castle palette, then replays seeded Mesen patrol and jump samples. It verifies the mouth-open patrol hold, rear offset in both facings, inclusive contact edges, and Super Mario's damage response to both halves. Its projectile cases cover single-box and seam hits, popup position by struck half, the Goomba reveal and its launch positions, the five-tick score delay, and retired boxes.

`moving_lift_test` checks repeating lanes in both directions, contact thresholds, riding, pause, the first 15 ticks of jump-off, rider release at wrap, spawn and replacement with the enemy registry full, camera cleanup, and area reload. It follows both authored 1-2 pairs through a full cycle and verifies the single horizontal and vertical lift spawners against Mesen path samples. The single-lift cases cover carry through the cycle, spawning with zero enemy capacity, and retirement for the rest of the area visit.

`halfway_restart_test` uses 1-1 and 1-2 with transitions enabled. In 1-1 it checks camera-left X=1279 and X=1280, forward scrolling, and the secret room's return framing and death behavior. In 1-2 it checks main-area camera-left X=1535 and X=1536, including the main area's world offset, plus a death in the authored bonus room. It verifies that the 1-2 triplet spawns on a normal approach and stays absent after a halfway restart, while the next Goomba and pipe plants still spawn. Both stages verify repeat deaths at the halfway camera limit.

`title_background_test` verifies a Game-selected backdrop on startup and stage-completion return, suspended backdrop actors, and a different backdrop selection on a later menu return. It also checks that a run can start at 1-2 through the override while the title backdrop still uses 1-1. Game-over and animated-return paths remain covered by the title/lifecycle regressions.

The former playable Test Level is retained only as `tests/fixtures/sandbox_level.tscn`. Regression scenes use its stable geometry independently of 1-1 and the configured title backdrop.

`delayed_reward_test` checks the six-update enemy/power-up award delay, pause, exactly-once delivery after actor/popup deletion, concurrent life awards, and shutdown cancellation. Enemy interaction tests wait for pending awards separately from their immediate reaction assertions.

`spawn_registry_test` verifies category-local slot lookup before tree entry, the five-enemy default, a Game scene override, a zero limit, lowest-free reuse without renumbering, independent power-up capacity, untracked categories, oldest-actor replacement, and safe release after deferred replacement exits.

`block_hit_receiver_test` verifies acknowledged enemy/mushroom delivery, repeated recoverable hits, permanent-defeat rejection, unbound/freed callbacks, emergence and suspension guards, and unchanged launch direction/velocity.

`block_receiver_order_test` checks 12 receiver arrangements for both bump and break on normal and CanvasLayer-backed levels (48 combinations): slot/tree ordering, slot reuse, category priority, rejected and out-of-range receivers, unregistered fallback, emerging power-ups, the last enemy slot, no accepted receiver, and exactly one delayed entity reward.

The same test covers five Goomba arrival cases. It checks a late landing on a bouncing brick, a walk-on from an adjacent brick, an arrival after the bounce, a landing on the tick after shatter, and a later arrival after the broken tile is removed. A second Goomba verifies that a consumed bounce cannot hit again.
