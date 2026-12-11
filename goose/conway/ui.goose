// waterman poly ui

import std;
import vec;
import math;
import os;
import gfx;

import quickhull3d;

var rng = rng { random_seed() };

struct Location { pos: float3, normal: float3, color: u8[4] }

// The vertex shader's uniform block: two column-major matrices. std140 lays
// those out with no padding, so the packed Goose struct matches it exactly.
struct Transform { model: gfx::mat4, view_proj: gfx::mat4 }

fn waterman(rad: f32, verts: Location[>..]&, indices: u32[>..]&) -> i32 {
    var lap = clock();
    var qh = QuickHull3D {};
    new_qh3d(qh, watermanCoords(rad));
    qh.buildHull();
    lap = 1000.0 * (clock() - lap);

    let vertices = qh.getVertices();
    let normals = qh.getNormals();
    let faces = qh.getFaces();
    let colors = qh.getColors();

    verts.clear();
    indices.clear();

    // create the  mesh
    for face, iface in faces {
        let c = colors[iface];
        let color = [(c.x * 255) as u8, (c.y * 255) as u8, (c.z * 255) as u8, 0xff];
        let n = normals[iface];
        let normal = float3 { n.x, n.y, n.z };

        let base = verts.len as u32;
        for ix, i in face {
            let v = vertices[ix];
            verts.push(Location {
                pos:    float3 { v.x, v.y, v.z },
                normal: normal,
                color:  color,
            });
        }
        // triangulate face
        for i in 1..face.len - 1 {
            indices.append([base, base + i as u32, base + (i + 1) as u32]);
        }
    }
    return lap as i32;
}
fn main() {
    var rad: f32 = 50.0;
    var indices_len =0 ;

    guard gfx::open(str("waterman polyhedron ", rad as i32), 1200, 1200, gfx::WINDOW_RESIZABLE) else {
        write_stderr(str("gfx: ", gfx::error(), "\n"));
        return;
    }
    defer gfx::close();   // On every way out of main from here on.

    var vertex_buffer: gfx::Buffer;
    var index_buffer:  gfx::Buffer;

    fn update() {
        var verts:   Location[>..] = [];
        var indices: u32[>..]      = [];

        let lap = waterman(rad, verts, indices);
        gfx::set_title(str("waterman polyhedron rad: ", rad as i32, " - lap: ", lap, " ms"));
        vertex_buffer = gfx::vertex_buffer(bytes_of(verts));
        index_buffer = gfx::index_buffer(bytes_of(indices));
        indices_len = indices.len;
    }

    update();

    // The vertex shader: each corner moved by the model and view-projection
    // matrices of a uniform block, its normal turned with the model.
    let poly_vs = embed_shader("vert", """
        layout(location = 0) in vec3 a_pos;
        layout(location = 1) in vec3 a_normal;
        layout(location = 2) in vec4 a_color;
        layout(set = 1, binding = 0) uniform Transform {
            mat4 model;
            mat4 view_proj;
        };
        layout(location = 0) out vec3 v_normal;
        layout(location = 1) out vec4 v_color;
        void main() {
            v_normal = (model * vec4(a_normal, 0.0)).xyz;
            v_color = a_color;
            gl_Position = view_proj * model * vec4(a_pos, 1.0);
        }
        """);
    // The fragment shader: the face color, lit from one direction, with some
    // light everywhere.
    let poly_fs = embed_shader("frag", """
        layout(location = 0) in vec3 v_normal;
        layout(location = 1) in vec4 v_color;
        layout(location = 0) out vec4 result;
        void main() {
            float light = max(dot(normalize(v_normal), normalize(vec3(0.4, 0.8, 0.6))), 0.0);
            result = vec4(v_color.rgb, 1.0); // vec4(v_color.rgb * (0.25 + 0.75 * light), 1.0);
        }
        """);
    // The vertex shader's inputs are read from a vertex buffer in order,
    // laid out as Location is; only the color needs saying, since it is bytes
    // and not floats.
    var desc = gfx::PipelineDesc { cull: gfx::CULL_BACK, depth_test: true, depth_write: true };
    desc.formats[2] = gfx::VERTEX_UBYTE4_NORM;
    let poly_pipeline = gfx::pipeline(poly_vs, poly_fs, desc);

    var yaw:   f32 = 0.6;
    var pitch: f32 = 0.5;
    var zoom:  f32 = 1;
    var drawn = 0;

    // ui loop
    while gfx::frame() {
        // process keys
        
        if gfx::key_pressed("Escape") { break; }
        if gfx::key_down("Left") { yaw -= 0.04; }
        if gfx::key_down("Right") { yaw += 0.04; }
        if gfx::key_down("Up") { pitch -= 0.04; }
        if gfx::key_down("Down") { pitch += 0.04; }

        if gfx::key_down("Keypad +") { rad += 1; update(); }
        if gfx::key_down("Keypad -") { if rad > 3 { rad -= 1; update(); } }
        if gfx::key_down("PageUp") { rad += 10; update(); }
        if gfx::key_down("PageDown") { if rad > 13 { rad -= 10; update(); } }
        if gfx::key_down("Space") { rad = rng.rand_int(120) + 3; update(); }

        if gfx::key_down("1") { rad = 30; update(); }
        if gfx::key_down("2") { rad = 40; update(); }
        if gfx::key_down("3") { rad = 50; update(); }
        if gfx::key_down("4") { rad = 60; update(); }
        if gfx::key_down("5") { rad = 70; update(); }
        if gfx::key_down("6") { rad = 80; update(); }
        if gfx::key_down("7") { rad = 90; update(); }
        if gfx::key_down("8") { rad = 100; update(); }
        if gfx::key_down("9") { rad = 110; update(); }
        if gfx::key_down("0") { rad = 120; update(); }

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
        gfx::bind_vertex_buffer(vertex_buffer);
        gfx::bind_index_buffer(index_buffer, 4);
        gfx::uniforms(gfx::VERTEX, 0, transform);
        gfx::draw_indexed(indices_len);
        gfx::end_pass();

        drawn++;
    }
}
