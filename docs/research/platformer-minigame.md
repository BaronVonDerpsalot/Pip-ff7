# Research: a brief NSMB-style 2.5D platformer minigame

Asked 2026-12-18: has anyone done this in Godot, what free assets exist, and could community-made maps be a thing. Research only, nothing built. Not a decision and not scope (`docs/BRIEF.md`); building it needs the user's yes, a board card in Later: Minigames, and a DECISIONS line.

"Verified" below means I read the linked page this session. "Unverified" means a search title or my own knowledge only.

## 1. Has it been done in Godot 4, and how

Yes, the pattern is common and simple. Two ways to build it:

- **Real 3D scene, gameplay locked to a plane (recommended for Pip).** A `CharacterBody3D` whose Z velocity and position are pinned to 0, a `Camera3D` (orthographic or a narrow perspective) following on X/Y, and level blocks in 3D. Pip's real rigged model just plays inside it. Standard recipe: [Godot 3D Sidescroller Mechanics](https://mcpmarket.com/tools/skills/godot-3d-sidescroller-mechanics) (title only, unverified), [GDQuest 3D character controller](https://gdquest.com/library/character_movement_3d_platformer) (unverified), [Camera and Control 1: 2D motion in 3D spaces](https://dktr0.github.io/game-design-course/camera-control-1/index.html) (unverified). Kenney's [Starter Kit 3D Platformer](https://store.godotengine.org/asset/kenney/starter-kit-3d-platformer/) is a working Godot 4 `CharacterBody3D` platformer (verified: code MIT, sprites, models and sounds CC0, min Godot 4.6, double jump, coins, falling platforms, gamepad, rotatable camera). It is not a side view out of the box, but locking the camera and Z is a small change (unverified how small).
- **2D logic with 3D nodes as maths (Godot's own "2.5D Game Demo").** [Asset library 2783](https://godotengine.org/asset-library/asset/2783) (verified: MIT, Godot 4.2, Compatibility renderer): `Node25D` wraps a 3D body used only for maths and shows a 2D sprite. Camera and sprites are 2D. Good for sprite games, wrong for Pip, who is a 3D rig.
- **Plain 2D (CharacterBody2D + TileMap) with Pip as pre-rendered sprites.** Works and is the most web-friendly, but throws away the rig and means baking sprite sheets from Blender. Only worth it if 3D perf on phones is a problem.

Open-source Mario-likes in Godot for reference: [Super Mario Solar Engine](https://www.github.com/Charpurrr/SuperMarioSolarEngine) (verified: MIT, 2D, active, includes a basic level editor meant as a starting point, no sharing). Good for copying the feel of the movement (run, jump height, coyote time, momentum); we would not adopt the engine.

Known gotcha: pixel-art sprites in a 3D world jitter ([forum thread, Godot 4.7.2](https://forum.godotengine.org/t/pixel-art-sprite-jitters-while-moving-in-a-2d-gameplay-in-a-3d-world-2-5d-setup-godot-4-7/145750), verified, no fix confirmed). Not an issue for Pip, who is a smooth 3D model.

## 2. Free assets and licences

| Pack | Licence | What | Status |
|---|---|---|---|
| [Kenney Platformer Kit](https://kenney.nl/assets/platformer-kit) | CC0 | 3D, 150 files, animated characters since v4.0 | verified (contents not itemised on page) |
| [Kenney Starter Kit 3D Platformer](https://store.godotengine.org/asset/kenney/starter-kit-3d-platformer/) | MIT code, CC0 art | Godot project with controller, coins, platforms | verified |
| [Quaternius Ultimate Platformer Pack](https://quaternius.itch.io/ultimate-platformer-pack) | CC0 | 100+ models: modular platforms, 4 animated enemies, powerups, hazards, clouds, rocks, trees; FBX, OBJ, glTF, Blend; 17 MB; name-your-price | verified |
| [Quaternius Platformer Pack](https://quaternius.itch.io/platformer-pack) | CC0 (unverified) | Smaller sibling | title only |

CC0 means no attribution needed and no licence headache, which suits a game Christine plays. The art style (clean low-poly) will not match the Ghibli-painted screens, so a platformer level would look like a different game. Cheap fixes: the toon/cel look already built for the creature kit (`scenes/creature_lineup_cel.tscn`), recoloured to the marsh palette, or Meshy-made block kits in the Pip 1 style (costs credits, ask first). Not tested.

## 3. Community-made maps

What exists:
- **Level editors in Godot:** [Prince of Parkour](https://forum.godotengine.org/t/prince-of-parkour-a-2d-parkour-platformer-with-a-built-in-level-editor-godot-4-7-c/148005) (verified: Godot 4.7 C#, built-in editor, a level is a plain text file; sharing only planned via Steam Workshop; licence and web build not stated). Many small editor tools on [itch.io's level-editor tag](https://itch.io/tools/tag-godot/tag-level-editor) and [godot-2D-level-editor](https://github.com/jaimefuertes/godot-2D-level-editor) (titles only, unverified). I found no open-source, Godot 4, web-friendly "Mario Maker with sharing" to adopt.
- **Sharing hubs:** the [Godot forum thread on a Mario-Maker-style hub](https://forum.godotengine.org/t/how-to-make-a-hub-for-community-creations-like-mario-maker/107827) (verified) gives no stack. Its useful points: split it into edit, save/load locally, upload/download, and browse; and open uploads mean moderation work.

Realistic options, cheapest first:
1. **Levels as data files, no in-game editor.** One JSON (or `.tres`) per level: grid of tile ids plus entity list. The user or anyone he trusts writes maps in a text editor or a tiny web grid painter. Sharing = paste the JSON. Ships in the web build as-is. This is the version I'd start with.
2. **Level code strings.** Compress the JSON and base64 it (`Marshalls`, `Compression`), so a level is one short string players paste into a box. Works on the web build with no server. Needs a clipboard bridge on web (`JavaScriptBridge`, unverified for 4.7; test early).
3. **In-game editor** (palette, place, "Try" button as in Prince of Parkour). Same file format as option 1. Real work: roughly doubles the project, and wants touch controls for phone.
4. **Online gallery** (upload, browse, rate). Needs a backend (the project already has a Supabase connector available in claude.ai; whether it is right here is unconfirmed), accounts or anonymous upload, and moderation. Far beyond "brief". Not recommended unless the game goes public.

Decide the level format first: if it is one JSON schema, options 1 to 4 are upgrades of each other, not rewrites.

## 4. Recommended minimal approach for Pip

- **Scene:** `scenes/minigames/pip_platformer.tscn`, 3D, standalone like the band minigame (reached from the debug menu or F6; never gates the slice, per the 2026-12-10 DECISIONS line for minigames).
- **Player:** `CharacterBody3D` with Z locked, driving Pip's existing rig. Run and creep loops already exist (PR 119, M7). **Jump, fall and land clips probably do not exist yet** (not checked in `docs/recipes/pip-rig.md`, which does not list actions; confirm against the rig). Adding them is rig work, which the repo marks high-stakes and needs the user's yes; the fallback is a squash-and-stretch jump on the run pose, with no rig change.
- **Input:** the existing actions only. Jump needs a new input action, which per CLAUDE.md is added in the editor or with `update_project_setting`, never by hand. Phone controls already have a stick and Talk/Fart/Run buttons (`delivery.md`); a Jump button means touching `scripts/touch_controls.gd`. A fart-jump (fart as a double jump or glide) would reuse the charge system and is the obvious joke.
- **Level:** blocks from Quaternius or Kenney CC0 kits, laid out from a JSON file, orthographic camera with a little look-ahead.
- **Rendering and web:** project is Compatibility everywhere and the Web preset is single-threaded (`delivery.md`, verified), so keep it light: few lights, no big transparent overdraw. Test on the phone early.
- **Size (rough, my estimate):** a one-level prototype (controller, camera, blocks from a kit, coins, a goal flag, a few hazards, JSON loader, debug-menu entry) is about one Sonnet session plus one fix-up pass. Jump animation via the rig adds a Blender session. Option 2 (level codes) adds half a session. An in-game editor is three to five sessions. A gallery is a separate project.

## 5. Reusing data from other open-source NSMB-likes (SuperTux)

Asked by the user 2026-12-18. SuperTux is the obvious one: a big open-source side-scroller with a level editor and years of community levels.

What I read ([Levels wiki](https://notabug.org/SuperTux/wiki/src/master/Levels.md), [Add-ons wiki](https://github.com/SuperTux/supertux/wiki/Add-ons), both verified, though the GitHub-hosted Levels page itself was rate-limited so I read the mirror):
- Community levels ship as **add-on `.zip` files**: `levels/<name>/*.stl` plus an `.nfo` (id, version, type, title, author, **license**) and any custom images/music. The game downloads them from the [SuperTux/addons](https://github.com/SuperTux/addons) repo (zips) with sources in `addons-src` (extracted).
- Each add-on carries its **own licence** in the `.nfo` (the wiki's example is CC-BY-SA 4.0). So there is no single blanket licence: check each one.
- I did **not** read the `.stl` format spec. It is, from my own knowledge, an s-expression text format (tilemap layers as number grids plus object lists). Unverified.

What this means for us:
- **Format idea worth copying:** the add-on layout (a zip with a manifest that has title, author, licence, version) is a good model for our community-level packs, and it maps straight onto option 1 or 2 in section 3: JSON level plus a small manifest.
- **Importing their levels is possible but poor value.** Their levels are 2D tile grids built for Tux (tile ids, badguy classes, SuperTux physics and tile sizes). We would write an s-expression parser, a tile-id to our-block mapping, and an enemy mapping, for levels that are tuned to a different character and look. Plausible as a converter later; it would not give us "free levels" that play well with Pip.
- **Licence is the one thing to settle (settled for a never-sold present, see the plan below).** SuperTux's code is GPL (my knowledge, unverified here), and each add-on has its own licence, often CC-BY-SA, which requires attribution and share-alike. Fine for a free fan game if we credit authors and keep the converted levels under the same licence; a problem if Pip FF7 is ever sold or the levels get mixed into non-share-alike content. Needs the user's call before any import.
- **Better use of SuperTux:** a design reference (its editor UX, object set, level pacing) and the add-on packaging idea. Its art is not a fit for the same reason as the CC0 kits above, and its tilesets carry their own licences.

Other NSMB-style open-source engines I'd check the same way before importing anything (not looked at yet): Solar Engine (MIT, Godot, section 1), plus any Godot 4 Mario-likes on itch.io's [level-editor tag](https://itch.io/tools/tag-godot/tag-level-editor).

### SuperTux import plan (the user said yes, 2026-12-18)

The user: "The game will never be sold. I'll stick the credits in somewhere, but not big - it's a present." So share-alike (CC-BY-SA) levels are acceptable with small credits. Check each add-on's `.nfo` licence anyway; skip any that are not CC-BY, CC-BY-SA, CC0 or similar.

Format, now read ([S-Expression wiki](https://www.notabug.org/SuperTux/wiki/src/master/S-Expression.md), [Tileset wiki](https://notabug.org/SuperTux/wiki/src/master/Tileset.md), both verified, though the first page's example was shortened by the reader and its extension `.stl` is not stated there):
- A level is an s-expression: `(supertux-level (version 2) (name ...) (author ...) (sector (name "main") (gravity 10.0) (tilemap (layer "interactive") (solid #t) (width W) (height H) (tiles n n n ...)) (<object> (x ..) (y ..)) ...))`. Lists, `#t/#f`, strings, `;` comments. A small recursive-descent parser in GDScript is enough (about 80 lines, my estimate).
- Tiles are numeric ids into a tileset (`.strf`, also s-expression). Each id has attribute flags: solid, unisolid (one-way), brick, goal, slope (angle in a `datas` section), fullbox (bonus block), coin, ice, water, hurts, fire, walljump. Id 0 is empty.
- So the converter maps by **attribute, not by id**: solid and brick to a block, unisolid to a one-way platform, coin to a coin, goal to the flag, hurts to a hazard; slopes, ice, water and walljump are skipped or flattened in v1. Objects (badguys, items) go through a small name-to-ours table with unknown ones dropped.
- Sizes: SuperTux tiles are 32 px; one tile = one of our grid cells.

Plan, in order, each step small:
1. Prototype controller and JSON level loader (section 4). The JSON schema is the target: `tiles` grid by attribute class, `objects` list, `meta` with title, author, licence, source.
2. `tools/supertux_import.py` (a tool we run by hand, not loaded by the game): `.stl` to our JSON, run on 5 to 10 hand-picked CC-BY/CC-BY-SA levels from the [add-ons repo](https://github.com/SuperTux/addons). Show each as a picture for the user to pick, per CLAUDE.md.
3. Match Pip's jump height and run speed to the SuperTux feel so the levels are beatable (their gravity is in the file; Tux's jump numbers are in the SuperTux source, not read yet).
4. A credits screen entry listing author and licence per imported level, small, as the user wants. Keep the `meta` licence field so this is automatic.

Still unverified: how many add-on levels are plain tile-and-badguy levels versus scripted ones (scripted ones will not convert), and exact object names.

## Risks

- **Style clash:** CC0 low-poly platforms next to painted screens. Mitigate with cel shader and palette; judged by eye, so it goes to the user, not Done.
- **Rig work:** jump/land clips mean touching Pip's Blender rig (high-stakes, user's yes).
- **Licences:** the packs above are CC0 (verified for Kenney and the Quaternius Ultimate pack). Community-uploaded levels would carry whatever their authors put in them; with a data-only format that is just level layout, but a gallery needs terms and moderation.
- **Web export:** Godot's web export has real limits (WebGL 2, no threads in our preset, browser file access); I could not read the 4.7 limitations section of the [docs page](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html) in full, so file download/upload and clipboard on web are unverified. Test them before promising level sharing on the web build.
- **3D vs 2D:** a locked-plane 3D controller is fine, but Mario-feel tuning (variable jump height, coyote time, run momentum) is the real work either way. Copy numbers from Solar Engine's open code rather than inventing them.
- **Scope:** this is building ahead of the active milestone; it needs the user's yes to pull in (CLAUDE.md, "Staying on course").

## Suggested next step, if the user says yes

One Sonnet thread: prototype one level with Kenney Starter Kit's controller locked to a plane, Pip's run clip, JSON level loader, no editor. Judge feel on the phone. Then decide on jump clips, level codes and an editor.
