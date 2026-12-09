// Brief: QuickHull3D algorithm implementation for convex hull generation from 3D point sets,
import mempool;
import waterman;
import vertexlist;
import facelist;
//
import math;
import os;
import dictionary;

const CLOCKWISE = 0x1;
const INDEXED_FROM_ONE = 0x2;
const INDEXED_FROM_ZERO = 0x4;
const POINT_RELATIVE = 0x8;
const AUTOMATIC_TOLERANCE = -1;
const NONCONVEX_WRT_LARGER_FACE = 1;
const NONCONVEX = 2;

root struct QuickHull3D {
    charLength:         f32               = 0.0,
    pointBuffer:        VertexLink[>..]   = [],
    vertexPointIndices: i64[>..]          = [],
    faces:              FaceLink[>..]     = [],
    he:                 HalfEdgeLink[>..] = [],
    horizon:            HalfEdgeLink[>..] = [],
    numVertices:        i64               = 0,
    numPoints:          i64               = 0,
    explicitTolerance:  f32               = AUTOMATIC_TOLERANCE,
    tolerance:          f32               = 0.0,
    discardedFaces:     FaceLink[3]       = [None; 3],
    maxVtxs:            VertexLink[3]     = [None; 3],
    minVtxs:            VertexLink[3]     = [None; 3],
    newFaces:           FaceList          = FaceList {},
    unclaimed:          VertexList        = VertexList {},
    claimed:            VertexList        = VertexList {},
}

fn new_qh3d(qh: QuickHull3D&, coords: Vector3d[]) {
    pool_init(); // release pool before starting new hull
    qh.setCoords(coords);
}

fn deinit(qh: QuickHull3D&) {
    pool_release(); // release pool

    qh.pointBuffer.clear();
    qh.vertexPointIndices.clear();
    qh.faces.clear();
    qh.he.clear();
    qh.horizon.clear();
    qh.newFaces.clear();
}

// copy coords to pointBuffer Vertex
fn setCoords(qh: QuickHull3D&, coords: Vector3d[]&) {
    if coords.len < 4 { abort("coords length < 4 ") }

    qh.vertexPointIndices = []; qh.vertexPointIndices.resize(coords.len, 0);
    qh.numPoints = coords.len;

    qh.pointBuffer.clear();
    for pnt, i in coords {
        var v, vix = new_vertex(Vertex { pnt: pnt, index: i });
        qh.pointBuffer.push(vix)
    }
}

fn buildHull(qh: QuickHull3D&) {
    qh.calcMaxMin();
    qh.createInitialSimplex();

    var eyeVtx = qh.nextPointToAdd();
    while eyeVtx.isNotNull() {
        qh.addPointToHull(eyeVtx);
        eyeVtx = qh.nextPointToAdd();
    }

    qh.reindexFacesVertices();
}

fn addPointToFace(qh: QuickHull3D&, vtx: VertexLink, face: FaceLink) {
    vtx.V().face = face;

    if face.F().outside == None {
        qh.claimed.Add(vtx);
    } else {
        qh.claimed.InsertBefore(vtx, face.F().outside);
    }

    face.F().outside = vtx;
}

fn removePointFromFace(qh: QuickHull3D&, vtx: VertexLink, face: FaceLink) {
    if vtx == face.F().outside {
        if vtx.V().next.isNotNull() && vtx.V().next.V().face == face {
            face.F().outside = vtx.V().next;
        } else {
            face.F().outside = None;
        }
    }
    qh.claimed.Delete(vtx);
}

fn removeAllPointsFromFace(qh: QuickHull3D&, face: FaceLink) -> VertexLink {
    if face.F().outside == None {
        return None;
    }

    var end = face.F().outside;
    while end.V().next.isNotNull() && end.V().next.V().face == face {
        end = end.V().next;
    }

    qh.claimed.Delete2(face.F().outside, end);
    end.V().next = None;

    return face.F().outside;
}

