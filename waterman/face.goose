// face
import std;
//
import mempool;
import vector3d;

const VISIBLE = 1;
const NON_CONVEX = 2;
const DELETED = 3;

struct Face {
    he0:         HalfEdgeLink = None,
    area:        f32          = 0.0,
    planeOffset: f32          = 0.0,
    numVerts:    i32          = 0,
    next:        FaceLink     = None,
    mark:        i32          = VISIBLE,
    outside:     VertexLink   = None,
    normal:      Vector3d     = Vector3d {},
    centroid:    Vector3d     = Vector3d {},
}

fn createTrig(vt0: VertexLink, vt1: VertexLink, vt2: VertexLink) -> FaceLink {
    var face, face_ix .= new_face(); // must asign ref

    var he0, he0_ix .= new_halfEdge(HalfEdge {}, vt0, face_ix);
    var he1, he1_ix .= new_halfEdge(HalfEdge {}, vt1, face_ix);
    var he2, he2_ix .= new_halfEdge(HalfEdge {}, vt2, face_ix);

    he0.prev = he2_ix; // thread
    he0.next = he1_ix;
    he1.prev = he0_ix;
    he1.next = he2_ix;
    he2.prev = he1_ix;
    he2.next = he0_ix;

    face.he0 = he0_ix;
    face.computeNormalCentroid();

    return face_ix;
}

fn computeCentroid(face: Face&) {
    face.centroid = Vector3d {};
    var he = face.he0; // link

    loop {
        face.centroid += he.H().head().V().pnt;
        he = he.H().next;
        if he == face.he0 { break }
    }
    face.centroid /= face.numVerts;
}

fn computeNormal(face: Face&) {
    let he1 = face.he0.H().next;
    var he2 = he1.H().next;

    var p0 = face.he0.H().head().V().pnt;
    var p2 = he1.H().head().V().pnt;

    var d2 = p2 - p0;
    face.normal = Vector3d {};

    face.numVerts = 2;

    while he2 != face.he0 {
        var d1 = d2;

        p2 = he2.H().vertex.V().pnt;
        d2 = p2 - p0;

        face.normal += d1.cross(d2);

        he2 = he2.H().next;

        face.numVerts++;
    }

    face.area = face.normal.norm();
    face.normal /= face.area;
}

fn computeNormalCentroid(face: Face&) {
    face.computeNormal();
    face.computeCentroid();

    face.planeOffset = face.normal.dot(face.centroid);
    var numv = 0;

    var he = face.he0;
    loop {
        numv++;
        he = he.H().next;

        if he == face.he0 { break }
    }

    if numv != face.numVerts { abort(str("error, face numVerts mismatch: compute centroid: numVerts=", face.numVerts, " should be ", numv)) }
}

fn getEdge(face: Face&, _i: i64) -> HalfEdgeLink {
    var i = _i;
    var he = face.he0;

    while i > 0 {
        he = he.H().next;
        i--;
    }
    while i < 0 {
        he = he.H().prev;
        i++;
    }
    return he
}

fn getFirstEdge(face: Face&) -> HalfEdgeLink { face.he0 }
fn distanceToPlane(face: Face&, p: Vector3d) -> f32 { face.normal.dot(p) - face.planeOffset }
fn numVertices(face: Face&) -> i32 { return face.numVerts }
fn getCentroid(face: Face&) -> Vector3d { return face.centroid }

fn connectHalfEdges(face: Face&, hedgePrev: HalfEdgeLink, hedge: HalfEdgeLink) -> FaceLink {
    var discardedFace: FaceLink = None;

    if hedgePrev.H().oppositeFace() == hedge.H().oppositeFace() {
        var oppFace:  FaceLink = hedge.H().oppositeFace();
        var hedgeOpp: HalfEdgeLink;

        if hedgePrev == face.he0 {
            face.he0 = hedge;
        }

        if oppFace.F().numVertices() == 3 { // then we can get rid of the opposite face altogether
            hedgeOpp = hedge.H().getOpposite().H().prev.H().getOpposite();

            oppFace.F().mark = DELETED;
            discardedFace = oppFace;
        } else {
            hedgeOpp = hedge.H().getOpposite().H().next;

            if oppFace.F().he0 == hedgeOpp.H().prev {
                oppFace.F().he0 = hedgeOpp;
            }

            hedgeOpp.H().prev = hedgeOpp.H().prev.H().prev;
            hedgeOpp.H().prev.H().next = hedgeOpp;
        }

        hedge.H().prev = hedgePrev.H().prev;
        hedge.H().prev.H().next = hedge;

        hedge.H().opposite = hedgeOpp;
        hedgeOpp.H().opposite = hedge;

        // oppFace was modified, so need to recompute
        oppFace.F().computeNormalCentroid();
    } else {
        hedgePrev.H().next = hedge;
        hedge.H().prev = hedgePrev;
    }

    return discardedFace;
}

