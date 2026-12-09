// vertex
import mempool;
import vector3d;

struct Vertex {
    pnt:   Vector3d   = Vector3d {},
    index: i64        = 0,
    prev:  VertexLink = None,
    next:  VertexLink = None,
    face:  FaceLink   = None,
}



