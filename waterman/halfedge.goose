// halfedge

import mempool;

struct HalfEdge {
    vertex:   VertexLink   = None,
    face:     FaceLink     = None,
    next:     HalfEdgeLink = None,
    prev:     HalfEdgeLink = None,
    opposite: HalfEdgeLink = None,
}

fn getNext(h: HalfEdge&) -> HalfEdgeLink { h.next }
fn setNext(h: HalfEdge&, next: HalfEdgeLink) { h.next = next; }
fn setPrev(h: HalfEdge&, prev: HalfEdgeLink) { h.prev = prev; }
fn getFace(h: HalfEdge&) -> FaceLink { h.face }
fn getOpposite(h: HalfEdge&) -> HalfEdgeLink { h.opposite }
fn setOpposite(h: HalfEdgeLink, opposite: HalfEdgeLink) {
    h.H().opposite = opposite;
    opposite.H().opposite = h;
}
fn head(h: HalfEdge&) -> VertexLink { h.vertex }
fn tail(h: HalfEdge&) -> VertexLink { return if h.prev.isNull() { None } else { h.prev.H().vertex } }
fn oppositeFace(h: HalfEdge&) -> FaceLink { if h.opposite.isNull() { return None } else { return h.opposite.H().face } }
fn getVertex(h: HalfEdge&) -> VertexLink { h.vertex }
