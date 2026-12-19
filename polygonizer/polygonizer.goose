// polygonizer

namespace polygonizer;

import math;
import os;
import vec;
import dictionary;
//
import implicits;
//

var rng = rng { random_seed() };

//
const TET = 0;   // use tetrahedral decomposition
const NOTET = 1; // no tetrahedral decomposition -> not implemented

const RES = 40; // converge iterations
const MAX_ITER = 20000;
const ITER_INC = 1.0005;

const L = 0;   // left direction:	-x, -i
const R = 1;   // right direction:	+x, +i
const B = 2;   // bottom direction: -y, -j
const T = 3;   // top direction:	+y, +j
const N = 4;   // near direction:	-z, -k
const F = 5;   // far direction:	+z, +k
const LBN = 0; // left bottom near corner
const LBF = 1; // left bottom far corner
const LTN = 2; // left top near corner
const LTF = 3; // left top far corner
const RBN = 4; // right bottom near corner
const RBF = 5; // right bottom far corner
const RTN = 6; // right top near corner
const RTF = 7; // right top far corner

const LB = 0;
const LT = 1;
const LN = 2;
const LF = 3;
const RB = 4;
const RT = 5;
const RN = 6;
const RF = 7;
const BN = 8;
const BF = 9;
const TN = 10;
const TF = 11;

// bit operations
fn BIT(i: i32, bit: i32) -> i32 { return (i >> bit) & 1 } // bit set?
fn FLIP(i: i32, bit: i32) -> i32 { return i ^ (1 << bit) } // flip bit

// Point
type Point = float3; // from vec module
const zeroPoint = Point { 0, 0, 0 };

fn hash(p: Point) -> u64 { hash_combine(::hash(p.x), hash_combine(::hash(p.y), ::hash(p.z))) }

fn max(p: Point) -> f32 { ::max(::max(p.x, p.y), p.z) }
fn mid(p: Point, p1: Point) -> Point { (p + p1) / 2 }
fn as_array(p: Point) -> f32[3] { [p.x, p.y, p.z] }

// Test
struct Test {
    p:     Point = zeroPoint,
    value: f32   = 0.0,
    ok:    bool  = false,
}

// Vertex
struct Vertex {
    position: Point = zeroPoint,
    normal:   Point = zeroPoint,
}

// Triangle
struct Triangle {
    i1: i32 = 0, i2: i32 = 0, i3: i32 = 0,
}

// Cube
struct Cube {
    i:       i32, j: i32, k: i32,
    corners: Corner[8] = [Corner {}; 8],
}

// Center
struct Center {
    i: i32 = 0, j: i32 = 0, k: i32 = 0,
}
fn hash(c: Center) -> u64 { hash_combine(::hash(c.i), hash_combine(::hash(c.j), ::hash(c.k))) }

// Corner
struct Corner {
    i:     i32   = 0, j: i32 = 0, k: i32 = 0,
    point: Point = zeroPoint,
    value: f32   = 0.0,
}
fn hash(c: Corner) -> u64 { hash_combine(::hash(c.i), hash_combine(::hash(c.j), ::hash(c.k))) }

// Edge
struct Edge {
    i1: i32 = 0, j1: i32 = 0, k1: i32 = 0,
    i2: i32 = 0, j2: i32 = 0, k2: i32 = 0,
}
fn hash(e: Edge) -> u64 { hash_combine(::hash(e.i1), hash_combine(::hash(e.j1), hash_combine(::hash(e.k1), hash_combine(::hash(e.i2), hash_combine(::hash(e.j2), ::hash(e.k2)))))) }

// geo collections
type Triangles = Triangle[>..];
type CubeList = Cube[>..];
type Vertices = Vertex[>..];
type EdgeDict = dictionary<Edge, i32>;
type IntList = i32[>..];
type IntLists = i32[][>..];
type IntLists256 = i32[][][>..];
type CornerDict = dictionary<Corner, f32>;
type CenterSet = dictionary<Center, bool>;