fn calcMaxMin(qh: QuickHull3D&) {
    for i in 3 {
        qh.maxVtxs[i] = qh.pointBuffer[0];
        qh.minVtxs[i] = qh.pointBuffer[0];
    }

    var _max = qh.pointBuffer[0].V().pnt;
    var _min = _max;

    for vtx in qh.pointBuffer {
        var pnt = vtx.V().pnt;

        for j in 3 {
            if pnt.at(j) > _max.at(j) {
                _max = set(_max, j, pnt.at(j));
                qh.maxVtxs[j] = vtx;
            } else if pnt.at(j) < _min.at(j) {
                _min = set(_min, j, pnt.at(j));
                qh.minVtxs[j] = vtx;
            }
        }
    }

    qh.charLength = max(_max - _min);

    if qh.explicitTolerance == AUTOMATIC_TOLERANCE {
        var mf = 3.0 * FLOAT_PREC_F32;
        qh.tolerance = mf * (max(abs(_max.x), abs(_min.x)) +
                    max(abs(_max.y), abs(_min.y)) +
                    max(abs(_max.z), abs(_min.z)));
    } else {
        qh.tolerance = qh.explicitTolerance;
    }
}

fn createInitialSimplex(qh: QuickHull3D&) {
    var _max: f32 = 0.0;
    var imax = 0;

    for i in 3 {
        var diff = qh.maxVtxs[i].V().pnt.at(i) - qh.minVtxs[i].V().pnt.at(i);
        if diff > _max {
            _max = diff;
            imax = i;
        }
    }

    if _max <= qh.tolerance {
        abort("Quickhull3d, createInitialSimplex, Input points appear to be coincident")
    }

    // set first two vertices to be those with the greatest
    // one dimensional separation
    var vtx0 = qh.maxVtxs[imax];
    var vtx1 = qh.minVtxs[imax];
    var vtx2: VertexLink = None;
    var vtx3: VertexLink = None;

    // set third vertex to be the vertex farthest from
    // the line between vtx0 and vtx1
    var u01 = Vector3d {};
    var diff02 = Vector3d {};
    var nrml = Vector3d {};
    var xprod = Vector3d {};
    var maxSqr: f32 = 0.0;

    u01 = vtx1.V().pnt - vtx0.V().pnt;
    u01 = u01.normalize();

    for vtx in qh.pointBuffer {
        diff02 = vtx.V().pnt - vtx0.V().pnt;
        xprod = u01.cross(diff02);
        var lenSqr = xprod.normSquared();
        if lenSqr > maxSqr &&
            vtx != vtx0 && // paranoid
            vtx != vtx1 {
            maxSqr = lenSqr;
            vtx2 = vtx;
            nrml = xprod;
        }
    }

    if sqrt(maxSqr) <= 100 * qh.tolerance {
        abort("Quickhull3d, createInitialSimplex, Input points appear to be colinear")
    }

    nrml = nrml.normalize();

    var maxDist: f32 = 0.0;
    var d0 = vtx2.V().pnt.dot(nrml);

    for vtx in qh.pointBuffer {
        var dist = abs(vtx.V().pnt.dot(nrml) - d0);
        if dist > maxDist &&
            vtx != vtx0 && // paranoid
            vtx != vtx1 &&
            vtx != vtx2 {
            maxDist = dist;
            vtx3 = vtx;
        }
    }

    if abs(maxDist) <= 100 * qh.tolerance {
        abort("Quickhull3d, createInitialSimplex, Input points appear to be coplanar")
    }
    // create tris
    var tris: FaceLink[4] = [None; 4];

    if vtx3.V().pnt.dot(nrml) - d0 < 0 {
        tris[0] = createTrig(vtx0, vtx1, vtx2);
        tris[1] = createTrig(vtx3, vtx1, vtx0);
        tris[2] = createTrig(vtx3, vtx2, vtx1);
        tris[3] = createTrig(vtx3, vtx0, vtx2);

        for i in 3 {
            var k = (i + 1) % 3;
            tris[i + 1].F().getEdge(1).setOpposite(tris[k + 1].F().getEdge(0));
            tris[i + 1].F().getEdge(2).setOpposite(tris[0].F().getEdge(k));
        }
    } else {
        tris[0] = createTrig(vtx0, vtx2, vtx1);
        tris[1] = createTrig(vtx3, vtx0, vtx1);
        tris[2] = createTrig(vtx3, vtx1, vtx2);
        tris[3] = createTrig(vtx3, vtx2, vtx0);

        for i in 3 {
            var k = (i + 1) % 3;
            tris[i + 1].F().getEdge(0).setOpposite(tris[k + 1].F().getEdge(1));
            tris[i + 1].F().getEdge(2).setOpposite(tris[0].F().getEdge((3 - i) % 3));
        }
    }

    qh.faces.append(tris);

    fn contains(points: VertexLink[], point: VertexLink) -> bool {
        for p in points {
            if p == point { return true }
        }
        return false
    }

    for vtx in qh.pointBuffer {
        if [vtx0, vtx1, vtx2, vtx3].contains(vtx) {
            continue
        }

        var maxDist = qh.tolerance;
        var maxFace: FaceLink = None;

        for j in 4 {
            var dist = tris[j].F().distanceToPlane(vtx.V().pnt);
            if dist > maxDist {
                maxFace = tris[j];
                maxDist = dist;
            }
        }

        if maxFace.isNotNull() {
            qh.addPointToFace(vtx, maxFace);
        }
    }
}

