"""Tad's spanner and mug, made by script to match the user's Flow pictures, in metres: python3 scratch/tad_look/tools.py <out_dir>
Spanner: along y, middle at the origin, flat faces to z. Mug: standing on y=0, handle to +x. (THE-431)"""
import sys
import numpy as np, trimesh
from shapely.geometry import Point, Polygon, box
from shapely import affinity

out = sys.argv[1]


def put(name, *parts):
    scene = trimesh.Scene()
    for label, m in parts:
        m.visual = trimesh.visual.TextureVisuals(material=trimesh.visual.material.PBRMaterial(name=label))
        scene.add_geometry(m, node_name=label, geom_name=label)
    scene.export('%s/%s.glb' % (out, name))


def head(y, r, jaw, tilt):
    c = Point(0, y).buffer(r, 32)
    s = 1 if y > 0 else -1
    slot = affinity.rotate(box(-jaw, y, jaw, y + s * r * 2) .union(Point(0, y + s * .004).buffer(jaw * 1.08, 24)), tilt, origin=(0, y))
    return c.difference(slot)


shape = box(-.017, -.20, .017, .20).difference(Point(0, .2).buffer(.03)).difference(Point(0, -.2).buffer(.026))
shape = shape.union(head(.215, .052, .023, 18)).union(head(-.212, .044, .019, 18)).buffer(.004).buffer(-.004)
big = trimesh.creation.extrude_polygon(shape, .018); big.apply_translation([0, 0, -.009])
put('spanner', ('metal', big))

R, H = .078, .135
wall = [(0, .0), (R * .80, .0), (R * .94, .012), (R, .04), (R, H), (R - .005, H + .004), (R - .010, H), (R - .011, H - .022), (0, H - .022)]
cup = trimesh.creation.revolve(np.array(wall), sections=28)
cup.apply_transform(trimesh.transformations.rotation_matrix(-np.pi / 2, [1, 0, 0]))
t = np.linspace(-np.pi / 2, np.pi / 2, 12)
path = np.c_[R - .006 + .052 * np.cos(t), H * .52 + .042 * np.sin(t), 0 * t]
ear = trimesh.creation.sweep_polygon(Point(0, 0).buffer(.0105, 3), path)
tea = trimesh.creation.cylinder(R - .011, .003, sections=28)
tea.apply_transform(trimesh.transformations.rotation_matrix(-np.pi / 2, [1, 0, 0])); tea.apply_translation([0, H - .018, 0])
put('mug', ('china', trimesh.util.concatenate([cup, ear])), ('coffee', tea))
