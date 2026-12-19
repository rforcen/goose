// pybind

import polygonizer;
import ffi;

// c bindings - helpers to get addresses of data
extern fn gs_get_addr(src: const u8[:]) -> u64; // get the address of the data in slice

// global arrays
var gl_vertices:  f32[>..];
var gl_normals:   f32[>..];
var gl_triangles: i32[>..];

export fn polygonizer(
    // in
    fn_index: i32, size: f32, bounds: i32,
    // out
    n_vertices: i64&, n_triangles: i64&, // int values
    vertices: u64&, normals: u64&, triangles: u64&) // address
{
    gl_vertices, gl_normals, gl_triangles = polygonizer::polygonizer_flat(fn_index, size, bounds);

    n_vertices = gl_vertices.len;
    n_triangles = gl_triangles.len;

    // serialize data return address as u64
    vertices = gs_get_addr(bytes_of(gl_vertices));
    normals = gs_get_addr(bytes_of(gl_normals));
    triangles = gs_get_addr(bytes_of(gl_triangles));
}