fn getNumVertices(qh: QuickHull3D&) -> i64 { qh.numVertices }

fn getVertices(qh: QuickHull3D&) -> Vector3d[] {
    var vtxs = [];

    for i in qh.numVertices {
        vtxs.push(qh.pointBuffer[qh.vertexPointIndices[i]].V().pnt)
    }
    vtxs
}

fn getNumFaces(qh: QuickHull3D&) -> i64 { qh.faces.len }

fn getFaces(qh: QuickHull3D&) -> i64[][] { qh.getFacesIdxFlag(0) }

fn getFacesIdxFlag(qh: QuickHull3D&, indexFlags: i64) -> i64[][] {
    var allFaces = [];

    for face in qh.faces {
        allFaces.push(qh.getFaceIndices(face, indexFlags))
    }

    return allFaces
}

fn getFaceIndices(qh: QuickHull3D&, face: FaceLink, flags: i64) -> i64[] {
    var ccw = ((flags & CLOCKWISE) == 0);
    var indexedFromOne = ((flags & INDEXED_FROM_ONE) != 0);
    var pointRelative = ((flags & POINT_RELATIVE) != 0);

    var indices = [];

    var hedge = face.F().he0;

    loop {
        var idx = hedge.H().head().V().index;
        if pointRelative { idx = qh.vertexPointIndices[idx]; }
        if indexedFromOne { idx++; }

        indices.push(idx);

        if ccw { hedge = hedge.H().next; }
        else { hedge = hedge.H().prev; }

        if hedge == face.F().he0 { break; }
    }
    indices
}

fn resolveUnclaimedPoints(qh: QuickHull3D&) {
    var vtxNext = qh.unclaimed.First();
    var vtx = vtxNext;

    while vtx != None {
        vtxNext = vtx.V().next;

        var maxDist = qh.tolerance;

        var maxFace: FaceLink = None;
        var newFace = qh.newFaces.first();

        while newFace != None {
            if newFace.F().mark == VISIBLE {
                var dist = newFace.F().distanceToPlane(vtx.V().pnt);
                if dist > maxDist {
                    maxDist = dist;
                    maxFace = newFace;
                }
                if maxDist > 1000 * qh.tolerance {
                    break;
                }
            }
            newFace = newFace.F().next;
        }

        if maxFace != None {
            qh.addPointToFace(vtx, maxFace);
        }

        vtx = vtxNext;
    }
}

fn deleteFacePoints(qh: QuickHull3D&, face: FaceLink, absorbingFace: FaceLink) {
    var faceVtxs = qh.removeAllPointsFromFace(face);

    if faceVtxs != None {
        if absorbingFace == None {
            qh.unclaimed.AddAll(faceVtxs);
        } else {
            var vtxNext = faceVtxs;
            var vtx = vtxNext;

            while vtxNext != None {
                vtxNext = vtx.V().next;
                var dist = absorbingFace.F().distanceToPlane(vtx.V().pnt);
                if dist > qh.tolerance {
                    qh.addPointToFace(vtx, absorbingFace);
                } else {
                    qh.unclaimed.Add(vtx);
                }
                vtx = vtxNext;
            }
        }
    }
}

fn oppFaceDistance(qh: QuickHull3D&, he: HalfEdgeLink) -> f32 {
    return he.H().face.F().distanceToPlane(he.H().opposite.H().face.F().getCentroid())
}

