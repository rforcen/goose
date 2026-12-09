// global geo objects pool

import vertex;
import halfedge;
import face;
//
type Link = i64;

type FaceLink = Link;
type HalfEdgeLink = Link;
type VertexLink = Link;
//

const None = -1;
//
root struct Pool {
    vertex:   Vertex[>..]   = [],
    halfEdge: HalfEdge[>..] = [],
    face:     Face[>..]     = [],
}
var pool = Pool {}; // global pool
//
inline fn isNull(link: Link) -> bool { link == None }
inline fn isNotNull(link: Link) -> bool { link != None }
//
fn new_vertex(v: Vertex) -> Vertex&, VertexLink {
    var l = pool.vertex.len;
    return pool.vertex.push(v), l;
}
fn new_halfEdge(h: HalfEdge, vertex: VertexLink, face: FaceLink) -> HalfEdge&, HalfEdgeLink {
    h.vertex = vertex;
    h.face = face;
    var l = pool.halfEdge.len;
    return pool.halfEdge.push(h), l;
}
fn new_face() -> Face&, FaceLink {
    var l = pool.face.len;
    return pool.face.push(Face {}), l;
}

// link content access -> []
inline fn V(link: VertexLink) -> Vertex& { pool.vertex[link] }
inline fn H(link: HalfEdgeLink) -> HalfEdge& { pool.halfEdge[link] }
inline fn F(link: FaceLink) -> Face& { pool.face[link] }

//
fn pool_init() { pool_release() }
// init pool arrays
fn pool_release() {
    pool.vertex.clear();
    pool.halfEdge.clear();
    pool.face.clear();
}
