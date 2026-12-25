# Pip in a Gaussian splat room: a test (THE-339)

Can Pip run about a room made of splats at a decent frame rate on the user's PC (GTX 1050 Ti Max-Q) and a Galaxy S23? And what is it like to race a toy kart round one? This is a Godot project of its own, so nothing here reaches the game or Christine's copy.

## Run it
1. `GODOT=... NDK=... native/build.sh` makes the sorter for Linux, Windows and Android.
2. `setup.sh` fetches the sample room, works out its floor and boxes, and copies Pip over.
3. Open this folder in Godot, or `build.sh <out folder> <keystore>` for the .exe and the .apk.

Buttons 1 to 6 on the screen (or the keys): measure, how many splats, sharpness, smooth or bumpy floor, feet that follow it or not, show the boxes. `-- --measure` measures and quits; `-- --shots=<folder>` takes pictures.

## How it works
- **Drawing** (`splats.gd`, `splats.gdshader`): one square per splat, lying in the room where the splat really lies, blended furthest first, in batches of 128. The same shader runs in Forward+ and Compatibility. The splats read depth, so furniture hides Pip with no extra work.
- **Order** (`native/splat_sorter.c`): plain C, about 10 ms for 640,000 splats in the cloud, off the main thread.
- **Colour** (`gamma_blend.gd`): splats must be blended in screen colours. Forward+ blends in linear light and goes hazy, so the picture is converted before the see-through pass and back after it. Checked against the sum done by hand: within a few steps of 255.
- **Floor and boxes** (`prep.py`): the floor's height every 5 cm comes from the splats, smoothed, and Pip's feet and shadow follow it. Everything 10 to 80 cm up is furniture, as tall as it really is, so he can jump on it. Only the walls are traced by hand (`WALLS`), because scans have holes in them.
- **Bumpy floor**: the same room with up to 4.5 cm of bumps put in. The floor was measured back to within half a centimetre on average.

## The race
`race.tscn` opens first; `room.tscn` (Pip walking) is a button away in each. Pip's kart from the game's test drive (THE-336) is raced round the furniture as a toy.
- **Driving**: `setup.sh` copies the game's own `kart_body`, `kart_course`, `kart_model` and `kart_pip` untouched. They work in the kart's own metres, under a node scaled by `TOY` (0.08: a kart about 8 cm wide). `pip_dress.gd` stands in for the game's `PipLive3D`.
- **The lap** (`course.py`): drawn by hand as points in the room (`LAP`), then made only as wide as the nearest leg or pot between 3 and 20 cm up allows. It writes `course.png` to check. For another room, redraw `LAP` and `heights()`.
- **Heights** come from the lap and not the splats' floor: two flat floors and boards over the door sill. That lets the kart fly off the step.
- **Camera**: kept between the lap's edges, so it can't end up in a chair leg.
- `-- --laps` has the bot drive the race with no picture and print the times; `-- --shots=<folder> --from=5` takes five pictures from there; `-- --touch` shows the phone's buttons.

## Learnt
- `CPUParticles3D` with `local_coords` off ignores the scale of the nodes above it: scale the mesh and speeds by hand.
- Vertex and MultiMesh colours need `vertex_color_is_srgb`, or Forward+ shows them washed out.
- The cost is layers, not splats: about a hundred big faint ones lie over each pixel. Sharpness and `faintest` help most; drawing fewer splats helps less.
- The usual way to draw a splat (its ellipse on the screen) goes wrong close to: with the camera 15 cm up, flat patches of floor smeared up in front of the kart as fog, though next to nothing is there. Squares laid in the room cured it, along with the smears from splats beside the camera.
- 4.7's Compatibility takes ALBEDO as screen colours in an unshaded see-through shader. Converting first made everything too dark.
- An Android library's file name has to start with `lib`, or the export leaves half the files out and still writes an .apk.

## The room
"SA3D_R&D_XP47" by Stephane Agullo (https://sa3d.fr), from PlayCanvas's examples, which list it as CC BY 4.0. Another mirror lists its page on superspl.at as CC BY-NC 4.0, so treat it as a test room only. It's fetched, never committed. No scan of a real home goes in this public repo.

## From a Quest 3
OpenQuestCapture records camera pictures and depth maps. Its companion, quest-3d-reconstruction, turns the depth into a mesh as well as preparing the splat, so the floor could come from either. `prep.py` needs only the splat.