fn doAdjacentMerge(qh: QuickHull3D&, face: FaceLink, mergeType: i64) -> bool {
    var hedge = face.F().he0;
    var convex = true;

    loop {
        var oppFace = hedge.H().opposite.H().face;
        var merge = false;
        var dist1 = qh.oppFaceDistance(hedge);
        var dist2 = qh.oppFaceDistance(hedge.H().opposite);

        if mergeType == NONCONVEX { // then merge faces if they are definitively non-convex
            if dist1 > -qh.tolerance || dist2 > -qh.tolerance {
                merge = true;
            }
        } else { // mergeType == NONCONVEX_WRT_LARGER_FACE
            // merge faces if they are parallel or non-convex
            // wrt to the larger face; otherwise, just mark
            // the face non-convex for the second pass.
            if face.F().area > oppFace.F().area {
                if dist1 > -qh.tolerance {
                    merge = true;
                } else if dist2 > -qh.tolerance {
                    convex = false;
                }
            } else {
                if dist2 > -qh.tolerance {
                    merge = true;
                } else if dist1 > -qh.tolerance {
                    convex = false;
                }
            }
        }

        if merge {
            var numd = face.F().mergeAdjacentFace(face, hedge, qh.discardedFaces);
            for i in numd {
                qh.deleteFacePoints(qh.discardedFaces[i], face)
            }
            return true
        }

        hedge = hedge.H().next;
        if hedge == face.F().he0 {
            break
        }
    }

    if !convex {
        face.F().mark = NON_CONVEX;
    }
    return false;
}

recursive fn calculateHorizon(qh: QuickHull3D&, eyePnt: Vector3d, edge0: HalfEdgeLink&, face: FaceLink) {
    qh.deleteFacePoints(face, None);
    face.F().mark = DELETED;

    var edge: HalfEdgeLink;

    if edge0.isNull() {
        edge0 = face.F().getEdge(0);
        edge = edge0;
    } else {
        edge = edge0.H().getNext();
    }

    loop {
        var oppFace = edge.H().oppositeFace();
        if oppFace.isNotNull() && oppFace.F().mark == VISIBLE {
            if oppFace.F().distanceToPlane(eyePnt) > qh.tolerance {
                var opp = edge.H().getOpposite();
                qh.calculateHorizon(eyePnt, opp, oppFace);
            } else {
                qh.horizon.push(edge);
            }
        }
        edge = edge.H().getNext();
        if edge == edge0 {
            break
        }
    }
}

fn addAdjoiningFace(qh: QuickHull3D&, eyeVtx: VertexLink, he: HalfEdgeLink) -> HalfEdgeLink {
    // create a Face object
    var face = createTrig(eyeVtx, he.H().tail(), he.H().head());
    qh.faces.push(face);
    face.F().getEdge(-1).setOpposite(he.H().getOpposite());
    return face.F().getEdge(0);
}

fn addNewFaces(qh: QuickHull3D&, eyeVtx: VertexLink) {
    qh.newFaces.clear();

    var hedgeSidePrev:  HalfEdgeLink = None;
    var hedgeSideBegin: HalfEdgeLink = None;

    for h in qh.horizon {
        var hedgeSide = qh.addAdjoiningFace(eyeVtx, h);

        if hedgeSidePrev != None {
            hedgeSide.H().next.setOpposite(hedgeSidePrev);
        } else {
            hedgeSideBegin = hedgeSide;
        }
        qh.newFaces.add(hedgeSide.H().getFace());
        hedgeSidePrev = hedgeSide;
    }
    hedgeSideBegin.H().next.setOpposite(hedgeSidePrev);
}

fn nextPointToAdd(qh: QuickHull3D&) -> VertexLink {
    if !qh.claimed.IsEmpty() {
        var eyeFace = qh.claimed.First().V().face;
        var eyeVtx:  VertexLink = None;
        var maxDist: f32        = 0.0;
        var vtx = eyeFace.F().outside;

        while vtx != None && vtx.V().face == eyeFace {
            var dist = eyeFace.F().distanceToPlane(vtx.V().pnt);
            if dist > maxDist {
                maxDist = dist;
                eyeVtx = vtx;
            }
            vtx = vtx.V().next;
        }
        return eyeVtx;
    } else {
        return None;
    }
}