// polygonizer process structure
root struct Polygonizer {
    impl_index: i32 = 0,
    mode:       i32 = 0,

    size:     f32        = 0.0,
    delta:    f32        = 0.0,
    bounds:   i32        = 0,
    start:    Point      = zeroPoint,
    cubes:    CubeList   = [],
    vertices: Vertices   = [],
    centers:  CenterSet  = dictionary<Center, bool> {},
    corners:  CornerDict = dictionary<Corner, f32> {},
    edges:    EdgeDict   = dictionary<Edge, i32> {},

    triangles: Triangles = [],

    lefthanded: bool = false,

    // cubetable: IntLists256 = [[]; 256], // only for NOTET case

    corner1:   i32[12] = [LBN, LTN, LBN, LBF, RBN, RTN, RBN, RBF, LBN, LBF, LTN, LTF],
    corner2:   i32[12] = [LBF, LTF, LTN, LTF, RBF, RTF, RTN, RTF, RBN, RBF, RTN, RTF],
    leftface:  i32[12] = [B, L, L, F, R, T, N, R, N, B, T, F],
    rightface: i32[12] = [L, T, N, L, B, R, R, F, B, F, N, T],
}

// mode NOTET not implemented
fn new(pl: Polygonizer&, impl_index: i32, size: f32, bounds: i32, x: f32 = 0.0, y: f32 = 0.0, z: f32 = 0.0, mode: i32 = TET) {
    pl.impl_index = impl_index;
    pl.delta = size / (RES * RES);
    pl.size = size;
    pl.bounds = bounds;
    pl.start = Point { x, y, z };
    pl.mode = mode;
}

inline fn implicit_func(pl: Polygonizer&, x: f32, y: f32, z: f32) -> f32 {
    implicitFunc(pl.impl_index, x, y, z)
}
//
fn otherface(pl: Polygonizer&, edge: i32, face: i32) -> i32 {
    if face == pl.leftface[edge] { pl.rightface[edge] } else { pl.leftface[edge] }
}

fn nextcwedge(pl: Polygonizer&, edge: i32, face: i32) -> i32 {
    match (edge) {
        LB => { if face == L { LF } else { BN } },
        LT => { if face == L { LN } else { TF } },
        LN => { if face == L { LB } else { TN } },
        LF => { if face == L { LT } else { BF } },
        RB => { if face == R { RN } else { BF } },
        RT => { if face == R { RF } else { TN } },
        RN => { if face == R { RT } else { BN } },
        RF => { if face == R { RB } else { TF } },
        BN => { if face == B { RB } else { LN } },
        BF => { if face == B { LB } else { RF } },
        TN => { if face == T { LT } else { RN } },
        TF => { if face == T { RT } else { LF } },
        _ => { -1 },
    }
}

inline fn rand() -> f32 { rng.rand_f32() - 0.5 } // -0.5..0.5 range

fn vnormal(pl: Polygonizer&, pnt: Point) -> Point {
    let f: f32 = pl.implicit_func(pnt.x, pnt.y, pnt.z);

    Point {
        pl.implicit_func(pnt.x + pl.delta, pnt.y, pnt.z) - f,
        pl.implicit_func(pnt.x, pnt.y + pl.delta, pnt.z) - f,
        pl.implicit_func(pnt.x, pnt.y, pnt.z + pl.delta) - f,
    }.normalize()
}

fn find(pl: Polygonizer&, sign: bool, x: f32, y: f32, z: f32) -> Test {
    var frange: f32 = pl.size;

    for _ in MAX_ITER {
        let xv = x + frange * rand();
        let yv = y + frange * rand();
        let zv = z + frange * rand();

        let value = pl.implicit_func(xv, yv, zv);
        if sign == (value > 0.0) {
            return Test { Point { xv, yv, zv }, value, true };
        }

        frange = frange * ITER_INC; // slowly expand search outwards
    }
    Test { zeroPoint, 0.0, false }
}

fn setcenter(pl: Polygonizer&, i: i32, j: i32, k: i32) -> bool {
    let center = Center { i, j, k };
    if pl.centers.contains(center) { return true; }

    pl.centers.insert(center, true);
    false
}

fn setcorner(pl: Polygonizer&, i: i32, j: i32, k: i32) -> Corner {
    let corner = Corner { i, j, k,
         Point {
             pl.start.x + (i - 0.5) * pl.size,
             pl.start.y + (j - 0.5) * pl.size,
             pl.start.z + (k - 0.5) * pl.size,
         },
         0.0,
    };
    if pl.corners.contains(corner) { // change value if corner already exists
        let cv = pl.corners.get(corner);
        if cv {
            corner.value = cv;
            return corner;
        }
    }

    corner.value = pl.implicit_func(corner.point.x, corner.point.y, corner.point.z);

    pl.corners.insert(corner, corner.value);
    corner
}

