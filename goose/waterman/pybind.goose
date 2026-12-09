// ffi
import os;
import quickhull3d;

// c bindings - helpers to get addresses of data
extern fn gs_get_addr(src: const u8[:]) -> u64; // get the address of the data in slice

// global mesh
root struct Mesh {
    faces:    i64[>..] = [],
    vertexes: f32[>..] = [],
    colors:   f32[>..] = [],
}
var mesh = Mesh {};

export fn watermanPolyhedron(
    rad:        f32,
    n_faces:    i64&, faces: u64&,
    n_vertices: i64&, vertices: u64&,
    n_colors: i64&, colors: u64&) -> i64 /* lap */ {
    //
    var t0 = clock();

    var qh = QuickHull3D {};
    qh.new_qh3d(watermanCoords(rad));
    qh.buildHull();

    fn flatten(faces: i64[][]) -> i64[] {
        var flat = [];
        for face in faces { flat.push(face.len); flat.append(face); }
        return flat;
    }
    fn flatten(vertexes: Vector3d[]) -> f32[] {
        var flat = [];
        for vertex in vertexes { flat.append(vertex.serial()); }
        return flat;
    }

    mesh.vertexes = qh.getVertices().flatten(); // vertices
    n_vertices = mesh.vertexes.len / 3;
    vertices = gs_get_addr(bytes_of(mesh.vertexes));

    mesh.colors = qh.getColors().flatten(); // colors
    n_colors = mesh.colors.len / 3;
    colors = gs_get_addr(bytes_of(mesh.colors));

    mesh.faces = qh.getFaces().flatten(); // faces
    n_faces = mesh.faces.len;
    faces = gs_get_addr(bytes_of(mesh.faces));

    qh.deinit();

    return (1000.0 * (clock() - t0)) as i64;
}

export fn freeMesh() {
    mesh.faces = [];
    mesh.vertexes = [];
    mesh.colors = [];
}
