shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The crag the giant is buried in, its rubble and the grass before it, in one (THE-451, tools/giant/build.py). Stone as on Tidesend's cliffs
// (tidesend_rock.gdshader) and grass as on its ground (tidesend_ground.gdshader). Corner alpha: 1 stone, 0 turf. UV.x is metres in from the
// edge of it all, where it gives way in blots to the plain country. UV.y is how bare the soil is, or 2 on a root.
#define MOSSY 0.0
#include "res://scripts/towns/giant_land.gdshaderinc"