fn checkConsistency(face: Face) -> bool, u8[] {
    // do a sanity check on the face
    var hedge = face.he0;
    var maxd: f32 = 0.0;
    var numv = 0;

    if face.numVerts < 3 {
        return false, "numVerts < 3 -> degenerated face";
    }

    loop {
        var hedgeOpp = hedge.H().getOpposite();
        if hedgeOpp.isNull() {
            return false, " -> unreflected half edge";
        }
        else if hedgeOpp.H().getOpposite() != hedge {
            return false, " -> opposite half edge has opposite";
        }
        if hedgeOpp.H().head() != hedge.H().tail() ||
            hedge.H().head() != hedgeOpp.H().tail() {
            return false, " -> half edge reflected by";
        }

        var oppFace = hedgeOpp.H().face;
        if oppFace.isNull() {
            return false, " -> no face on half edge";
        }
        else if oppFace.F().mark == DELETED {
            return false, " -> opposite face not on hull";
        }

        var d = abs(face.distanceToPlane(hedge.H().head().V().pnt));
        if d > maxd {
            maxd = d;
        }

        numv += 1;
        hedge = hedge.H().next;

        if hedge == face.he0 { break }
    }

    if numv != face.numVerts {
        return false, str(" -> face, numVerts=", face.numVerts, " should be ", numv);
    }

    return true, "";
}

fn mergeAdjacentFace(face: Face&, _face: FaceLink, hedgeAdj: HalfEdgeLink, discarded: FaceLink[3]&) -> i64 {

    var oppFace = hedgeAdj.H().oppositeFace();
    var numDiscarded = 0;

    discarded[numDiscarded] = oppFace;
    numDiscarded++;
    oppFace.F().mark = DELETED;

    var hedgeOpp = hedgeAdj.H().getOpposite();

    var hedgeAdjPrev = hedgeAdj.H().prev;
    var hedgeAdjNext = hedgeAdj.H().next;
    var hedgeOppPrev = hedgeOpp.H().prev;
    var hedgeOppNext = hedgeOpp.H().next;

    while hedgeAdjPrev.H().oppositeFace() == oppFace {
        hedgeAdjPrev = hedgeAdjPrev.H().prev;
        hedgeOppNext = hedgeOppNext.H().next;
    }

    while hedgeAdjNext.H().oppositeFace() == oppFace {
        hedgeOppPrev = hedgeOppPrev.H().prev;
        hedgeAdjNext = hedgeAdjNext.H().next;
    }

    var hedge = hedgeOppNext;
    while hedge != hedgeOppPrev.H().next {
        hedge.H().face = _face;
        hedge = hedge.H().next;
    }

    if hedgeAdj == face.he0 {
        face.he0 = hedgeAdjNext;
    }

    // handle the half edges at the head
    var discardedFace = face.connectHalfEdges(hedgeOppPrev, hedgeAdjNext);

    if discardedFace.isNotNull() {
        discarded[numDiscarded] = discardedFace;
        numDiscarded++;
    }

    // handle the half edges at the tail
    discardedFace = face.connectHalfEdges(hedgeAdjPrev, hedgeOppNext);

    if discardedFace.isNotNull() {
        discarded[numDiscarded] = discardedFace;
        numDiscarded++;
    }


    face.computeNormalCentroid();
    var ok, msg =face.checkConsistency();
    if !ok { abort(str("mergeAdjacentFace consistency error: ", msg)); }

    return numDiscarded;
}

// test
fn test_face() {
    pool_init();

    var vt0, vt0_ix = new_vertex(Vertex { Vector3d { 1.0, 2.0, 3.0 } });
    var vt1, vt1_ix = new_vertex(Vertex { Vector3d { 4.0, 5.0, 6.0 } });
    var vt2, vt2_ix = new_vertex(Vertex { Vector3d { 7.0, 8.0, 9.0 } });

    var face_ix = createTrig(vt0_ix, vt1_ix, vt2_ix);
    print(face_ix.F());
    print(face_ix.F().he0.H().vertex.V(), face_ix.F().he0.H().next.H().vertex.V(), face_ix.F().he0.H().next.H().next.H().vertex.V());

    var ok, msg = face_ix.F().checkConsistency();
    if !ok { print(str("error in check consistency, reason: ", msg)); }
    pool_release();
}
fn main() { test_face() }
