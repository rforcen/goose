// waterman poly ui

import std;
import vec;
import math;
import os;
import gfx;

import polyhedron;
import conway;
import common;

// Point3d with position and color
struct Point3d { pos: float3, color: u8[4] }

// The vertex shader's uniform block: two column-major matrices. std140 lays
// those out with no padding, so the packed Goose struct matches it exactly.
struct Transform { model: gfx::mat4, view_proj: gfx::mat4 }

// create mesh from conway transformation
fn conway_transformation(tr: u8[>..]&) -> i32, u32, u32, Point3d[], u32[], u32[] {
    var lap = clock();

    var poly = Polyhedron {};

    poly.conway(copy(tr), 0);

    poly.calc_colors();

    lap = 1000.0 * (clock() - lap);

    let vertices = poly.vertexes;
    let faces = poly.faces;
    let colors = poly.colors;

    var verts:   Point3d[>..] = [];
    var indices: u32[>..]     = [];
    var lines:   u32[>..]     = [];

    // create the  mesh
    for f_idx in poly.nFaces() {
        let face = poly.getFace(f_idx);

        let color = colors[f_idx].to_RGBA();

        let base = verts.len as u32;
        for ix, i in face {
            let v = vertices[ix];
            verts.push(Point3d {
                pos:   float3 { v.x, v.y, v.z },
                color: color,
            });
            lines.append([base + i as u32, (base + (i + 1) % face.len) as u32]);
        }
        // triangulate face
        for i in 1..face.len - 1 {
            indices.append([base, base + i as u32, base + (i + 1) as u32]);
        }
    }
    return lap as i32, poly.nFaces(), poly.nVertexes(), verts, indices, lines;
}


// packs required drawing attributes
struct DrawStat {
    vertex_buffer: gfx::Buffer = gfx::Buffer { id: 0 },
    index_buffer:  gfx::Buffer = gfx::Buffer { id: 0 },
    line_buffer:   gfx::Buffer = gfx::Buffer { id: 0 },

    indices_len: i64 = 0,
    lines_len:   i64 = 0,

    n_faces:    u32 = 0,
    n_vertices: u32 = 0,
}

