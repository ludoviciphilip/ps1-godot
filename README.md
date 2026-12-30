# PS1 Maker

**Open-source PS1 / PSX retro 3D toolkit for Godot 4** — vertex jitter, affine texture warping, dithering and baked vertex lighting, plus a level painter, procedural dungeons and RPG Maker-style events.

[![License: MIT](https://img.shields.io/github/license/ludoviciphilip/ps1-godot)](LICENSE)
[![GDScript](https://img.shields.io/badge/GDScript-pure-478cbf)](addons/ps1_godot)
![Godot 4.5+](https://img.shields.io/badge/Godot-4.5%2B-478cbf?logo=godotengine&logoColor=white)

**[Features](#the-ps1-look)** · **[Install](#install)** · **[Usage](#usage)** · **[Demo](#demo)**

| | |
|---|---|
| ![courtyard](https://raw.githubusercontent.com/ludoviciphilip/ps1-godot/main/docs/showcase_courtyard.png) | ![painted vista](https://raw.githubusercontent.com/ludoviciphilip/ps1-godot/main/docs/showcase_vista.png) |
| ![dark water and light shafts](https://raw.githubusercontent.com/ludoviciphilip/ps1-godot/main/docs/showcase_water.png) | ![hoard and boss reveal](https://raw.githubusercontent.com/ludoviciphilip/ps1-godot/main/docs/showcase_hoard.png) |

*Real frames from Pulvis, the souls-like PS1 Maker is built alongside. The environments use the toolkit's own pieces;
the characters belong to the game and are not included.*

## Why

Requires **Godot 4.5 or newer** (tested on 4.5, 4.6 and 4.7). Godot's renderer is built for modern lighting, so getting an authentic PS1 / PSX look — wobbly
vertex-snapped geometry, warping affine textures, 15-bit dithered color, pre-lit Silent Hill/Resident
Evil-style vertex lighting — normally means writing it all from scratch. PS1 Maker reproduces the
hardware quirks that make PS1 games look the way they do, without getting in the way of modern
gameplay code, and adds the production tools (level painter, procedural dungeons, RPG Maker-style
events, menus, particles, audio) to actually ship a game with that look. It grew out of, and is
battle-tested in, a real souls-like/horror project.

## The PS1 look

| Effect | How |
|---|---|
| Vertex jitter (wobbly geometry) | Vertices snapped to a low-res screen grid in clip space |
| Affine texture mapping (warping textures) | Perspective correction undone in the shader |
| Per-vertex (Gouraud) lighting | `vertex_lighting` render mode |
| Crunchy textures | Nearest filtering, no mipmaps |
| Low resolution | 320x240 base viewport, integer-ish nearest upscale (widens on 16:9) |
| 15-bit color + dithering | Full-screen post-process with a 4x4 Bayer matrix |
| Fog / short draw distance | `Environment` depth fog + `PS1.draw_distance()` / `PS1LOD` with dithered fades |
| Screen-door transparency | `dither_alpha` material (no alpha blending, like the PS1) |
| Alpha-tested textures | `cutout` material (fences, grass, foliage) |
| 4/8-bit CLUT textures | `PS1Palette.quantize(tex, 16)` (k-means palette) |
| Pre-lit geometry (Silent Hill / RE style) | `PS1Bake`: lights + raycast shadows baked into vertex colors, cached to disk |
| Fixed screen palette | `PS1.set_screen_palette()` / `PS1.palette_from_screen(24)` |
| Particles: PS1-looking CPU particles + 11 presets | `PS1Particles` |
| Audio: SPU-ish buses, pitch-varied one-shots, music crossfade | `PS1Audio` |
| Events (RPG Maker style): pages, triggers, text/choices, variables, custom commands | `PS1Event` + "PS1 Events" panel |
| Level painter (RPG Maker style) | `PS1GridLevel` + "PS1 Pieces" panel: paint pieces on a grid in the 3D viewport, auto-edge walls, layers, undo, "Test here"; starter piece kit included |
| Sprites (trees, fire, particles) | `PS1Sprite`: billboards with jitter, alpha test and sprite-sheet animation |
| Composite video (TV) look | `PS1.set_composite(1.0)`: chroma bleed, line jitter, grain, vignette |
| CRT at native resolution | `PS1.set_crt(1.0)`: scanlines, aperture grille, curvature |
| On-defeated events, drops, loading screen | `PS1Event` "On signal" pages (+ Event button), `PS1CmdSpawn`, `PS1CmdChance`, `PS1Loader` |
| Procedural levels | `PS1LevelGen`: dungeons, catacombs, caves, mazes, ruins, built from grid pieces (editor button or code) |
| Vertex paint (fake AO, gradients, grime) | `PS1VertexPaint`, or *Vertex paint* options on `PS1BakedLevel` |
| Mist, shockwaves, footwork | `PS1Mist` (soft fog walls/banks), `PS1Shockwave` (dust ring that is also a hit area), `PS1Anim.graft()` (real legs under upper-body animations) |
| Water works | `PS1Water.add_glint()/add_pool()` (reflected streaks, bright patches), `PS1Waterfall`, `PS1GrateLight` (ceiling grate and beam), `PS1GlowVeil` (light in a doorway), `PS1StoneFace` (colossal face whose mouth is a passage), `PS1Gothic.sluice_gate()`, `PS1Crypt.kneeling_figure()` |
| Sky dome and water | `PS1Sky` (gradient into fog, clouds, stars, moon), `PS1Water` (waves, scrolling affine layers, dithered transparency) |

![demo](https://raw.githubusercontent.com/ludoviciphilip/ps1-godot/main/docs/demo.png)

## Install

1. In the editor's **AssetLib** tab search for **PS1 Maker** and install it, or copy `addons/ps1_godot/` into your project.
2. *Project > Project Settings > Plugins*: enable **PS1 Maker**. This registers the `PS1` autoload and the `ps1_*` shader globals.
3. Restart the editor (shader globals are only picked up on startup).
4. Recommended project settings (see this repo's `project.godot`):
   - `display/window/size/viewport_width/height = 320 x 240`, `stretch/mode = viewport`, `stretch/aspect = expand`
   - `rendering/textures/canvas_textures/default_texture_filter = Nearest`
   - `rendering/anti_aliasing/quality/msaa_3d = Disabled`

## Usage

**Materials from code**
```gdscript
var mat := PS1.material(my_texture, Color.WHITE, Vector2(4, 4))   # texture, tint, uv scale
var glow := PS1.material(tex, Color.WHITE, Vector2.ONE, Color.ORANGE, 2.0)  # + emission
var cape := PS1.material(tex, Color.WHITE, Vector2.ONE, Color.BLACK, 0.0, true)  # double-sided
```

**All options** (`PS1.make`)
```gdscript
var fence := PS1.make(fence_tex, {mode = "cutout", alpha_cut = 0.5})
var ghost := PS1.make(tex, {mode = "dither_alpha", color = Color(1, 1, 1, 0.4)})
var crunchy := PS1.make(tex, {texture_color_levels = 8})   # per-channel levels, cheap
```
Modes: `opaque` (default), `double_sided`, `cutout`, `dither_alpha`, `unlit`, `unlit_cutout`.
Other keys: `color`, `uv_scale`, `emission`, `emission_energy`, `alpha_cut`, `texture_color_levels`, `vertex_color`.

**Texture palettes** (like PS1 4-bit / 8-bit CLUT textures)
```gdscript
var tex16 := PS1Palette.quantize(my_texture, 16)          # k-means, once at load
var tex16d := PS1Palette.quantize(my_texture, 16, 0.5)    # + ordered dithering
```
Or in the editor: select textures in the FileSystem dock, open `addons/ps1_godot/tools/quantize_selected.gd`
and run it (*File > Run*). It writes `<name>_16c.png` next to each texture.

![palette](docs/palette.png)

**Draw distance and LOD**
```gdscript
PS1.draw_distance($Trees, 20.0, 4.0)   # dithered fade between 16 and 20 m, then culled
```
`PS1LOD` node: its children are the levels (child 0 up close). `distances = [15]` switches to child 1
at 15 m, `draw_distance = 27` hides the last level, `fade = 3` makes every switch a dithered
cross-fade (`0` = hard pop, very PS1). In and out fades use complementary dither patterns, so the
two levels never leave holes or overlap.

![lod](docs/lod.png)

**Baked vertex lighting** (pre-lit geometry, the Silent Hill / Resident Evil way)
```gdscript
await PS1Bake.bake_scene($Level, Color(0.2, 0.2, 0.25))   # ambient; shadows on by default
```
Bakes every visible light (directional, omni, spot) plus raycast shadows into vertex colors and
switches the materials to the `unlit` variant (`texture * vertex color * 2`, the PS1's 2x
modulation). Static levels get lighting and shadows for free at runtime; keep characters and
moving props on lit materials. Lighting is per vertex, so subdivide big surfaces.
`mesh.set_meta("ps1_no_bake", true)` skips a mesh, `"ps1_no_cast"` bakes it without casting
shadows (small props sitting on a light), `light.set_meta("ps1_no_shadow", true)` disables a
light's shadows. Cutout meshes (grass, fences) never cast baked shadows.

**One-click bake (recommended workflow)**
1. Put the static geometry of your level under a **`PS1BakedLevel`** node (set its `ambient`).
2. Click **PS1 Bake** in the 3D editor toolbar. The scene is saved and baked in a background
   headless process (physics is needed for the shadow rays), and the result goes to
   `res://ps1_bake_cache/`.
3. At runtime the node loads the cache instantly; if the level changed since the bake, it rebakes
   on load and saves again (when running from the editor).

Same thing from a terminal / CI: `godot --headless --path . res://my_level.tscn -- --ps1-bake-only --ps1-bake-force`

**Bake once, load instantly (from code)**
```gdscript
await PS1Bake.bake_scene_cached($Level, Color(0.2, 0.2, 0.25))   # -> res://ps1_bake_cache/<scene>_<node>.res
```
The first run bakes and saves; later runs load the result (demo: ~400 ms -> ~80 ms). The cache is
rebuilt automatically when meshes, transforms or lights change. Run the scene once from the editor
and ship the cache file with your game (`res://` is read-only in exported builds).

![baked](docs/baked.png)
*Left: realtime vertex lighting. Right: baked (light + shadows in vertex colors, unlit materials).*

**Sprites** (`PS1Sprite`: pivot at the bottom center)
```gdscript
var pine := PS1Sprite.new()              # lit, turns around Y only: trees, sprite characters
pine.texture = PS1Textures.pine()
pine.size = Vector2(3, 6)

var fire := PS1Sprite.new()              # unlit, always faces the camera: fire, effects
fire.texture = PS1Textures.flame_sheet() # 4 frames side by side
fire.hframes = 4
fire.fps = 10.0
fire.lit = false
```
Materials `billboard` / `billboard_unlit` also work on any quad, including `GPUParticles3D`
draw passes. Frame selection is a per-instance uniform (`ps1_uv_rect`), so many sprites share
one material.

![sprites](docs/sprites.png)

**Composite video filter**
```gdscript
PS1.set_composite(1.0)   # 0 = off. Chroma bleeds over ~3 pixels, luma stays sharp, rare line
                         # jitter, grain and vignette. Applied after dithering, so it "melts"
                         # the dither pattern like a real TV did.
```
![composite](docs/composite.png)
*Left: clean output. Right: composite filter.*

**Screen palette** (the whole frame limited to N colors, max 256)
```gdscript
PS1.set_screen_palette(PackedColorArray([Color("#0b0c10"), Color("#3a2f2a"), ...]))
await PS1.palette_from_screen(24)   # k-means palette of the current frame, applied at once
PS1.clear_screen_palette()
```
`palette_from_screen` counts each distinct color once, so small but important areas (a fire, a
moon) keep their colors. Uses the global dithering setting.

![screen palette](docs/screen_palette.png)

**Sky and water**
```gdscript
var sky := PS1Sky.new()                  # follows the camera; horizon = fog color by default
sky.clouds = PS1Sky.cloud_texture()
sky.moon_direction = $Moon.global_basis.z
add_child(sky)

var pond := PS1Water.new()               # subdivided plane with vertex waves
pond.size = Vector2(6, 4)
pond.color = Color(0.35, 0.5, 0.62, 0.7) # alpha = screen-door density
add_child(pond)
```

**Shader globals at runtime**: use `PS1.set_global(name, value)` / `PS1.get_global(name)`.
(`RenderingServer.global_shader_parameter_get()` only works inside the editor.)

**Hit flash** (per-instance, no material duplication)
```gdscript
PS1.flash($Enemy)                         # white flash, 0.12 s
PS1.flash($Player, Color.RED, 0.2)
```
A material can take only part of the flash, so eyes or teeth keep reading while the body blinks:
`material.set_shader_parameter("flash_scale", 0.2)` (default 1; 0 ignores the flash).

**Convert imported models (Blender .glb, .blend...)**
```gdscript
PS1Convert.apply($Knight)   # keeps albedo color/texture, emission and cull mode
```
Or do it at import time: select the model, in the *Import* dock set **Import Script** to
`res://addons/ps1_godot/import/ps1_post_import.gd` and click *Reimport*.

**Shaders** (use directly on a `ShaderMaterial`):
- `shaders/ps1_lit.gdshader` / `ps1_lit_double_sided.gdshader` - parameters `albedo_tex`, `albedo_color`, `uv_scale`, `emission_color`, `emission_energy`
- `shaders/ps1_post.gdshader` - applied automatically by the `PS1` autoload

**Global settings** (*Project Settings > Shader Globals*, or at runtime with `RenderingServer.global_shader_parameter_set`):

| Global | Default | Meaning |
|---|---|---|
| `ps1_snap_resolution` | `(320, 240)` | Grid vertices snap to. Lower = more wobble |
| `ps1_jitter_enabled` | `1.0` | Vertex snapping on/off |
| `ps1_affine_enabled` | `1.0` | Affine texture warping on/off |
| `ps1_dither_enabled` | `1.0` | Dithering on/off |
| `ps1_color_levels` | `32.0` | Levels per color channel (32 = 15-bit color) |

**Debug keys** (debug builds only; set `PS1.debug_keys = false` to disable):
F1 jitter, F2 affine, F3 dither, F4 resolution (240p/360p/480p), F5 color depth, F9 composite, F10 CRT.

### CRT

`PS1.set_crt(1.0)` (or F10) adds a CRT at your monitor's **native** resolution: scanlines whose
width follows brightness, an RGB aperture grille and tube curvature. While it's on, the window
renders at native resolution and the post-process samples it on the low-res grid, so the PS1
picture itself is unchanged (it does cost more GPU). Combine with `set_composite()` for the full
"console on a TV" look; tweak with `PS1.crt_params(curvature, scanlines, mask, brightness)`.

Text stays readable: while the CRT is on, CanvasLayers with `layer >= PS1.crt_ui_layer` (2) —
HUD, dialog boxes, menus — draw over the tube, sharp. Put world-space 2D that should be filtered
on layer 0–1, or set `PS1.crt_covers_ui = true` to filter everything.

![crt](docs/crt.png)

## Settings, pause menu & translations

![settings](docs/settings.png)

```gdscript
PS1Locale.setup("res://lang/strings.csv")            # en + every translated column
PS1Settings.add_binding(&"attack", "Attack")         # rebindable (keyboard + gamepad)
PS1Settings.add_option({key = "game/shake", section = "video", label = "Screen shake",
	type = "bool", default = true, apply = func(v): shake_enabled = v})
PS1Settings.setup()                                  # loads user://ps1_settings.cfg and applies it

PS1SettingsMenu.open()                               # title screen "Settings"
PS1PauseMenu.open_action = &"pause"                  # Esc / Start in game
PS1PauseMenu.entries = [["Resume", PS1PauseMenu.RESUME], ["Settings", PS1PauseMenu.SETTINGS],
	["Save", func(m): save(); m.toast("Saved")], ["Quit", PS1PauseMenu.QUIT]]
```

- Option types: `bool`, `range` (`min`, `max`, `step`, `suffix`), `choice` (`choices` = `[[value, label], ...]`).
  Values: `PS1Settings.get_value(key)`; changes: `PS1Settings.signals().changed`.
- Camera code reads `PS1Settings.mouse_sensitivity()`, `stick_sensitivity()`, `invert_y()`.
- Translations: write texts in your own language; *Project > Tools > PS1: Update translation CSV*
  collects event texts, choices, prompts and every `tr("...")` / `PS1Locale.mark("...")`, keeping
  what's already translated. Fill the columns, done — events translate themselves, `{variables}` included.
- Demo: `demo/settings_demo.tscn` (Esc).

## Gothic architecture & panoramas

**PS1Gothic** builds low-poly medieval/gothic architecture in code: curtain walls with
battlements, polygonal towers, spires, gable roofs, pointed (ogival) doorways and arch moldings,
lancet and rose windows with stone tracery, buttresses, columns (whole or broken), steps, ruined
towers, braziers, plus graveyard props (tombstones, crosses, swords stuck in the ground, dead
trees). Faces are subdivided for vertex lighting and UVs are world-space boxes (`uv_meters`), so
textures line up across pieces. Shapes go into named surfaces, each with its own material.

```gdscript
var g := PS1Gothic.new()
g.wall(Vector3(0, 0, -15), 20.0, 8.0, 1.2)         # wall with merlons
g.portal(Vector3(0, 0, -15), 5.0, 8.0, 4.0, 1.8)    # pointed doorway through it (walkable)
g.tower(Vector3(10, 0, -15), 2.8, 14.0)
g.surface("roof").spire(Vector3(10, 14.8, -15), 3.4, 10.0)
g.surface("glow").rose(Vector3(0, 6, -14.3), 1.2)
g.surface("stone").rose_tracery(Vector3(0, 6, -14.3), 1.2)
level.add_child(g.build({stone = stone_mat, roof = roof_mat, glow = glow_mat}))   # + collision
```

New textures for it: `PS1Textures.ashlar()`, `flagstones()`, `slate_roof()`, `banner()`.

**PS1Backdrop** is the "new area, look at that view" layer: far silhouettes (a castle on the
mountain, a cathedral across the valley, mountain ridges) drawn past the camera's far plane, in
front of the sky. Each layer fades into the haze by distance, its feet sink into a moonlit sea of
mist, and surfaces named `glow` become lit windows. No lights, no fog, never culled.

```gdscript
var bd := PS1Backdrop.new()
bd.haze_color = fog_color
bd.mist_height = -9.0
add_child(bd)
bd.add_mist_sea()
bd.add_mesh(PS1Backdrop.ridge(3, 1100.0, 150.0), Transform3D(Basis(), Vector3(0, -30, -520)), 0.45)
bd.add_mesh(castle.mesh(), Transform3D(Basis(), Vector3(0, 8, -125)), 0.15)   # a PS1Gothic mesh
```

Demo: `demo/gothic_demo.tscn`.

### Painted vistas: PS1Vista

A colossal landmark and a misty valley in a few draw calls, past the camera's far plane (no
lights, no fog, never reached):

```gdscript
var vista := PS1Vista.new()
vista.mist_color = Color(0.34, 0.43, 0.61)      # match your sky's horizon
add_child(vista)
vista.mist_sea(-13.0)
vista.cathedral(0.0, 400.0, 12.0)               # bearing 0 = -Z, rose window 12 degrees up
vista.valley(180.0, 400.0)                      # south: bridges, keeps, ember horizon
vista.mountains(520.0, 4.0, 0.55, 3, [135, 225])
```

`cathedral()` takes `{ash, halo, width, height, aura, wind}`; `valley()` takes
`{ember, mountains, relief, mist_color}`. Your own shapes: build them with `PS1Silhouette`
(`rect`, `poly`, `lancet`, `spire`, `arches`, `ridge`, `crag`, `ruin_tower`...) and
`vista.add_sheet(shape, vista.facing(bearing, distance), color, order)`; bigger `order` draws in
front. If your camera looks down, keep walls low and put the landmark's focal point just above
them.

For the ruins in the foreground, `PS1Gothic` has `broken_wall()`, `ruin_arch()` and
`gnarled_tree()`. A fire on a baked floor gets `PS1LightPool`:

```gdscript
var pool := PS1LightPool.new()
pool.radius = 5.0
pool.position = fire_position + Vector3(0, 0.02, 0)
add_child(pool)
```

### Set pieces: seals, doors, banners and ground mist

```gdscript
var door := PS1DoubleDoor.new()       # arched iron-bound leaves; visual (block it yourself)
door.variable = "gate_open"           # swings open when the event variable reaches 1
add_child(door)

var seal := PS1SequenceSockets.new()  # one hollow per step of a PS1Sequence
add_child(seal)
seal.add_socket(Vector3(0, 5, 0))     # add_socket(pos, parent = null), faces +Z
seal.add_socket(Vector3(-0.7, 3.9, 0))
seal.add_socket(Vector3(0.7, 3.9, 0))
seal.follow(my_sequence)              # embers per right step, dark on a wrong one

var flag := PS1Banner.new()           # torn pennant in the wind (or hanging = true)
flag.length = 3.0
add_child(flag)

var mist := PS1GroundMist.new()       # drifting low fog, walk-through
mist.size = Vector2(16, 10)
add_child(mist)
```

Stonework to go with them: `PS1Gothic.headstone()` (names scraped away: surface `"epitaph"`,
texture `PS1Textures.epitaph()`), `chain()`, `crenels(..., broken, seed_)` and
`rampart(..., broken, seed_)`, and `PS1Crypt.sentinel()` (a faceless guardian with a greatsword).
At night a stone needs its light painted on: `grave_marker(base, kind, w, h, rot_y, lean, "moon",
light_dir)` puts the outline faces turned toward `light_dir` on the `"moon"` surface (an unlit pale
material). Use a darker stone over a ground one value lighter, and a low pale `PS1GroundMist`
behind the groups. For statues far from the camera, `PS1Crypt.keeper()` reads better than a
detailed one.
Over a `PS1Backdrop`, `lightning` can light a `PS1Vista` too:
`backdrop.flashed.connect(vista.set_flash)` and `backdrop.bolt_order = 0.9` puts the bolt behind
the landmark. `PS1Sky.glow_bands = 32` removes the ring of a bright horizon glow.

A landmark reads as dark and solid against a paler sky: `cathedral(..., {carved = true, body =
true, rose = 0.7, smoke = 0.5, embers = false})` with `PS1Sky.lift_color`/`lift_direction`
opening the sky behind it, `torn` clouds and a low `band_color`. Seen from a rampart, fill the
valley with `vista.mist_layers(-30, vista.mist_sea(-30, color))` and pass `foot_deg` to
`mountains()` so their skirts do not wall off the mist. If a near wall melts into the landmark,
the two share a value: put a paler bank behind the wall (`fog_bank`, order below 1).

## Creatures, cave-ins and sewers

**PS1Creature** builds low-poly creatures from a body plan (body segments, leg pairs, head,
tail, several bodies in a ring) and bakes their animations into a normal AnimationPlayer:
`idle`, `walk`, `run`, `attack` (lunge/bite), `slam` (rear up and smash), `spin`, `hit`, `die`.
Any enemy AI that plays animations just works. Presets: `rat()`, `crawler()` (pale segmented
body on human arms, wearing a face), `rat_king(n)` (n rats knotted by the tails), `gargoyle()`.

```gdscript
var rat := PS1Creature.rat()
add_child(rat)
rat.animation_player().play("walk")
var bite_hitbox_origin := rat.heads()[0]   # nodes named "Head" / "Jaw"
```

**PS1Collapse** (and the event command *Scene/Collapse*): rocks rain from the ceiling over an
area, land with dust and stay as rubble, while every node in group `ps1_shake` gets
`ps1_shake(strength)`. `await PS1Collapse.spawn(self, pos, 8.0, 3.0).finished`.
`PS1Collapse.tremor(self, pos, 7.0, 2.5)` (or *Scene/Tremor*) only shakes the place and sifts dust
from the ceiling — foreshadow the cave-in before it happens.

**PS1Gothic** also builds sewers and rooms: `sewer()` (channel between walkways, barrel vault,
stone bridges, invisible railings so nobody falls in), `room()` (walls with door gaps and
lintels), `dais()` (a platform with steps all round), `valve_wheel()`, `rock()`, `spindle()`/`limb()` for organic shapes, and `quad_away()`/`quad_toward()`
to get the winding right without thinking about it.

## Gargoyles, archers and puzzles

**PS1Creature** got wings and horns (`wing_span`, `horns`) and three more animations: `perch`
(a statue's pose), `wake` (breaking free of it) and `pounce` (a long leap with the wings open).
Preset: `gargoyle()`.

**PS1Biped** is the same idea for humanoids: rigid low-poly parts on a node rig, animations
baked from keyed poses (a pose says "point the forearm *that way*", in model space, so you
don't fight Euler angles). Preset `archer()`: hood, cloak, quiver and a longbow whose string is
pulled to the cheek; `shoot` emits `released` at the release frame. Animations: `idle`, `walk`,
`walk_back`, `run`, `shoot`, `bash`, `hit`, `die`, `spew`, `claw`, `hang`, `drop`; add your own
with `add_animation()`.

### Sewer grotesques (1.6)

| Preset | What it is | Animations worth knowing |
|---|---|---|
| `PS1Creature.leech()` | legless segmented body, `head_style = "maw"` (round toothed mouth) | `attack` (lunge), `slam` |
| `PS1Biped.drowned()` | bald, bloated, `belly = 1.0` | `spew` (rear back, heave, hold), `claw` |
| `PS1Biped.hanged()` | gaunt, `arm_length = 1.45`, long fingers, sack hood | `hang` (loop), `drop`, `claw` |

`PS1Particles.preset("bile")` is the vomit jet that goes with `spew`; `"splash"` is for anything
breaking a water surface. `PS1Water.glow_color` tints the fake reflection (green for sewers).

**PS1Projectile**: arrows and bolts that fly with gravity, point along the flight and stick in
walls. `PS1Projectile.aim()` solves the arc to reach a target. Damage stays in your game: put
your hitbox on it and call `stop()` when it hits someone.

```gdscript
var a := PS1Projectile.arrow()
get_tree().current_scene.add_child(a)
a.launch(hand.global_position, player.global_position + Vector3(0, 1.1, 0), 28.0)
```

**PS1Sequence** is an ordered-sequence puzzle (bells, levers, braziers): `step("id")` answers
CORRECT / SOLVED / WRONG / DONE, keeps the progress in an event variable (saved with the game)
and sets `solved_variable` when done, so doors can open on it. From events: *Puzzle/Sequence
Step*, with one command list per answer. *Scene/Animate Node* swings a bell, shakes, turns a
statue or slides a wall (`PS1CmdAnimate.animate()` from code).

**PS1Gothic** new pieces: `rampart()` (wall walk on top of a curtain wall, parapets that keep
you from falling, merlons on the outer side, gaps for stairs and balconies), `belfry()`,
`bell()` and `lathe()` (any surface of revolution).

### Planted feet and blade trails (1.11)

When code moves a character (an attack lunge, knockback) while its animation keeps the feet
still, the feet skate. `PS1FootLock` pins them and turns the lunge into steps:

```gdscript
var feet := PS1FootLock.attach(skeleton, self)   # self = the CharacterBody3D (its origin = floor)
feet.enable(state == ATTACK)                     # each frame; fades in/out
```

Creatures with other bone names or more limbs use `attach_limbs` with `[upper, lower, end]`
chains, typically to keep a straight-line walk from skating while the body turns:

```gdscript
var hands := PS1FootLock.attach_limbs(skeleton, [["upper_L", "fore_L", "hand_L"],
		["upper_R", "fore_R", "hand_R"]], self)
hands.stride = 0.45          # only takes a step of its own past this drift
hands.lift_height = 0.015    # the animation raised the end this much: let it go
hands.release_time = 0.14    # ...easing back onto the animation
hands.keep_rotation = true   # long fingers don't sweep the floor
hands.enable(state != ATTACK)
```

`PS1BladeTrail` draws the arc a sword sweeps (edge line, colored body, streaks, sparks):

```gdscript
var trail := PS1BladeTrail.attach(sword_mesh, Vector3(0, 0.1, 0), Vector3(0, 1.0, 0))
trail.start("steel")   # at the swing; "ember", "blood", "arcane" or a Dictionary
trail.stop()           # it fades on its own
```

### The big reveal (1.8)

`PS1Backdrop.citadel()`, `colossus()`, `broken_bridge()` and `foothills()` are far-scenery meshes for the "new
area, look at that" moment; `add_lightning(sky, every, direction, light)` makes sheet
lightning over them (connect `lightning` to play thunder) and `add_birds()` circles crows.
`PS1Sky` got a bigger moon with a halo and a glowing patch of horizon. To show it, fly a camera:

```gdscript
await PS1Shot.fly(self, [
    {pos = Vector3(9, 5, -15), look = cathedral_pos, t = 1.8},
    {pos = Vector3(12, 5.5, -19), look = cathedral_pos, t = 3.6},
], 1.4)
```

Or use a picture: `bd.add_panorama(PS1Backdrop.panorama_texture(img, 1024, 12, Color.GREEN), dir, 120.0)`
— paint (or generate) the far landscape on a flat green sky; it gets the PS1 look and the live
sky shows above it. `bd.fog_panorama(pano, Color(0.24, 0.26, 0.32), 0.8, 0.5)` lets slow fog banks
drift over its lower half. One picture covers ~90–120°; to keep the camera from reaching its
edge, paint the land on both sides and join them first: `PS1Backdrop.stitch([left, img, right])`
(widen `arc` by the same factor as the width).

**PS1Audit.missing_collision(root, area)** lists spots where a wall is visible but has no
collider — run it headless on every level after big edits.

## Rim light (PS1.rim)

A dark character vanishes against a dark hall. `PS1.rim()` adds a backlight on the edges of
every mesh under a node: banded and dithered like the rest of the picture, stronger from above
than from the floor, so it reads as light from the room and not as a cartoon outline. It works
on every PS1 material (cutout and unlit too) and is off until you call it.

```gdscript
PS1.rim(player, Color(0.45, 0.6, 0.95), 0.6)    # cold rim for a crypt
PS1.rim(enemy, Color(0.45, 0.6, 0.95), 0.35)    # weaker on enemies
PS1.rim(player, Color.WHITE, 0.0)               # off
# rim(node, color, strength, width := 0.6, steps := 3)
```

It is an instance uniform: materials are not duplicated, material swaps (tints, ash) keep it,
`PS1.flash()` is independent, and meshes attached later (weapon, shield, crown) are lit too.
Pick the color of the area's ambient light; around 0.3 to 0.7 strength stays subtle.

## Hoards and dens (PS1Hoard)

A mountain of lost things for a lair, an attic or a collapsed storeroom. It is a `PS1Crypt`, so
vaults, columns and candles share the same builder.

```gdscript
var g := PS1Hoard.new()
# base = floor point against the wall; width, height, depth; seed; arched gap (width, height)
var wicks := g.hoard(Vector3(0, 0, -12), 20.0, 8.0, 4.0, 7, 4.4, 5.6)
g.surface("stone")
g.broken_shaft(Vector3(0, 9, -4), 2.0, 3.0)          # "glow" = the sky up there
g.rat_hole(Vector3(-10, 0, -4), Vector3.RIGHT)       # "dark" = the hole
g.hanging(Vector3(2, 8, -6), 3.0, 0.09, 5)           # a tail ("tail" surface)
add_child(g.build(materials))                        # wood brass iron bone wax canvas leather heap
```

`item_scale` makes the things bigger and fewer, `candle_rate` sets how many get candles.
`hoard()` returns the candle wick positions: put flames and lights on the few you want lit. The
slope collides only where it stands above the knee; the gap stays free. Single things:
`lost_chair()`, `lost_portrait()`, `lost_bell()`, `spoon()`, `shoe()`, `long_bone()`, `skull()`, `crate()`.

## Crypts (PS1Crypt)

`PS1Crypt` is a `PS1Gothic` with the pieces of an underground tomb hall, so one builder mixes
both. Every piece faces +Z at `rot_y` 0; solid ones collide as one or two simple shapes.

```gdscript
var g := PS1Crypt.new()
var hole := Rect2(2.0, -8.0, 1.6, 1.6)
g.floor_slab(Vector3(0, 0, -14), Vector2(12, 28), [hole])
g.floor_grate(Vector3(2.8, 0, -7.2), Vector2(1.6, 1.6))       # flush, walkable, bones below
g.worn_column(Vector3(-4.3, 0, -7), 0.4, 5.2)
g.ribbed_vault(Vector3(0, 0, -10.5), Vector2(8.6, 7), 5.2, 2.6, Vector2(2.2, 2.2))
g.skylight(Vector3(0, 7.8, -10.5), Vector2(2.2, 2.2))
g.effigy_slab(Vector3(-5, 0, -10), PI / 2.0, 1, "cracked")   # or "whole", "fallen"
g.burial_niche(Vector3(-6, 0, -10), 2.2, 3.0, 0.8, PI / 2.0)
g.roots(Vector3(-6, 7, -12), Vector3.RIGHT, 4.0)
g.ash_drift(Vector3(-6, 0, -14), 3.0, 0.9, 0.35, PI / 2.0)
g.pointed_door(Vector3(0, 0, -27.8), 3.2, 2.8)
add_child(g.build({stone = stone, rib = rib, effigy = effigy, shroud = shroud, dark = dark,
    shade = shade, bone = bone, iron = iron, bark = bark, ash = ash, door = door, groove = groove,
    glow = glow, wax = wax}))

var beam := PS1LightShaft.new()          # visible beam + motes; add your own light
beam.position = Vector3(0, 7.8, -10.5)
beam.to = Vector3(0, -7.5, -5)
add_child(beam)
```

Other pieces: `sarcophagus()` (lid pushed aside), `shrouded_body()`, `faceless_figure()` (the
relief alone, ~130 triangles), `ash_ring()`, `candle_cluster()` / `candle_bracket()` (they
return the flame positions), `bones()`. Textures: `PS1Textures.crypt_stone()`, `crypt_floor()`,
`carved_stone()`, `shroud()`, `root_bark()`, `grave_ash()`, `bone()`, `door_wood()`,
`rusty_iron()`, `wax()` — painted in a few value bands so they read at PS1 resolution.

### Whole levels from a grid (PS1CryptMap + PS1CryptKit)

`PS1CryptMap` turns a floor plan (cells and edges) into the architecture; `PS1CryptKit` brings the
materials, flames and lights. Both go under a `PS1BakedLevel`:

```gdscript
var kit := PS1CryptKit.new()
level.add_child(kit)
var map := PS1CryptMap.new()
map.add_cells(cells)                          # Array[Vector2i], 2 m each
map.add_edge(Vector2i(0, 0), 3, "arch")       # 0 = -Z, 1 = +X, 2 = +Z, 3 = -X
map.add_room(Rect2i(1, 0, 3, 3), 3.6, 1.8)    # tall rib vault; the rest are barrel corridors
map.close_open_edges()
for part in [["floor", map.build_floor], ["stone", map.build_walls], ["vault", map.build_vaults]]:
    var g := kit.piece(part[0])
    part[1].call(g)
    kit.add(g, part[0], part[0] != "vault")
kit.add_child(map.ceiling_body())             # keeps a spring-arm camera indoors
kit.torch(Vector3(2, 2.2, -0.35), Vector3(0, 0, 1))
level.lights = kit.lights
level.soot_points = kit.soot
```

`map.wall_list()` returns every wall face with its position and inward direction, for steles
(`PS1Crypt.rune_stele()`), effigies, roots or your own props. Big levels: build in blocks with the
`filter` argument so each mesh only gets the lights that reach it.

The `PS1BakedLevel` options `mottle`, `damp_height`/`damp_tint` and `soot_points` paint patches,
rising damp and flame stains into the bake.

### Giving each wing its own face (PS1CryptDecor, PS1Pool)

`kit.piece()` returns a `PS1CryptDecor` (a `PS1Crypt`), so the same builder also draws what tells
one corridor from the next. Nothing here collides; place it against the faces that
`map.wall_list()` gives you.

```gdscript
var g := kit.piece("stone", 2.0)
g.rubble(wall.pos, wall.rot_y, 1.7, 0.45, 0.7, 3)        # collapse
g.skull_wall(wall.pos, wall.rot_y, 1.6, 1.8)              # ossuary
g.root_arch(Vector3(-0.8, 2.4, 0), Vector3(0.8, 2.6, 0))  # roots; see also roots(), fungi()
g.surface("soot")
g.stain(wall.pos + Vector3.UP * 1.3, wall.out, Vector2(1.2, 2.5))   # burnt
kit.add(g, "Wing", false, {stone = my_darker_stone})      # per piece material overrides

var water := PS1Pool.new()                                # flooded: mirrors the flames
water.areas = [Rect2(-1, -8, 2, 8)]
water.points = PackedVector3Array([Vector3(0.8, 0.5, -6)])
add_child(water)
```

Also: `ceiling_breach()`, `block()`, `skull()`, `skull_heap()`, `embers()`, `litter()` (worn
floor you can fight on), `reliquary()` / `reliquary_lid()` (a chest; hang the lid on a hinge
node) and `memorial()`.

Once everything is placed, `kit.merge()` (before the bake; pass the pieces that move in `keep`)
and `kit.cull_far()` keep the draw calls and the per frame cost of a big level low.

## Interiors: halls, libraries, throne rooms (1.15)

`PS1Gothic` builds furniture and vertical interiors with the same box-projected, vertex-lit
geometry as the architecture. Furniture faces -Z at `rot_y` 0 (a chair's back and a bookcase's
wall side are on +Z).

```gdscript
var g := PS1Gothic.new()
g.surface("wood")
g.table(Vector3(0, 0, -20), 26.0)                      # long banquet table, the top collides
g.chair(Vector3(1.2, 0, -20), PI / 2)                  # facing the table
g.throne(Vector3(0, 1, -40), PI, 1.3)                  # on a two-step plinth
g.bookcase(Vector3(-8.7, 0, -30), 3.2, 6.0, 0.5, -PI / 2)   # rows of books on surface "books"
var start := PS1Gothic.spiral_start_for(27, Vector3.LEFT)  # step 27 points west
g.spiral_stair(Vector3(0, 0, -60), 14.0, 3.0, 0.6, 0.25, 16, start, 1.0, PackedInt32Array([0, 1, 26, 27, 28]))
g.gallery(Vector3(-7, 7, -60), 22.0, 3.5, 0.0, false, 1.0, 0.4, [Vector2(-1.4, 1.4)])  # railing gap for a bridge
var candles := g.chandelier(Vector3(0, 7, -30))         # returns the candle tips
add_child(g.build({wood = wood_mat, books = PS1.material(PS1Textures.book_spines()), iron = iron_mat}))
```

Also `candelabrum()` and `portrait()` (a frame; put the painting in front as a QuadMesh), and the
textures `PS1Textures.book_spines(seed, faded)` and `PS1Textures.ash()`.

**PS1Crumble**: things turning to dust. Every PS1 material has a `ps1_crumble` instance uniform;
`PS1Crumble.crumble(node, seconds)` sweeps it down so the meshes dissolve from the top in dither
steps, ash puffs off the edge, collisions switch off and a small heap of ash stays.
`PS1Crumble.reform_node(node, seconds)` runs it backwards (a body building up from the floor: a
teleport's arrival, a floor tile coming back).

**PS1Lift**: a platform that carries whoever stands on it (AnimatableBody3D). Drive it with a
PS1Events variable (an event's *Set Variable* sends it to that stop; a reload puts it there) or
with `go(i)` / `toggle()`.

```gdscript
var lift := PS1Lift.new()
lift.stops = PackedVector3Array([Vector3(0, 14, 0), Vector3.ZERO])   # starts at the top
lift.variable = "archive_lift"
lift.build_platform(Vector3(3, 0.3, 3), wood_mat)
add_child(lift)
```

## Regions: one big interconnected area (1.16)

A Dark Souls area is many places joined by gates, keys, boss doors and shortcuts. **PS1Region**
is that map as data, and `check()` walks every way the player can play it (each place × each set
of variables obtained) to prove there is no softlock: from every situation the goal can still be
reached. It also lists areas nobody can reach, variables nothing needs (a boss door you forgot to
lock behind its boss), requirements nothing gives, and shortcuts that save nothing.

```gdscript
var r := PS1Region.new()
r.goal = "king_dead"
r.area("yard", true)                                   # true = bonfire
r.link("yard", "crypt")
r.link("crypt", "boss", "runes", false, "rune door")   # needs variable "runes"
r.link("boss", "sewer", "boss_dead", true, "cave-in")  # one way
r.give("crypt", "runes")                               # obtainable there
r.give("boss", "boss_dead")
var report := r.check("yard")
print(r.describe(report))   # REGION OK / softlock: in sewer with [...]
print(r.to_dot())           # Graphviz picture of the region
r.can_finish("sewer", {runes = true, boss_dead = true})   # check one save file
```

Keep the map next to your levels and run it in CI or a tool scene whenever you add a key or a
shortcut.

## Cloaks and capes (1.17)

**PS1Cloak** hangs a small Verlet cloth from a rigged character: the top edge is pinned between
two bones (the shoulders), gravity and air drag pull the rest, and spheres on bones (spine, hips,
legs) keep it out of the body. It trails behind lunges and turns, swings back on its own, and
needs no keyframes or physics bodies. Sizes are world metres, so imported rigs with odd bone
scales (Mixamo) work as-is.

```gdscript
var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
var cape := PS1Cloak.attach(sk, "mixamorig_LeftArm", "mixamorig_RightArm", 2.0, {
    spread = 1.15, flare = 1.45, back = 0.25,
    material = PS1.make(PS1Textures.cloak(Color(0.3, 0.06, 0.1)), {mode = "cutout"}),
    colliders = {mixamorig_Spine2 = 0.3, mixamorig_Hips = 0.3,
                 mixamorig_LeftUpLeg = 0.18, mixamorig_RightUpLeg = 0.18}})
```

`damping` calms the swing (measured in the character's frame, so it doesn't drag the hem back
while walking); `drag` is the air resistance that streams it back with speed; `wind`/`wind_dir`
add gusts. `PS1Textures.cloak(cloth, trim, seed, wear)` paints folds, a trim band and a
moth-eaten hem for the cutout shader. Teleports are detected and the cloth resets.

## Navigation, inventory and combat effects

**Navigation for code-built levels.** Levels made with PS1Gothic / the level painter don't ship a
navmesh, so `PS1Navigation` bakes one at runtime from the static colliders and steers bodies
around walls (straight line when the way is clear, navmesh path when it isn't, with a stuck
detector that falls back to the path):

```gdscript
PS1Navigation.bake(level_root)                     # once, after building the level
var dir := PS1Navigation.steer(self, player.global_position)   # every frame, in an enemy
PS1Navigation.can_see(self, eyes, target, 1)       # line of sight against the level
```

Wide bodies (bloated, big beasts) get their own wider navmesh automatically (`wide_radius`), so
they don't graze pillars; the clear-way test sweeps the body's real width (`body_radius()`).

**Steps.** `PS1Step.climb(body, visual)` before `move_and_slide()` and
`PS1Step.smooth(body, visual, dt)` after it: the body climbs low ledges (up to
`PS1Step.max_height`) and the model glides up instead of popping.

Tune the static `agent_radius` (default 0.32 so 1.2 m arches stay open), `agent_height`,
`max_climb`, `max_slope` and `cell` before baking; `PS1Navigation.enabled = false` turns it off
for A/B tests. `rebake(region)` refreshes it after doors open or walls fall.

**Inventory and equipment.** `PS1Item` (a Resource: id, name, description, kind, slot, icon,
stackable, `stats` dictionary, optional model) and `PS1Inventory` (counts + equipped slots,
`changed` / `equipped` / `unequipped` signals, `to_dict()` / `from_dict()` for saves).
`PS1InventoryMenu` browses it in the same style as the other menus — push it as a pause-menu
page or open it on its own layer:

```gdscript
var inv := PS1Inventory.new()
inv.register(PS1Item.make("short_sword", "Short Sword", PS1Item.Kind.WEAPON, {stats = {damage = 1.0}}))
inv.register(PS1Item.make("oak_shield", "Oak Shield", PS1Item.Kind.SHIELD, {stats = {block_cost = 0.6}}))
inv.add("short_sword"); inv.equip("short_sword")
var mult: float = inv.stat("weapon", "damage", 1.0)
pause_menu.push(PS1InventoryMenu.create(inv))
```

**Combat effects.** `PS1FX.sweep()` draws a glowing arc on the ground that runs around a point
(sword sweeps, a 360° spin attack, area telegraphs); `PS1FX.aura(mesh)` adds a `PS1Aura` shell
around a mesh — set `level` 0..1 for a charging weapon (glow → sparks → light on the
surroundings with `light_energy`). Both are additive, 5-bit and dithered like the rest.
`PS1Gothic.heater_shield()` builds a small heater shield (surfaces `wood`, `rim`, `boss`).

**Parry, riposte, backstab.** `PS1Parry` holds the rules and leaves animation and damage to your game:

```gdscript
var parry := PS1Parry.new()          # startup / active / recovery (s) and arc (degrees) are tunable
parry.begin()                        # button pressed
parry.tick(delta)                    # every physics frame
if parry.catches(self, enemy):       # inside your "I was hit" function
    parry.succeed()
    PS1Parry.open(enemy, 1.8)        # exposed for a while
# attack pressed:
var victim := PS1Parry.find_open(self, "enemies", 2.2)
if victim and PS1Parry.consume(victim):
    critical_hit(victim)
elif PS1Parry.is_behind(self, some_enemy):
    backstab(some_enemy)
```

## Mist, shockwaves and footwork

```gdscript
var fog := PS1Mist.new()                 # fog wall / fog bank
fog.size = Vector3(4, 4, 0.7)            # width, height, depth of the layers
add_child(fog)

# boss slam: a dust ring rolls out and hurts whoever is on the ground when it passes
var w := PS1Shockwave.spawn(get_tree().current_scene, impact_pos, 8.0, 0.85, "player")
w.reached.connect(func(b): if b.is_on_floor(): b.take_hit(25))

# a hand-made slash that only animates the torso: graft a real step under it
var legs := PS1Anim.lower_body(skeleton)
PS1Anim.graft(ap.get_animation("slash"), ap.get_animation("mixamo_step_slash"), legs,
	[Vector2(0.0, 0.05), Vector2(0.35, 0.40), Vector2(0.87, 1.05)],   # (slash time, source time)
	1.0, 30.0, "Hips", {"Hips": 0.3}, 0.08, 0.25)                    # keep most of the hip turn; fade in/out
```

## On-defeated events & drops

A page with trigger **On signal** runs when a node emits a signal: by default the event's
**parent**. Select a monster and press **+ Event** (3D toolbar): if it has a death signal
(`died`, `defeated`, `on_death`, ...) you get an `OnDefeated` event ready, RPG Maker style. Fill
its command list with anything: drops, text, variables, conditions...

| Command | Use |
|---|---|
| *Scene/Spawn Scene (drop)* | instance a scene where the monster fell (or at the event / player / a node), with count, scatter and a loot bounce |
| *Flow/Random Chance* | run the nested commands with N% probability (drop rates), optional *Else* |
| *Scene/Node: Move to source* | move an existing node (e.g. a key that must persist) to where the monster fell |
| *Show Text* | now expands `{variable}` / `{$local}`: "Runes: {runes}/3" |

The page runs on every emission; use page conditions / variables for "only once". A drop is
usually a small `PS1Event` scene itself ("Touch" -> give item -> *Node: Delete* this event).
![on defeated](docs/on_defeated.png)

Tip: if your monsters are spawned at runtime, give the spawner a signal that forwards the
monster's death and put the event under the spawner (it survives respawns).

## Loading screen

```gdscript
await PS1Loader.change_scene("res://levels/crypt.tscn")
```

Loads on a thread behind a PS1 "NOW LOADING" screen (spinning gem, progress bar, tips) and only
fades out when the new scene is really ready: every `PS1BakedLevel` has baked (runtime bakes of
generated maps now yield every ~30 ms, so the screen never freezes) and the group `ps1_loading`
is empty (add your own waits). Customize `PS1Loader.title`, `tips`, colors, `background`,
`min_time`, or set `screen_scene` to your own screen. `PS1Loader.run_job(callable)` shows it
for any long job; `PS1Loader.is_loading` lets the game freeze input meanwhile.
Demo: `demo/loader_demo.tscn`.

## Procedural levels

Select a `PS1GridLevel`, press **Generate...** in the *PS1 Pieces* panel, pick a style and a
size, and watch the live map preview; **Generate** builds it from pieces (one undo step). The
result is an ordinary painted level: keep editing it by hand, then bake.

| Style | What you get |
|---|---|
| Dungeon | rooms joined by straight corridors (A* with turn cost), doorways, pillars, braziers |
| Catacombs | many small chambers, narrow corridors, burial niches with coffins |
| Caves | cellular-automata caverns, rock columns |
| Maze | thin-wall maze with a few open halls; *braid* turns dead ends into loops |
| Ruins | open ground, roofless broken buildings, colonnades |

Every map is fully connected (checked on 180 maps in the tests), has a **start** at one end and
an **end** at the far end, and enemy **spawns** away from the start. Pieces come from a
`PS1GenTheme` (`gen_theme` on the level; empty = starter pieces). Markers for start / end / enemies
can be your own scenes (a bonfire, a boss, enemies), otherwise `Marker3D`s in the groups
`ps1_gen_start`, `ps1_gen_end`, `ps1_gen_spawn`.

From code (e.g. a new map on every visit):

```gdscript
var map := PS1LevelGen.generate({style = PS1LevelGen.Style.CATACOMBS, seed = 7, width = 28, depth = 28})
map.build($Level, preload("res://my_theme.tres"))   # before $Level enters the tree -> it bakes
$Player.position = $Level.cell_to_local(Vector3i(map.start.x, 0, map.start.y))
```

Same seed = same map. Runtime baking of a 32x32 map takes a few seconds (set `shadows = false`
on the level to halve it). Demo: `demo/procgen_demo.tscn` (1-5 style, R new seed, Tab overview).

![procgen](docs/procgen.png)

## Vertex paint

Cheap PS1 lighting detail, stored in vertex colors: **ambient occlusion** (raycast, darkens corners
and floor/wall joints), **height gradient** (darker floors, like pooled darkness) and **grime**.
Baking multiplies its light by the paint, so they combine.

* **Levels:** set the *Vertex paint* options on `PS1BakedLevel` / `PS1GridLevel`
  (`ao_strength`, `gradient_bottom`, `grime`...). They're applied when baking and stored in the
  bake cache, so the scene file doesn't grow and instanced pieces work.
* **Single meshes:** 3D toolbar > **PS1 Paint** on the selection (undoable), or from code:

```gdscript
await PS1VertexPaint.ambient_occlusion($Ruins, 1.2, 0.6)
PS1VertexPaint.gradient($Ruins, Color(0.4, 0.38, 0.45), Color.WHITE, 0.0, 2.5)
PS1VertexPaint.grime($Ruins, 0.2)
```

## Particles

`PS1Particles`: a small CPU particle system drawn with one MultiMesh, made to look like the era:
big pixels, 15-bit color, colors that **step** through the gradient, choppy updates
(`update_fps`), vertices snapped to the PS1 grid, **additive** (fire, glows — the PS1 "B+F" mode) or
**dithered** blending (smoke, mist). Built-in 8x8 sprite sheets (dot, spark, ember, puff) are made
in code.

![particles](docs/particles.png)

```gdscript
add_child(PS1Particles.preset("embers"))          # continuous
PS1Particles.spawn(self, "sparks", hit_position)  # one-shot, frees itself
```
Presets: `embers`, `smoke`, `mist`, `dust`, `soul`, `sparks`, `ash`, `motes`, `burst`, `blood`,
`fog_puff`. Every property is exported, so you can tune them in the Inspector (they preview in the
editor) or start from a preset in code.

## Audio

`PS1Audio`: buses **Music** and **SFX** (short hardware-like reverb, top end cut like the SPU),
one-shots with random pitch and a per-sound voice limit, looping 3D sounds and music with crossfade.

```gdscript
PS1Audio.sound_dir = "res://sfx"
PS1Audio.play("sword", global_position)   # sword.wav or a random sword_1.wav, sword_2.wav...
PS1Audio.loop("fire_crackle", $Bonfire)
PS1Audio.music(load("res://music/boss.ogg"), 1.5)
PS1Audio.set_reverb(0.85, 0.3)            # crypts
```
`PS1DialogBox.blip_sound / move_sound / confirm_sound` give the text box its typewriter blips.

## Events (RPG Maker style)

`PS1Event` is a node with **pages**; each page has a condition (`variable OP value`), a trigger
(**Interact**, **Touch**, **Autorun**, None), an optional graphic (a child shown only on that page)
and a **command list**. Select the node and edit it in the **PS1 Events** bottom panel:

![events](docs/events.png)

| Built-in commands | |
|---|---|
| Message | Show Text (speaker + typewriter box), Show Choices (one branch per option, cancel option) |
| Flow | Conditional Branch (then / else), Wait, Exit Event, Comment |
| Variables | Control Variable (= / += / -=). Switches are variables at 0/1. `$name` = local to the event ("self switch") |
| Scene | Show / hide / delete a node, enable / disable its collisions |
| Audio / Advanced | Play Sound, Call Method (any node, awaited if it's a coroutine) |

* The **active page is the last one whose condition holds** (chest: page 1 "give item, `$open = 1`",
  page 2 "if `$open == 1`", no trigger, graphic = open chest).
* **Your own commands**: extend `PS1Command` with a `class_name`, export some properties, implement
  `run(ctx)` (may `await`), `describe()` and `menu_name()` ("Category/Name"). They appear in
  *Add command* automatically.
* Nested blocks (If/Choices) show as an indented tree; select a row to edit it in the Inspector,
  double-click a `◆` row to insert there. Add/delete/move/duplicate and page edits are undoable.
* Game hookup (a few lines): put the player in group `player`; when the interact button is pressed
  near a node of group `ps1_interactable` whose `can_interact(player)` is true, call
  `interact(player)` (`prompt_text()` gives the prompt); freeze the player on
  `PS1Events.signals().event_started / event_finished`; add your input actions to
  `PS1DialogBox.accept_actions` (and cancel/up/down). Variables live in `PS1Events.vars` (save it).
  Add enemies to group `PS1Events.FREEZE_GROUP`: they stop while an event runs, so nobody hits a
  player frozen by a cutscene.

## Level painter

Build levels by painting pieces on a grid, like RPG Maker, inside the normal Godot editor.

![painter](docs/painter.png)

1. Add a **`PS1GridLevel`** node to your scene (it is a `PS1BakedLevel`, so the lighting of
   everything you paint is pre-baked) and select it: the **PS1 Pieces** panel opens at the bottom.
2. Pick a piece and paint in the 3D viewport:

| Input | Action |
|---|---|
| LMB / drag | paint (a drag paints every cell it crosses) |
| Shift+LMB | erase pieces of the same kind (floor, wall, light...) |
| Ctrl+Shift+LMB | erase everything in the cell |
| R / Shift+R | rotate the piece |
| PgUp / PgDn | change layer (floor height, `layer_height`) |
| Esc | stop painting (back to normal selection) |
| RMB / MMB | camera, as usual |

* **Walls, doors and wall torches snap to the cell edge nearest the mouse**: no rotating needed.
* **Auto walls**: set `auto_wall` (and optionally `auto_ceiling`) on the `PS1GridLevel`, then just
  paint floors: every floor -> empty edge gets a wall, erasing floor removes the walls left inside
  (and the torches hanging on them). Doors/arches you placed by hand are never touched. From code:
  `level.update_auto(cells)` / `level.rebuild_auto()`.
* One undo step per stroke. **Hide ceilings** shows inside rooms while you edit (ceilings are never
  saved hidden). **Test here** saves and runs the scene with the player at the hovered cell: call
  `PS1.take_test_spawn(scene_file_path)` where your game spawns the player.
* **Pieces are plain scenes** in the palette folders (`palette_dirs`; sub-folders = categories;
  thumbnails are rendered automatically, also for scenes made from code). The root's metadata says
  where a piece sits: `ps1_slot` (`"floor"`, `"wall"`, `"ceiling"`, `"light"`, `"prop"`...: one piece
  per slot per cell, painting replaces) and `ps1_edge = true` for edge pieces. Gameplay pieces work
  the same way: an `@tool` script that shows a preview in the editor and spawns the real thing
  (enemy, checkpoint, door) at runtime.
* A **starter kit** ships in `addons/ps1_godot/starter_pieces/` (floor, wall, door, pillar,
  ceiling, stairs, iron fence, block, coffin, wall torch, brazier; cell 2 m, walls 4 m). Rebuild or
  use it as a template: `addons/ps1_godot/tools/make_starter_pieces.gd`.
* Levels can be painted **from code** too (procedural layouts, blocking out from a sketch):

```gdscript
var lvl := $Level as PS1GridLevel
lvl.place(load("res://pieces/wall.tscn"), Vector3i(3, 0, -2), 1)    # cell, quarter turns
lvl.erase(Vector3i(3, 0, -2), "wall:1")
lvl.paint_ascii(PackedStringArray(["#..#", "...."]), {"#": [pillar], ".": [floor]})
```

![grid level](docs/grid_level.png)
*`demo/grid_level_demo.tscn` running: painted with the starter kit, lighting baked.*

## Tips for authentic results

- **Subdivide large surfaces.** Lighting is per-vertex, so a big floor quad won't catch a torch's light, and affine warping gets extreme on big polygons. PS1 games tessellated floors and walls for exactly this reason.
- **Small textures:** 64x64 or 128x128, ideally hand-painted with a limited palette.
- **Keep characters around 500-2000 triangles** and model at real scale (1 Blender unit = 1 m, apply scale before exporting).
- **Use fog** to hide the far plane; it's half of the atmosphere.

## Demo

Open this folder in Godot and press F5. `TAB` toggles a free camera (WASD, Q/E, mouse),
**F6** switches realtime / baked lighting, **F7** toggles 16-color texture palettes,
**F8** cycles screen palettes taken from the current frame (24 / 12 colors), **F9** toggles the
composite video filter.

## Tests

```
godot --headless --path . res://tests/test_toolkit.tscn     # bake, palette, LOD, converter
godot --path . res://tests/lod_visual.tscn                   # visual LOD check
godot -e --path . -- --ps1-painter-selftest=res://demo/grid_level_demo.tscn   # painter in the real editor
godot --headless --path . res://tests/baked_level_test.tscn -- --ps1-bake-only --ps1-bake-force
```

## Versioning

PS1 Maker follows [semantic versioning](https://semver.org) from 1.0.0 on: minor versions add
features, patch versions fix bugs, and anything that breaks existing projects waits for 2.0.
(The addon folder stays `addons/ps1_godot/` and the repository `ps1-godot` from the
pre-1.0 days, so older projects keep working.)

## Roadmap

- [x] Core look: jitter, affine, vertex lighting, low-res, dithering
- [x] Material converter + import script
- [x] Per-instance hit flash
- [x] Texture palettes (k-means CLUT) + per-channel levels
- [x] Cutout (alpha-test) and screen-door (dithered) transparency
- [x] Draw distance + LOD with dithered cross-fades
- [x] Baked vertex lighting with raycast shadows
- [x] Bake cache (bake once, load instantly)
- [x] Screen palette (fixed or taken from the current frame)
- [x] Sky dome and water
- [x] One-click bake from the editor toolbar (`PS1BakedLevel`)
- [x] Composite video filter
- [x] Sprites / billboards with sprite-sheet animation
- [x] Native-resolution CRT pass (scanlines, mask, curvature)
- [x] Vertex-color painting helpers (fake AO, gradients, grime)
- [x] Level painter (`PS1GridLevel`) with starter pieces
- [x] Auto walls / ceilings: paint floors, walls follow
- [x] Asset Library package
- [x] Particles, audio, RPG Maker-style events
- [x] Procedural levels, loading screen, settings and pause menus, translations
- [x] Navigation, step climbing, inventory, projectiles, blade trails, foot lock
- [x] Procedural creatures and bipeds, cloth capes
- [x] Region checker (softlocks, unreachable areas) and collision audit
- [x] Gothic architecture, interiors, vaulted crypts from a grid plan
- [x] Painted vistas, dark water, light shafts, hoards, rim light

Next, as the game needs them:

- [x] Parry, riposte and backstab rules
- [ ] Weapon types with their own rhythm (light / heavy)
- [ ] Basic spells

## Alternatives

A few other Godot 4 plugins reproduce the PS1 look (vertex jitter, affine texture mapping,
dithering): [PS1 / PSX Visuals](https://godotengine.org/asset-library/asset/4557),
[PSX Look Free](https://godotengine.org/asset-library/asset/5493) and
[PS1 / PSX Visuals - GD4 Port](https://godotengine.org/asset-library/asset/4687) are good,
shader-focused options if all you need is the look. PS1 Maker covers the same rendering quirks
plus the production side — a grid level painter, procedural dungeons, RPG Maker-style events,
baked lighting, settings/pause menus and translations — because it was built to ship a whole game,
not just a shader.

"PlayStation" and "PS1" are trademarks of Sony Interactive Entertainment Inc. This project is an
independent, fan-made toolkit and is not affiliated with or endorsed by Sony.

## License

MIT - see [LICENSE](LICENSE). Use it in anything, commercial or not.