fn testface(pl: Polygonizer&, i: i32, j: i32, k: i32, old: Cube, face: i32, c1: i32, c2: i32, c3: i32, c4: i32) {
    let facebit: i32[6] = [2, 2, 1, 1, 0, 0];

    let pos = old.corners[c1].value > 0.0;
    let bit = facebit[face];

    //  test if no surface crossing, cube out of bounds, or already visited:
    if (old.corners[c2].value > 0) == pos &&
       (old.corners[c3].value > 0) == pos &&
       (old.corners[c4].value > 0) == pos { return }

    if abs(i) > pl.bounds || abs(j) > pl.bounds || abs(k) > pl.bounds { return }

    if pl.setcenter(i, j, k) { return }

    // create new cube:
    let new_cube = Cube { i, j, k };

    new_cube.corners[FLIP(c1, bit)] = old.corners[c1];
    new_cube.corners[FLIP(c2, bit)] = old.corners[c2];
    new_cube.corners[FLIP(c3, bit)] = old.corners[c3];
    new_cube.corners[FLIP(c4, bit)] = old.corners[c4];

    for n in 8 as i32 {
        new_cube.corners[n] = pl.setcorner(
            i + BIT(n, 2),
            j + BIT(n, 1),
            k + BIT(n, 0));
    }

    // add cube to top of stack:
    pl.cubes.push(new_cube);
}

fn vertid(pl: Polygonizer&, c1: Corner, c2: Corner) -> i32 {
    var vid = pl.getedge(c1.i, c1.j, c1.k, c2.i, c2.j, c2.k);
    if vid != -1 { return vid }

    let a = c1.point;
    let b = c2.point;

    pl.addtovertices(Vertex {
        position: pl.converge(a, b, c1.value),
        normal:   pl.vnormal(pl.converge(a, b, c1.value)),
    }); // save vertex

    vid = pl.vertices.len as i32 - 1;
    pl.setedge(c1, c2, vid);

    vid
}

// getedge: return vertex id for edge; return -1 if not set
fn getedge(pl: Polygonizer&, _i1: i32, _j1: i32, _k1: i32, _i2: i32, _j2: i32, _k2: i32) -> i32 {
    var i1, j1, k1 = _i1, _j1, _k1;
    var i2, j2, k2 = _i2, _j2, _k2;

    if i1 > i2 || (i1 == i2 && (j1 > j2 || (j1 == j2 && k1 > k2))) {
        swap(i1, i2);
        swap(j1, j2);
        swap(k1, k2);
    }

    var edge = Edge { i1, j1, k1, i2, j2, k2 };

    if pl.edges.contains(edge) {
        let ie = pl.edges.get(edge);
        if ie { return ie; }
    }
    -1
}

fn setedge(pl: Polygonizer&, c1: Corner, c2: Corner, vid: i32) {
    var i1, j1, k1, i2, j2, k2 = c1.i, c1.j, c1.k, c2.i, c2.j, c2.k;

    if (i1 > i2 || (i1 == i2 && (j1 > j2 || (j1 == j2 && k1 > k2)))) {
        swap(i1, i2);
        swap(j1, j2);
        swap(k1, k2);
    }

    pl.edges.insert(Edge { i1, j1, k1, i2, j2, k2 }, vid);
}

// addtovertices: add v to sequence of vertices
fn addtovertices(pl: Polygonizer&, v: Vertex) { pl.vertices.push(v) }

// addtotriangles: add t to sequence of triangles
fn addtotriangles(pl: Polygonizer&, t: Triangle) { pl.triangles.push(t) }

fn triproc(pl: Polygonizer&, i1: i32, i2: i32, i3: i32) -> i32 {
    var t: Triangle = Triangle { i1, i2, i3 };
    if !pl.lefthanded { swap(t.i2, t.i3) }

    pl.addtotriangles(t);
    1
}

