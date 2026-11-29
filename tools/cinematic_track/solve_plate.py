# Solve a Flow camera move in Blender and stand Pip in it.
# Recipe: docs/recipes/cinematics-tracked.md
#
# Run inside Blender 5.2 (the Blender MCP's execute_blender_code, or
# Text Editor > Run Script) on an empty scene. Edit SETTINGS first.
# It runs in stages; each stage saves the .blend, so a crash loses one stage.
# Blender must have a Clip Editor and a 3D Viewport open in the window.

import math

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

# ---------------------------------------------------------------- SETTINGS
WORK = r"C:\Users\Mikea\Projects\Personal Projects\Pip FF7\preprocessing\_inbox\track_test"
CLIP = WORK + r"\..\Drone_camera_rising_over_square_89491716_1080p.mp4"
PIP_BLEND = r"C:\Users\Mikea\Projects\Personal Projects\Pip FF7\kept-assets\blender\pip3d_named.blend"
PIP_OBJECTS = ["Sphere.001", "Sphere", "Cube.003", "Cube.002", "Cube.001", "Armature"]
PIP_HEIGHT_M = 0.9          # Pip's height in metres
ANCHOR_FRAME = 1            # the frame that must match exactly (the gameplay still)
ANCHOR_CAM_HEIGHT_M = 1.5   # camera height above the ground at ANCHOR_FRAME (sets the scale)
GROUND_BAND = 0.33          # tracks below this fraction of frame height at ANCHOR_FRAME are treated as ground
PIP_PIXEL = (0.5, 0.17)     # where Pip's feet go in ANCHOR_FRAME, as (x, y) fractions from bottom-left
PIP_NUDGE_Y_M = -2.0        # then move him this far towards (-) or away from (+) the camera
POLE_PIXEL = None           # optional (x, y) fraction of a landmark's foot (e.g. the fountain centre) for the pole test
# --------------------------------------------------------------------------


def _area(kind):
    win = bpy.context.window
    area = next(a for a in win.screen.areas if a.type == kind)
    region = next(r for r in area.regions if r.type == "WINDOW")
    return dict(window=win, area=area, region=region, space_data=area.spaces.active)


def _clip_op(op, **kw):
    with bpy.context.temp_override(**_area("CLIP_EDITOR")):
        return op(**kw)


def _save():
    bpy.ops.wm.save_as_mainfile(filepath=WORK + r"\track.blend")


def stage_track():
    """Load the clip, track features from ANCHOR_FRAME, solve, clean, re-solve."""
    clip = bpy.data.movieclips.load(CLIP)
    clip.name = "plate"
    sc = bpy.context.scene
    sc.active_clip = clip
    sc.frame_start, sc.frame_end = 1, clip.frame_duration
    sc.render.resolution_x, sc.render.resolution_y = clip.size
    ce = next(a for a in bpy.context.window.screen.areas if a.type == "CLIP_EDITOR")
    ce.spaces.active.clip = clip

    ts = clip.tracking.settings
    ts.default_motion_model = "Perspective"
    ts.default_pattern_match = "PREV_FRAME"
    ts.default_pattern_size = 31
    ts.default_search_size = 121
    ts.default_correlation_min = 0.8
    clip.tracking.camera.sensor_width = 36
    clip.tracking.camera.focal_length = 24

    sc.frame_set(ANCHOR_FRAME)
    _clip_op(bpy.ops.clip.select_all, action="DESELECT")
    _clip_op(bpy.ops.clip.detect_features, threshold=0.3, min_distance=60, margin=40, placement="FRAME")
    _clip_op(bpy.ops.clip.track_markers, backwards=False, sequence=True)

    ob = clip.tracking.objects[0]
    ts.use_keyframe_selection = True
    ts.refine_intrinsics_focal_length = True
    _clip_op(bpy.ops.clip.solve_camera)
    for err, frames in [(4, 20), (2.5, 25), (1.5, 30), (1.0, 30)]:
        _clip_op(bpy.ops.clip.select_all, action="SELECT")
        _clip_op(bpy.ops.clip.clean_tracks, frames=frames, error=err, action="DELETE_TRACK")
        _clip_op(bpy.ops.clip.solve_camera)
    _save()
    rec = ob.reconstruction
    return {"error_px": round(rec.average_error, 3), "tracks": len(clip.tracking.tracks),
            "solved_frames": len(rec.cameras), "of": clip.frame_duration,
            "focal_mm": round(clip.tracking.camera.focal_length, 2)}