fn addPointToHull(qh: QuickHull3D&, eyeVtx: VertexLink) {
    qh.horizon.clear();
    qh.unclaimed = VertexList {};

    qh.removePointFromFace(eyeVtx, eyeVtx.V().face);
    var edge0: HalfEdgeLink = None;

    qh.calculateHorizon(eyeVtx.V().pnt, edge0, eyeVtx.V().face);
    qh.newFaces.clear();

    qh.addNewFaces(eyeVtx);

    // first merge pass ... merge faces which are non-convex
    // as determined by the larger face

    var face = qh.newFaces.first();
    while face != None {
        if face.F().mark == VISIBLE {
            while qh.doAdjacentMerge(face, NONCONVEX_WRT_LARGER_FACE) {}
        }
        face = face.F().next;
    }

    // second merge pass ... merge faces which are non-convex
    // wrt either face
    face = qh.newFaces.first();
    while face != None {
        if face.F().mark == NON_CONVEX {
            face.F().mark = VISIBLE;
            while qh.doAdjacentMerge(face, NONCONVEX) {
            }
        }
        face = face.F().next;
    }

    qh.resolveUnclaimedPoints();
}

fn markFaceVertices(qh: QuickHull3D&, face: FaceLink, mark: i32) {
    var he0 = face.F().getFirstEdge();

    var he = he0;
    loop {
        he.H().head().V().index = mark;
        he = he.H().next;

        if he == he0 {
            break;
        }
    }
}

fn reindexFacesVertices(qh: QuickHull3D&) {
    for i in qh.numPoints { qh.pointBuffer[i].V().index = -1; }

    // remove inactive faces and mark active vertices
    var newFaces: FaceLink[>..] = [];

    for face in qh.faces {
        if face.F().mark == VISIBLE {
            newFaces.push(face);
            qh.markFaceVertices(face, 0)
        }
    }
    qh.faces = copy(newFaces);

    // reindex vertices
    qh.numVertices = 0;
    for vtx, i in qh.pointBuffer {
        if vtx.V().index == 0 {
            qh.vertexPointIndices[qh.numVertices] = i;
            vtx.V().index = qh.numVertices;
            qh.numVertices++;
        }
    }
}

fn getColors(qh: QuickHull3D&) -> Vector3d[] {
    fn sigDigits(f: f32&, n: i64) -> i64 { //  n significant digits, loop solution is much faster than math one
        if f == 0 || n < 1 { return 0 }

        var po10:  f32 = 0.0;
        var po100: f32 = 0.0;

        match n {
            1, 2 => { po10 = 10.0; po100 = 100.0; },
            3 => { po10 = 100.0; po100 = 1000.0; },
            4 => { po10 = 1000.0; po100 = 10000.0; },
            5 => { po10 = 10000.0; po100 = 100000.0; },
            _ => { po10 = pow(10.0 as f32, (n - 1) as f32); po100 = po10 * 10; },
        }

        if f >= po100 {
            while f >= po100 { f /= 10.0; }
        } else if f < po10 {
            while f < po10 { f *= 10.0; }
        }

        return f as i64;
    }

    var rng = rng { random_seed() };

    var colors = [];
    var color_dict = dictionary<i64, Vector3d> {}; // 3 digs or area | color

    var faces = qh.getFaces();
    var vertices = qh.getVertices();

    for face in faces {
        var normal = vertices[face[0]].normal(vertices[face[1]], vertices[face[2]]).normalize();

        var vsum = Vector3d {}; // calc area
        var vt = Vector3d {};

        var v1 = vertices[face[face.len - 2]];
        var v2 = vertices[face[face.len - 1]];

        for v in face {
            vt = v1.cross(v2);
            vsum += vt;
            v1 = v2;
            v2 = vertices[v];
        }

        var area = abs(normal.dot(vsum)) / 2.0;
        var sf = sigDigits(area, 3); // 3 significant digits

        if !color_dict.contains(sf) {
            color_dict.insert(sf, Vector3d { rng.rand_f32(), rng.rand_f32(), rng.rand_f32() });
        }

        var v = color_dict.get(sf);
        if v { colors.push(v) }
    }

    return colors;
}