// update drawing struct
fn update(trs: u8[>..]&, drawStat: DrawStat&) {
    let lap, n_faces, n_vertices, verts, indices, lines = conway_transformation(trs);

    gfx::set_title(str("conway - ", trs, ", faces: ", n_faces, ", vertices: ", n_vertices, " - lap: ", lap, " ms"));

    // create buffers, keep length
    drawStat = DrawStat {
        vertex_buffer: gfx::vertex_buffer(bytes_of(verts)),
        index_buffer:  gfx::index_buffer(bytes_of(indices)),
        line_buffer:   gfx::index_buffer(bytes_of(lines)),
        indices_len:   indices.len,
        lines_len:     lines.len,
        n_faces:       n_faces,
        n_vertices:    n_vertices,
    };
}
fn main() {
    var trs: u8[>..] = "qqqD"; // conway transformation

    guard gfx::open(str("conway - ", trs), 2000, 2000, gfx::WINDOW_RESIZABLE) else {
        write_stderr(str("gfx: ", gfx::error(), "\n"));
        return;
    }
    defer gfx::close();   // On every way out of main from here on.

    var drawStat = DrawStat {};
    update(trs, drawStat);

    // The vertex shader: each corner moved by the model and view-projection
    // matrices of a uniform block, its normal turned with the model.
    let poly_vs = embed_shader("vert", """
        layout(location = 0) in vec3 a_pos;
        layout(location = 1) in vec4 a_color;
        layout(set = 1, binding = 0) uniform Transform {
            mat4 model;
            mat4 view_proj;
        };
        layout(location = 0) out vec4 v_color;
        void main() {
            v_color = a_color;
            gl_Position = view_proj * model * vec4(a_pos, 1.0);
        }
        """);
    // The fragment shader: the face color
    let poly_fs = embed_shader("frag", """
        layout(location = 0) in vec4 v_color; // as in poly_vs
        layout(location = 0) out vec4 result;
        void main() { result = vec4(v_color.rgb, 1.0); }
        """);

    // line drag shader
    let line_fs = embed_shader("frag", """    
        layout(location = 0) out vec4 result;
        void main() { result = vec4(0,0,0,1); } // black line
    """);
    // The vertex shader's inputs are read from a vertex buffer in order,
    // laid out as Location is; only the color needs saying, since it is bytes
    // and not floats.
    var vertex_desc = gfx::PipelineDesc { primitive: gfx::TRIANGLES, depth_test: true, depth_write: true };
    vertex_desc.formats[1] = gfx::VERTEX_UBYTE4_NORM; // color format RGBA in u8[4], rest 0

    var line_desc = gfx::PipelineDesc { primitive: gfx::LINES, depth_test: true, depth_write: true };
    line_desc.formats[1] = gfx::VERTEX_UBYTE4_NORM; // color format RGBA in u8[4], rest 0

    let poly_pipeline = gfx::pipeline(poly_vs, poly_fs, vertex_desc);
    let line_pipeline = gfx::pipeline(poly_vs, line_fs, line_desc);

    var yaw:   f32 = 0.6;
    var pitch: f32 = 0.5;
    var zoom:  f32 = 1;
    var drawn = 0;

    // ui loop
    while gfx::frame() {
        // process keys

        if gfx::key_pressed("Escape") { break; }
        if gfx::key_pressed("Space") { update(trs, drawStat); }

        if gfx::key_pressed("T") { trs = "T"; update(trs, drawStat); }
        if gfx::key_pressed("B") { trs = "C"; update(trs, drawStat); }
        if gfx::key_pressed("I") { trs = "I"; update(trs, drawStat); }
        if gfx::key_pressed("O") { trs = "O"; update(trs, drawStat); }
        if gfx::key_pressed("D") { trs = "D"; update(trs, drawStat); }

        if gfx::key_pressed("K") { trs.insert_at(0, 'k'); update(trs, drawStat); }
        if gfx::key_pressed("A") { trs.insert_at(0, 'a'); update(trs, drawStat); }
        if gfx::key_pressed("Q") { trs.insert_at(0, 'q'); update(trs, drawStat); }
        if gfx::key_pressed("W") { trs.insert_at(0, 'w'); update(trs, drawStat); }
        if gfx::key_pressed("C") { trs.insert_at(0, 'c'); update(trs, drawStat); }
        if gfx::key_pressed("N") { trs.insert_at(0, 'n'); update(trs, drawStat); }
        if gfx::key_pressed("G") { trs.insert_at(0, 'g'); update(trs, drawStat); }
        if gfx::key_pressed("P") { trs.insert_at(0, 'p'); update(trs, drawStat); }
        if gfx::key_pressed("H") { trs.insert_at(0, 'h'); update(trs, drawStat); }

        // mouse move / zoom
        if gfx::mouse_delta() != float2_0 {
            yaw += gfx::mouse_delta().x * 0.01;
            pitch += gfx::mouse_delta().y * 0.01;
        }
        if gfx::mouse_wheel() != 0.0 {
            zoom += gfx::mouse_wheel() * 0.1;
        }

        // The screen follows the window's size, and the projection its shape.
        let size = gfx::screen_size();
        let aspect = size.x as f32 / size.y;

        // apply transformations
        let model = gfx::mul(gfx::rotate(float3 { 1.0, 0.0, 0.0 }, pitch),
                             gfx::rotate(float3 { 0.0, 1.0, 0.0 }, yaw));
        let view = gfx::look_at(float3 { 0.0, 0.4, 3.0 * zoom }, float3_0, float3 { 0.0, 1.0, 0.0 });
        let transform = Transform { model: model,
                                    view_proj: gfx::mul(gfx::perspective(0.8, aspect, 0.1, 20.0),
                                                        view) };

        gfx::begin_screen(float4 { 0.1, 0.12, 0.16, 1.0 });
        gfx::bind(poly_pipeline);
        gfx::bind_vertex_buffer(drawStat.vertex_buffer);
        gfx::bind_index_buffer(drawStat.index_buffer, 4);
        gfx::uniforms(gfx::VERTEX, 0, transform);
        gfx::draw_indexed(drawStat.indices_len);

        gfx::bind(line_pipeline);
        gfx::bind_vertex_buffer(drawStat.vertex_buffer);
        gfx::bind_index_buffer(drawStat.line_buffer, 4);
        gfx::uniforms(gfx::VERTEX, 0, transform);
        gfx::draw_indexed(drawStat.lines_len);

        gfx::end_pass();

        drawn++;
    }
}