fn dotet(pl: Polygonizer&, cube: Cube, c1: i32, c2: i32, c3: i32, c4: i32) -> i32 {
    let a, b, c, d =
        cube.corners[c1],
        cube.corners[c2],
        cube.corners[c3],
        cube.corners[c4];

    let apos, bpos, cpos, dpos =
        a.value > 0.0,
        b.value > 0.0,
        c.value > 0.0,
        d.value > 0.0;

    var index: i32 = 0;
    if apos { index += 8; }
    if bpos { index += 4; }
    if cpos { index += 2; }
    if dpos { index += 1; }

    // index is now 4-bit number representing one of the 16 possible cases */
    var e1, e2, e3, e4, e5, e6: i32 = 0, 0, 0, 0, 0, 0;

    if apos != bpos { e1 = pl.vertid(a, b); }
    if apos != cpos { e2 = pl.vertid(a, c); }
    if apos != dpos { e3 = pl.vertid(a, d); }
    if bpos != cpos { e4 = pl.vertid(b, c); }
    if bpos != dpos { e5 = pl.vertid(b, d); }
    if cpos != dpos { e6 = pl.vertid(c, d); }

    // 14 productive tetrahedral cases (0000 and 1111 do not yield polygons)
    match (index) {
        1 => { return pl.triproc(e5, e6, e3); },
        2 => { return pl.triproc(e2, e6, e4); },
        3 => { return pl.triproc(e3, e5, e4) & pl.triproc(e3, e4, e2); },
        4 => { return pl.triproc(e1, e4, e5); },
        5 => { return pl.triproc(e3, e1, e4) & pl.triproc(e3, e4, e6); },
        6 => { return pl.triproc(e1, e2, e6) & pl.triproc(e1, e6, e5); },
        7 => { return pl.triproc(e1, e2, e3); },
        8 => { return pl.triproc(e1, e3, e2); },
        9 => { return pl.triproc(e1, e5, e6) & pl.triproc(e1, e6, e2); },
        10 => { return pl.triproc(e1, e3, e6) & pl.triproc(e1, e6, e4); },
        11 => { return pl.triproc(e1, e5, e4); },
        12 => { return pl.triproc(e3, e2, e4) & pl.triproc(e3, e4, e5); },
        13 => { return pl.triproc(e6, e2, e4); },
        14 => { return pl.triproc(e5, e3, e6); },
        _ => { return 1; },
    }
}

fn converge(pl: Polygonizer&, p1: Point, p2: Point, v: f32) -> Point {
    var i = 0;
    var pos: Point;
    var neg: Point;

    if v < 0 { pos = p2; neg = p1; }
    else { pos = p1; neg = p2; }

    loop {
        var p = pos.mid(neg); // mid point

        if i == RES { return p; }

        if pl.implicit_func(p.x, p.y, p.z) > 0.0 { pos = p; }
        else { neg = p; }

        i++;
    }
}

fn polygonize(pl: Polygonizer&, mode: i32 = TET) {
    var noabort: i32 = 0;

    // if mode == NOTET { pl.makecubetable() } // always TET

    let in_test = pl.find(true, pl.start.x, pl.start.y, pl.start.z);
    let out_test = pl.find(false, pl.start.x, pl.start.y, pl.start.z);

    if !in_test.ok || !out_test.ok {
        abort("can't find starting point");
    }

    pl.start = pl.converge(in_test.p, out_test.p, in_test.value);

    // push initial cube on stack
    pl.cubes.push(Cube { 0, 0, 0 });

    // set corners initial cube
    for n in 8 as i32 {
        var corner = pl.setcorner(BIT(n, 2), BIT(n, 1), BIT(n, 0));
        pl.cubes[0].corners[n] = corner;
    }

    pl.vertices = [];
    pl.setcenter(0, 0, 0);

    var i = 0; // pl.cubes grows during iteration -> no for
    while i < pl.cubes.len { // process active cubes till none left
        var c = copy(pl.cubes[i]);

        if mode == TET {
            noabort = pl.dotet(c, LBN, LTN, RBN, LBF) &
                      pl.dotet(c, RTN, LTN, LBF, RBN) &
                      pl.dotet(c, RTN, LTN, LTF, LBF) &
                      pl.dotet(c, RTN, RBN, LBF, RBF) &
                      pl.dotet(c, RTN, LBF, LTF, RBF) &
                      pl.dotet(c, RTN, LTF, RTF, RBF);
        } else {
            // noabort = pl.docube(c) // NOTET -> not implemented
        }

        if noabort == 0 { abort("polygonize, noabort==0, aborted") }

        // test six face directions, maybe add to stack: -> adds to pl.cubes
        pl.testface(c.i - 1, c.j, c.k, c, L, LBN, LBF, LTN, LTF);
        pl.testface(c.i + 1, c.j, c.k, c, R, RBN, RBF, RTN, RTF);
        pl.testface(c.i, c.j - 1, c.k, c, B, LBN, LBF, RBN, RBF);
        pl.testface(c.i, c.j + 1, c.k, c, T, LTN, LTF, RTN, RTF);
        pl.testface(c.i, c.j, c.k - 1, c, N, LBN, LTN, RBN, RTN);
        pl.testface(c.i, c.j, c.k + 1, c, F, LBF, LTF, RBF, RTF);

        i++; // test face may add cubes to the end of pl.cubes
    }
}