def stage_scene():
    """Fit the ground, scale it, key TrackCam, add grid, pole and Pip."""
    sc = bpy.context.scene
    clip = bpy.data.movieclips["plate"]
    rec = clip.tracking.objects[0].reconstruction
    cams = {c.frame: c.matrix.copy() for c in rec.cameras}
    a = cams[ANCHOR_FRAME]

    pts = []
    for tr in clip.tracking.tracks:
        m = tr.markers.find_frame(ANCHOR_FRAME)
        if tr.has_bundle and m and not m.mute and m.co[1] < GROUND_BAND:
            pts.append(np.array(tr.bundle))
    P = np.array(pts)
    idx = np.arange(len(P))
    for _ in range(4):
        _, _, vt = np.linalg.svd(P[idx] - P[idx].mean(0))
        n, c = vt[2], P[idx].mean(0)
        d = np.abs((P - c) @ n)
        idx = np.where(d < max(np.median(d[idx]) * 3, 1e-6))[0]
    if (np.array(a.translation) - c) @ n < 0:
        n = -n
    h = float((np.array(a.translation) - c) @ n)
    n, c = Vector(n), Vector(c)

    f = clip.tracking.camera.focal_length
    sw = 36.0
    sh = sw * clip.size[1] / clip.size[0]

    def ground_hit(M, u, v):
        dl = Vector(((u - 0.5) * sw / f, (v - 0.5) * sh / f, -1))
        o = M.translation
        dd = (M.to_3x3() @ dl).normalized()
        return o + dd * ((c - o).dot(n) / dd.dot(n))

    origin = ground_hit(a, *PIP_PIXEL)
    R1 = n.rotation_difference(Vector((0, 0, 1))).to_matrix()
    fwd = R1 @ (a.to_3x3() @ Vector((0, 0, -1)))
    fwd.z = 0
    fwd.normalize()
    R = Matrix.Rotation(math.atan2(fwd.x, fwd.y), 3, "Z") @ R1
    s = ANCHOR_CAM_HEIGHT_M / h
    T = Matrix.Diagonal((s, s, s, 1)) @ R.to_4x4() @ Matrix.Translation(-origin)

    cd = bpy.data.cameras.new("TrackCam")
    cd.lens, cd.sensor_fit, cd.sensor_width = f, "HORIZONTAL", sw
    cam = bpy.data.objects.new("TrackCam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    cd.show_background_images = True
    bg = cd.background_images.new()
    bg.source, bg.clip, bg.frame_method = "MOVIE_CLIP", clip, "FIT"
    for fr, M in cams.items():
        loc, rot, _ = (T @ M).decompose()
        cam.matrix_world = Matrix.LocRotScale(loc, rot, None)
        cam.keyframe_insert("location", frame=fr)
        cam.keyframe_insert("rotation_euler", frame=fr)

    me = bpy.data.meshes.new("FloorGrid")
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=40, y_segments=40, size=20)
    bm.to_mesh(me)
    bm.free()
    grid = bpy.data.objects.new("FloorGrid", me)
    sc.collection.objects.link(grid)
    grid.modifiers.new("wire", "WIREFRAME").thickness = 0.03
    grid.modifiers["wire"].use_replace = True
    gm = bpy.data.materials.new("GridMat")
    gm.diffuse_color = (0.1, 1, 0.3, 1)
    grid.data.materials.append(gm)

    if POLE_PIXEL:
        sc.frame_set(ANCHOR_FRAME)
        M = cam.matrix_world
        d = (M.to_3x3() @ Vector(((POLE_PIXEL[0] - 0.5) * sw / f, (POLE_PIXEL[1] - 0.5) * sh / f, -1))).normalized()
        o = M.translation
        p = o + d * (-o.z / d.z)
        bpy.ops.mesh.primitive_cylinder_add(radius=0.12, depth=5, location=(p.x, p.y, 2.5))
        pole = bpy.context.active_object
        pole.name = "Pole"
        pm = bpy.data.materials.new("PoleMat")
        pm.diffuse_color = (1, 0.1, 0.1, 1)
        pole.data.materials.append(pm)

    with bpy.data.libraries.load(PIP_BLEND) as (src, dst):
        dst.objects = [o for o in src.objects if o in PIP_OBJECTS]
    col = bpy.data.collections.new("Pip")
    sc.collection.children.link(col)
    root = bpy.data.objects.new("PipRoot", None)
    col.objects.link(root)
    lo, hi = 1e9, -1e9
    for o in dst.objects:
        col.objects.link(o)
        if o.parent is None:
            o.parent = root
    bpy.context.view_layer.update()
    for o in dst.objects:
        if o.type == "MESH":
            for v in o.bound_box:
                z = (o.matrix_world @ Vector(v)).z
                lo, hi = min(lo, z), max(hi, z)
    k = PIP_HEIGHT_M / (hi - lo)
    root.scale = (k, k, k)
    root.location = (0, PIP_NUDGE_Y_M, 0)

    sc.render.engine = "BLENDER_WORKBENCH"
    sh_ = sc.display.shading
    sh_.light, sh_.color_type, sh_.show_shadows = "STUDIO", "MATERIAL", True
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = 960, 540
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    _save()
    return {"scale_m_per_unit": round(s, 3)}


def stage_render(tag="v1"):
    """Render grid, pole and Pip over transparency, one PNG per frame."""
    sc = bpy.context.scene
    sc.camera = bpy.data.objects["TrackCam"]
    sc.render.filepath = WORK + rf"\rgba_{tag}\f_"
    bpy.ops.render.render(animation=True)
    return {"frames": sc.frame_end}


# Run one stage per call, check its numbers, then run the next:
#   result = stage_track()
#   result = stage_scene()
#   result = stage_render()
