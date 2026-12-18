# godotshaders shortlist for the 3D look (THE-180)

Survey of godotshaders.com (about 45 shaders read, 23 run) for the 3D-first look: Kenney kit and Meshy/TRELLIS props, toon fill and ink outline, PC first, Compatibility renderer. Licence is not a concern (never-sold Christmas present, the user confirmed). Probe: `tools/shader_probe/` (one small test world, one candidate per run, headless Mesa/llvmpipe, Godot 4.7.2 `gl_compatibility`). Picture sheet of every pick: project files `shader-shortlist/picks-sheet.jpg`. Candidate sources are in `tools/shader_probe/cand/`, each with its godotshaders URL on line 1.

## The one thing to know first
**Depth texture works in Compatibility, but shaders written for Forward+ read it wrong.** `hint_depth_texture` and `hint_screen_texture` both work in 4.7 Compatibility, but only in a *transparent* material (write `ALPHA`); an opaque one reads its own depth. GL depth is 0..1 and NDC z is `depth * 2.0 - 1.0`, where Forward+ and Mobile use `depth` directly. Every shore-foam, depth-fade or fog shader that rebuilds a position from depth gave a flat white or black result until patched. The patch is portable:

```glsl
float gl_ndc_z(float d) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return d * 2.0 - 1.0;
#else
	return d;
#endif
}
// vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, gl_ndc_z(depth));
```
It is already applied in the `cand/` copies marked "PORT". Two more Compatibility traps: `textureSize()` on the screen texture in `vertex()` fails to compile (use `SCREEN_PIXEL_SIZE` in `fragment()`), and Godot 3 shaders (`hint_black_albedo`, `WORLD_MATRIX`) need renaming.

## Picks

| Category | Pick 1 | Pick 2 | Verdict |
|---|---|---|---|
| Wind sway | [3D Tree Sway Wind v0.5](https://godotshaders.com/shader/3d-tree-sway-wind-shader-v0-5/) (MIT) | our own `fancy_world_sway.gdshader` | Works as is, but is the same trick we already have (height-based sway). Keep ours; take v0.5's wind direction and bend options if wanted. |
| Stylised water | [Water with caustics](https://godotshaders.com/shader/water-with-caustics/) (CC0) | [Toon-like water 4.4](https://godotshaders.com/shader/water-shader-toon-like-godot-4-4/) (CC0) | Caustics: stepped toon bands, foam edge, caustics, refraction. Best look, needs its 3 textures and tuning. Toon-like: simpler, clean shore foam. Both need the depth patch. |
| Painted sky | [Anime style sky](https://godotshaders.com/shader/anime-style-sky-shader/) (CC0) | [Cartoon sky](https://godotshaders.com/shader/cartoon-sky-shader/) (CC0) | Both run untouched in Compatibility. Anime: soft ink-rimmed clouds. Cartoon: hard cel clouds. Both also relight the ground through the sky. |
| Cloud shadows | [Simulating cloud shadows analytically](https://godotshaders.com/shader/simulating-cloud-shadows-analytically/) (MIT) | none | Works untouched. It lives in `light()` and fades the sun's shadow term, so it only darkens lit ground. Needs a lighter strength and a bigger scale than the defaults. |
| Distance haze | **Godot's built-in `Environment` fog** | [Distance gradient fog](https://godotshaders.com/shader/distance-gradient-fog-4-3/) (MIT, Firewatch-style) | Built-in fog works in Compatibility with no shader and looked best. Gradient fog works after the patch and is the one to chase if we want a colour ramp by distance, but it drew over the transparent water plane. The banded and atmospheric fogs showed no visible effect at defaults and are untuned. |
| Paper / watercolour | our own `paper_overlay_own.gdshader` (15 lines, in `cand/`) | [Generalized Kuwahara](https://godotshaders.com/shader/generalized-kuwahara/) (MIT) | Nothing on the site is a drop-in paper overlay for a 3D view. Ours multiplies paper grain, fibre and a vignette into the frame and runs in Compatibility. Kuwahara (painterly smear) compiles after a two-line port; its effect barely shows on this flat-colour probe, so judge it on real textured art. |

## Not worth chasing
- UV-driven grass ([GDQuest BotW grass](https://godotshaders.com/shader/gdquest-botw-grass-shader-gradient-tweaks/), [Stylized grass with deformation](https://godotshaders.com/shader/stylized-grass-with-wind-and-deformation/)): Godot 3 syntax, port is trivial, but they read blade UVs (top of blade at UV.y 0), so on Kenney meshes the geometry flies apart. They need a custom blade mesh in a MultiMesh. Worth it only if we want tufts of real grass; Pip's push-the-grass-aside comes with them.
- [Zelda-style water](https://godotshaders.com/shader/toon-style-3d-water-shader-no-textures-needed/) and [Cartoon 3D water](https://godotshaders.com/shader/cartoon-3d-water/): the first is built for a big ocean (wave amplitude and foam too large for a pond), the second maps noise onto a sphere, so a flat plane looks like a tunnel.
- [Stylized water with depthfade](https://godotshaders.com/shader/stylized-water-with-depthfade/): Godot 3 render mode, won't compile.
- [Customizable sky](https://godotshaders.com/shader/customizable-sky-shader/) and [Fantasy sky](https://godotshaders.com/shader/fantasy-sky-anime-style/): need cloud and noise textures supplied; untuned they rendered flat or noisy.

## Caveats
- The probe world is flat-coloured Kenney meshes (the kit's own colormap is not in the repo), so toon and painterly filters are under-judged. The look call is the user's, by eye, on the PC.
- Water was tuned with stand-in noise textures, not authored ones.
- llvmpipe frame times say nothing about PC speed. Kuwahara and caustics are the two to frame-time on the PC.

## Suggested next step
Take Caustics water, Anime sky, built-in fog and our paper overlay into one real Market Square scene (THE-177 look spike) and judge them together; keep our own sway shader.
