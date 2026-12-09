// vertexlist
import mempool;
//

struct VertexList {
    head: VertexLink = None,
    tail: VertexLink = None,
}

// methods
fn Add(vl: VertexList&, vtx: VertexLink) {
    if vl.head == None {
        vl.head = vtx;
    } else {
        vl.tail.V().next = vtx;
    }
    vtx.V().prev = vl.tail;
    vtx.V().next = None;
    vl.tail = vtx;
}

fn AddAll(vl: VertexList&, _vtx: VertexLink) {
    var vtx = _vtx;

    if vl.head == None {
        vl.head = vtx;
    } else {
        vl.tail.V().next = vtx;
    }
    vtx.V().prev = vl.tail;
    while vtx.V().next.isNotNull() { vtx = vtx.V().next; }
    vl.tail = vtx;
}

fn Delete(vl: VertexList&, vtx: VertexLink) {
    if vtx.V().prev.isNull() {
        vl.head = vtx.V().next;
    } else {
        vtx.V().prev.V().next = vtx.V().next;
    }

    if vtx.V().next.isNull() {
        vl.tail = vtx.V().prev;
    } else {
        vtx.V().next.V().prev = vtx.V().prev;
    }
}

fn Delete2(vl: VertexList&, vtx1: VertexLink, vtx2: VertexLink) {
    if vtx1.V().prev.isNull() {
        vl.head = vtx2.V().next;
    } else {
        vtx1.V().prev.V().next = vtx2.V().next;
    }

    if vtx2.V().next.isNull() {
        vl.tail = vtx1.V().prev;
    } else {
        vtx2.V().next.V().prev = vtx1.V().prev;
    }
}

fn InsertBefore(vl: VertexList&, vtx: VertexLink, next: VertexLink) {
    vtx.V().prev = next.V().prev;
    if next.V().prev.isNull() {
        vl.head = vtx;
    } else {
        next.V().prev.V().next = vtx;
    }
    vtx.V().next = next;
    next.V().prev = vtx;
}

fn First(vl: VertexList&) -> VertexLink { vl.head }
fn IsEmpty(vl: VertexList&) -> bool { vl.head == None }

fn len(vl: VertexList&) -> i64 {
    var count = 0;
    var current = vl.head;
    while current != None {
        count++;
        current = current.V().next;
    }
    return count;
}

// test
fn test_vertexlist() {
    var vl = VertexList {};
    var vtx, vtx_ix = new_vertex(Vertex {});
    print("len 0:", vl.len());
    vl.Add(vtx_ix);
    print("len 1:", vl.len());
    print(vtx_ix, vl);
    vl.Delete(vtx_ix);
    print("len 0:", vl.len());
    print(vtx_ix, vl);
}

fn main() { test_vertexlist() }
