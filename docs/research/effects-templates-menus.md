# Effects, minigame templates and menu kits: shortlist

Researched 2026-12-22. Nothing here has been imported, run or added to the game, so "works" means "the source says so". Licences were read from the repo or page listed. Picks come first in each section. Builds on `godotshaders-shortlist.md` (THE-193).

## If you only do five things
1. **See Pip through houses** with Godot's built-in X-ray stencil mode. No download.
2. **Grass that parts round Pip**: [Stylized Multimesh Grass](https://godotshaders.com/shader/stylized-multimesh-grass-shader/) (CC0).
3. **Fishing** as the next minigame, built in our own contract, borrowing ideas only.
4. **Golf**: try [GolfDot](https://github.com/Godot-Templates/GolfDot) (MIT) as the base for a mini-golf.
5. **Proper button pictures** (pad and keyboard) with [Kenney Input Prompts](https://godotengine.org/asset-library/asset/2655) or [Controller Icons](https://github.com/rsubtil/controller_icons).

## Shaders and effects
The PC game now runs Forward+ (`docs/recipes/renderer.md`). Compatibility is still the fallback (Options > Simple graphics, web), so every new effect needs a look there too. The 1050 Ti laptop is the machine to frame-time on.

| Pick | For | Licence | Notes |
|---|---|---|---|
| [Built-in stencil X-ray and outline](https://github.com/godotengine/godot-docs/blob/master/tutorials/3d/standard_material_3d.rst) (Godot 4.5+) | Pip visible behind walls; highlight a talkable thing | Engine | Marked experimental. Pip uses his own shaders, so the X-ray may need writing as a custom stencil pass. |
| [Stylized Multimesh Grass](https://godotshaders.com/shader/stylized-multimesh-grass-shader/) | Meadows that sway and bend round Pip | CC0 | Needs a blade mesh, a noise texture and Pip's position each frame. The last survey found our kit meshes unsuitable for this sort of shader. |
| [Stylized Fluffy Tree Leaves](https://godotshaders.com/shader/stylized-fluffy-tree-leaves/) | Softer, fuller trees | CC0 | Needs leaf cards with the cut-out in the green channel, so it means new tree meshes. |
| [Obstructing Wall Dissolve](https://godotshaders.com/shader/obstructing-wall-dissolve/) | Other answer to houses blocking the camera: melt a hole | MIT | More work than X-ray: it goes on every wall material. |
| [3D burn dissolve](https://godotshaders.com/shader/3d-burn-dissolve/) | Baddies burning away when beaten | MIT | Written for Godot 3; a commenter posted the Godot 4 version. |
| Built-in decals, particles, depth of field, volumetric fog | Splash rings, footprints, mega-fart clouds, soft far background | Engine | Volumetric fog and depth of field cost frames; try last. |

Already chosen or in the game, so not re-surveyed: toon water, anime sky, gradient haze, paper overlay, our own wind sway, glow, SSAO.

Also worth knowing about:
- [Compositor effect library](https://github.com/DevPoodle/compositor-effect-library), [lens flares and god rays](https://github.com/ARez2/compositor-effect-lens-effects), [colour grading](https://github.com/Rytelier/Godot-Color-Grading) (all MIT). Full-screen effects, Forward+ only as far as I know.
- [GODOT-VFX-LIBRARY](https://github.com/haowg/GODOT-VFX-LIBRARY) (MIT): 35+ particle effects and 17+ shaders, built for 2D. Good for flat minigames and the battle HUD, not the 3D world.
- [GDQuest godot-shaders](https://github.com/gdquest-demos/godot-shaders): big and well made, but mixed licences and older Godot. Read before copying.

## Minigame templates
Our games go through one contract (`Minigame3D`, `docs/recipes/minigames-3d.md`) and read our input actions. So no template drops in: the useful ones give us rules and physics, and Pip, the look, the controls and the return to the world are ours. Treat each as half a thread to a thread of work (a guess, not timed).

| Pick | Game it gives us | Licence | Last updated | Notes |
|---|---|---|---|---|
| [GolfDot](https://github.com/Godot-Templates/GolfDot) | Mini-golf (a fart-powered putt) | MIT | Jul 2026 | A port of Open-Golf. Small project (2 stars), unrun. |
| [Kenney Match-3](https://github.com/KenneyNL/Starter-Kit-Match-3) | Match-3 (lollies on the ice cream stall) | MIT code, Kenney art | Aug 2026 | Kenney's kits are the cleanest starting points here. |
| [Kenney Racing](https://github.com/KenneyNL/Starter-Kit-Racing) | Cart or boat race | MIT code, Kenney art | Aug 2026 | 3D. Matches our kit style. |
| [Trispark](https://github.com/Dragonboon/Trispark) | Match-3 with flexible rules | MIT | Oct 2026 | Use if Kenney's is too thin. |
| [Castle Pinball's Last Stand](https://github.com/bKalbitz/Castle-Pinballs-Last-Stand) | Pinball | CC0 | Jul 2026 | Small; check its quality first. |
| [Guitarrada](https://github.com/sendoestudio/guitarrada) | Rhythm lanes | MIT | Dec 2026 | We already have rhythm games, so for ideas only. |
| [Outpost Assault](https://github.com/quiver-dev/tower-defense-godot4) | Tower defence (defend Wickwater) | MIT | Aug 2026 | Bigger than a minigame. |
| [Kenney 3D Platformer](https://github.com/KenneyNL/Starter-Kit-3D-Platformer) | Jumping courses | MIT code, Kenney art | Mar 2026 | Needs Pip jump clips, which means rig work. |

**Fishing** (my favourite idea, Lantern Lake is sitting there): I found no strong 3D template. [pixel_fishing](https://github.com/ViciiX/pixel_fishing) (MIT, 2D) is small. Write our own; it is a timing meter like stone skimming.

**Whack-a-mole:** [godot-whack-a-mole](https://github.com/kirbycope/godot-whack-a-mole) (MIT) exists, but the game is an afternoon from scratch with our mole.

Also: [Godot's official demos](https://github.com/godotengine/godot-demo-projects) (MIT, good for small mechanics) and a [10-game 2D starter bundle](https://godotengine.org/asset-library/asset/4975) (MIT; the listing doesn't name the games).

Avoid copying: repos with no licence (most minigolf, pinball and whack-a-mole hits), and GPL ones, which would put the GPL on anything built with them.

## Menus and UI
The menus had their polish on 22 Dec (THE-253) with shared parts in `docs/recipes/ui.md`. A full menu template would replace that work, so **don't install one**. Take pieces.

| Pick | What it adds | Licence |
|---|---|---|
| [Kenney Input Prompts](https://godotengine.org/asset-library/asset/2655) | Button and key pictures for hints and tutorials | CC0 (Kenney) |
| [Controller Icons](https://github.com/rsubtil/controller_icons) | Swaps those pictures automatically between pad and keyboard | MIT code, CC0 art |
| [Kenney Fantasy UI Borders](https://kenney-assets.itch.io/fantasy-ui-borders) | 130+ nine-slice window frames, a storybook look for quest and dialogue boxes | CC0 |
| [Phantom Camera](https://github.com/ramokz/phantom-camera) | Not a menu: smooth camera moves for talking, minigame intros and cutscenes | MIT |
| [Maaack's Game Template](https://github.com/Maaack/Godot-Game-Template) | Read for how it does loading screens, key remapping and credits | MIT |

## Not checked
- Frame rates, and whether any of this runs on 4.7. Nothing was opened in Godot.
- itch.io licences beyond the Kenney page: itch mixes free-to-play with free-to-reuse, so check each page before taking files.
