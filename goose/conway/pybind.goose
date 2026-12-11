// python binding
import polyhedron;
import conway;
import common;
//
import ffi;

// c bindings - helpers to get addresses of data
extern fn gs_get_addr(src: const u8[:]) -> u64; // get the address of the data in slice

// convert pointer of faces, vertices, colors [] to u64
fn serialize(p: Polyhedron&) -> u64, u32, u64, u32, u64, u32 {
    return
        // faces
        gs_get_addr(bytes_of(p.faces)),
        p.faces.len as u32,
        // vertexes
        gs_get_addr(bytes_of(p.vertexes)),
        (p.vertexes.len * 3) as u32,
        // colors
        gs_get_addr(bytes_of(p.colors)),
        (p.colors.len * 3) as u32;
}

// global polyhedron instance to bind with python
var glPoly = Polyhedron {};

// apply transform string
export fn transform(
    tr: u64, n: u32, param: f32, // in

    faces:    u64&, faces_len: u32&, // out
    vertexes: u64&, vertexes_len: u32&,
    colors:   u64&, colors_len: u32&,
    //
) -> u32 {
    var tr = ffi::cstr(tr); // extract transformation string

    let t_ms = glPoly.conway(copy(tr), n);

    // serialize in global buffers
    faces, faces_len, vertexes, vertexes_len, colors, colors_len = glPoly.serialize();

    return t_ms;
}

export fn write_ply(tr:u64, filename:u64) {
    var tr = ffi::cstr(tr); // extract transformation string
    var filename = ffi::cstr(filename); // extract filename
    
    var p = Polyhedron {};
    p.conway(copy(tr), 0); // calcs colors so only normals are required ->    

    p.calc_normals();

    p.write_PLYbin(filename);
}