// flattern trigs & coords ( vertices, normals )
fn flattern_triangles(pl: Polygonizer&) -> i32[] {
    var faces = []; // flattern trigs
    for t in pl.triangles { faces.append([t.i1, t.i2, t.i3]); }
    faces
}

fn flatten_vertices(pl: Polygonizer&) -> f32[] {
    var vertices = []; // flatten verts
    for v in pl.vertices { vertices.append(v.position.as_array()) }
    vertices
}

fn flatten_normals(pl: Polygonizer&) -> f32[] {
    var normals = []; // flatten normals
    for v in pl.vertices { normals.append(v.normal.as_array()) }
    normals
}

fn scale_coords(pl: Polygonizer&) {
    var max_coord = 0 as f32;
    for v in pl.vertices {
        max_coord = ::max(::max(max_coord, v.position.max()), 0.0);
    }
    if max_coord > 0.0 {
        for &v in pl.vertices { v.position /= max_coord; }
    }
}

fn write_PLY(p: Polygonizer&, filename: u8[:]) -> bool {
    var buff: u8[>..] = []; // write buffer
    format(buff, "ply\nformat ascii 1.0\ncomment polygonize generated\nelement vertex ", p.vertices.len, "\nproperty float x\nproperty float y\nproperty float z\nproperty float nx\nproperty float ny\nproperty float nz\nelement face ", p.triangles.len, "\nproperty list uchar int vertex_indices\nend_header\n");

    for v in p.vertices {
        let p, n = v.position, v.normal;
        format(buff, p.x, " ", p.y, " ", p.z, " ", n.x, " ", n.y, " ", n.z, "\n");
    }
    for t in p.triangles { format(buff, "3 ", t.i1, " ", t.i2, " ", t.i3, "\n"); }

    write_file(filename, buff) // write buffer to file
}

fn write_PLYbin(p: Polygonizer&, filename: u8[:]) -> bool {
    var buff: u8[>..] = []; // write buffer
    format(buff, str("ply\nformat binary_little_endian 1.0\nelement vertex ", p.vertices.len, "\nproperty float x\nproperty float y\nproperty float z\nproperty float nx\nproperty float ny\nproperty float nz\nelement face ", p.triangles.len, "\nproperty list uchar int vertex_indices\nend_header\n"));

    // write vertices
    for i in p.vertices.len {
        let pos, nrm = p.vertices[i].position, p.vertices[i].normal;
        format(buff, bytes_of([pos.x, pos.y, pos.z, nrm.x, nrm.y, nrm.z]));
    }

    // write trigs
    for t in p.triangles {
        format(buff, [3 as u8]); // 3 vertices per triangle
        format(buff, bytes_of([t.i1, t.i2, t.i3]));
    }

    write_file(filename, buff) // write buffer to file
}

// helper polygonizer -> flatten vertices, normals, trigs
fn polygonizer_flat(fn_index: i32, size: f32, bounds: i32) -> f32[], f32[], i32[] {
    var pl = Polygonizer {};
    pl.new(fn_index, size, bounds);
    pl.polygonize();
    pl.scale_coords();

    // return flatten arrays of vertices, normals, trigs
    return pl.flatten_vertices(), pl.flatten_normals(), pl.flattern_triangles()
}

fn polygonizer(fn_index: i32, size: f32, bounds: i32) -> Vertices, Triangles {
    var pl = Polygonizer {};
    pl.new(fn_index, size, bounds);
    pl.polygonize();
    pl.scale_coords();

    // return flatten arrays of vertices, normals, trigs
    return copy(pl.vertices), copy(pl.triangles)
}

// test
fn test_polygonizer() {
    var pl = Polygonizer {};
    pl.new(3, 0.06, 60);

    let lap = clock();
    pl.polygonize();

    write_stdout(str("lap: ", (1000.0 * (clock() - lap)) as i32, " ms, "));
    write_stdout(str("trigs: ", pl.triangles.len, ", vertices: ", pl.vertices.len, ", "));
    write_stdout(str("write to test.ply: ", if pl.write_PLYbin("test.ply") { "ok" } else { "fail" }, "\n"));
}

// fn main() { test_polygonizer() }
