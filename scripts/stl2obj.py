#!/usr/bin/env python3
"""stl2obj.py — turn an ASCII STL from OpenSCAD into an OBJ that Godot can load.

Usage:  python3 scripts/stl2obj.py in.stl out.obj

Why this exists: OpenSCAD 2021 exports STL, and Godot loads OBJ.
Both formats are just lists of triangles, so a converter is short.
No extra Python packages are needed.

Two things change on the way:
  1. Units: OpenSCAD works in millimetres, Godot in metres  -> divide by 1000.
  2. Axes:  OpenSCAD has Z pointing up, Godot has Y up        -> (x, y, z) becomes (x, z, -y).
     That is a rotation, so triangles keep facing the right way.
"""
import sys

MM_TO_M = 0.001


def read_ascii_stl(path):
    """Return a list of triangles; each is a tuple of 3 (x, y, z) points."""
    points = []
    with open(path) as f:
        for line in f:
            parts = line.split()
            # Every corner of a triangle is a line like: "vertex 1 2 3"
            if parts and parts[0] == "vertex":
                points.append(tuple(float(v) for v in parts[1:4]))
    if not points:
        sys.exit(f"{path}: no 'vertex' lines found. Is it a binary STL? Export as ASCII.")
    # Group the corners in threes: one triangle each.
    return [tuple(points[i:i + 3]) for i in range(0, len(points), 3)]


def to_godot(p):
    x, y, z = p
    # "+ 0.0" turns -0.0 into 0.0, so the file never shows "-0.00000"
    return (x * MM_TO_M + 0.0, z * MM_TO_M + 0.0, -y * MM_TO_M + 0.0)


def normal(a, b, c):
    """The direction a triangle faces, from the cross product of two edges."""
    u = [b[i] - a[i] for i in range(3)]
    v = [c[i] - a[i] for i in range(3)]
    n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    length = sum(k * k for k in n) ** 0.5 or 1.0
    return tuple(k / length for k in n)


def write_obj(triangles, path):
    index = {}      # point -> its number in the OBJ (OBJ counts from 1)
    verts, normals, faces = [], [], []
    for tri in triangles:
        tri = [to_godot(p) for p in tri]
        ids = []
        for p in tri:
            if p not in index:            # share corners between triangles
                verts.append(p)
                index[p] = len(verts)
            ids.append(index[p])
        normals.append(normal(*tri))      # one normal per triangle: flat, crisp CAD look
        n = len(normals)
        faces.append(" ".join(f"{i}//{n}" for i in ids))
    with open(path, "w") as f:
        f.write("# made by fcad-0/scripts/stl2obj.py\n")
        f.writelines(f"v {x:.5f} {y:.5f} {z:.5f}\n" for x, y, z in verts)
        f.writelines(f"vn {x:.5f} {y:.5f} {z:.5f}\n" for x, y, z in normals)
        f.writelines(f"f {face}\n" for face in faces)
    print(f"{path}: {len(verts)} vertices, {len(faces)} triangles")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    write_obj(read_ascii_stl(sys.argv[1]), sys.argv[2])
