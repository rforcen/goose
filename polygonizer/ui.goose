// polyhedron ui

import std;
import vec;
import math;
import os;
import gfx;

import polygonizer;

// The vertex shader's uniform block: two column-major matrices. std140 lays
// those out with no padding, so the packed Goose struct matches it exactly.
struct Transform { model: gfx::mat4, view_proj: gfx::mat4 }

// create mesh from conway transformation
fn polygonize(fn_index: i32, size: f32, bounds: i32) -> i32, f32[], f32[], i32[] {
    var lap = clock();

    var vertices, normals, triangles = polygonizer::polygonizer_flat(fn_index, size, bounds);

    lap = 1000.0 * (clock() - lap);

    return lap as i32, vertices, normals, triangles;
}

// packs required drawing attributes
struct DrawStat {
    vertex_buffer: gfx::Buffer = gfx::Buffer { id: 0 },
    index_buffer:  gfx::Buffer = gfx::Buffer { id: 0 },

    indices_len: i64 = 0,

    n_faces:    u32 = 0,
    n_vertices: u32 = 0,

    used: bool = false,
}

// update drawing struct
fn update(fn_index: i32, size: f32, bounds: i32, drawStat: DrawStat&) {
    let lap, vertices, normals, triangles = polygonize(fn_index, size, bounds);

    gfx::set_title(str("polygonizer - fn_index: ", fn_index, ", size: ", size, ", bounds: ", bounds, ", faces: ", triangles.len, ", vertices: ", vertices.len, " - lap: ", lap, " ms"));

    // release old buffers
    if drawStat.used {
        gfx::release(drawStat.vertex_buffer);
        gfx::release(drawStat.index_buffer);
    }

    // build vertex buffer (coordinates + normals)
    fn build_vertex_buffer(vertices: f32[]&, normals: f32[]&) -> gfx::Buffer {
        var verts: f32[>..] = [];
        for i in vertices.len / 3 {
            let i3 = i * 3;
            verts.append(vertices[i3..i3 + 3]);
            verts.append(normals[i3..i3 + 3]);
        }
        return gfx::vertex_buffer(bytes_of(verts));
    }

    // create buffers, keep length
    drawStat = DrawStat {
        vertex_buffer: build_vertex_buffer(vertices, normals),
        index_buffer:  gfx::index_buffer(bytes_of(triangles)),
        indices_len:   triangles.len,
        n_faces:       (triangles.len / 3) as u32, // flat
        n_vertices:    (vertices.len / 3) as u32,
        used:          true,
    };
}
fn main() {
    var fn_index: i32 = 1;
    var size:     f32 = 0.06;
    var bounds:   i32 = 60;

    guard gfx::open(str("polygonizer - fn index: ", fn_index, ", size: ", size, ", bounds: ", bounds), 2000, 2000, gfx::WINDOW_RESIZABLE) else {
        write_stderr(str("gfx: ", gfx::error(), "\n"));
        return;
    }
    defer gfx::close();   // On every way out of main from here on.

    var drawStat = DrawStat {};
    update(fn_index, size, bounds, drawStat);

    // The vertex shader: each corner moved by the model and view-projection
    // matrices of a uniform block, its normal turned with the model.
    let poly_vs = embed_shader("vert", """
        layout(location = 0) in vec3 a_pos;
        layout(location = 1) in vec3 a_normal;
        
        layout(set = 1, binding = 0) uniform Transform {
            mat4 model;
            mat4 view_proj;
        };
        layout(location = 0) out vec3 v_normal;
        layout(location = 1) out vec4 v_color;

        void main() {
            v_normal = (model * vec4(a_normal, 0.0)).xyz;
            v_color = vec4(0.5, 0.5, 0.0, 1.0);
            gl_Position = view_proj * model * vec4(a_pos, 1.0);
        }
        """);
    // The fragment shader: the face color
    let poly_fs = embed_shader("frag", """
        layout(location = 0) in vec3 v_normal;
        layout(location = 1) in vec3 v_color;

        layout(location = 0) out vec4 result;

        void main() {
            vec3 N = normalize(v_normal);
            vec3 L1 = normalize(vec3(0.4, 0.8, 0.6));
            vec3 L2 = normalize(vec3(-0.6, -0.3, 0.5)); // luz de relleno

            float diff1 = max(dot(N, L1), 0.0);
            float diff2 = max(dot(N, L2), 0.0) * 0.35;

            float lighting = 0.35 + 0.65 * diff1 + diff2;
            result = vec4(v_color.rgb * lighting, 1.0);
        }
        """);

    // The vertex shader's inputs are read from a vertex buffer in order,
    // laid out as Location is; only the color needs saying, since it is bytes
    // and not floats.
    var vertex_desc = gfx::PipelineDesc { primitive: gfx::TRIANGLES, depth_test: true, depth_write: true };
    let poly_pipeline = gfx::pipeline(poly_vs, poly_fs, vertex_desc);

    var yaw:   f32 = 0.6;
    var pitch: f32 = 0.5;
    var zoom:  f32 = 1;
    var drawn = 0;

    // ui loop
    while gfx::frame() {
        // process keys

        if gfx::key_pressed("Escape") { break; }
        if gfx::key_pressed("Space") {
            fn_index++;
            if fn_index >= ImplicitFuncs.len { fn_index = 0;  }
            update(fn_index, size, bounds, drawStat);
        }

        if gfx::key_pressed("W") { size += 0.01; update(fn_index, size, bounds, drawStat); }
        if gfx::key_pressed("Z") { size -= 0.01; update(fn_index, size, bounds, drawStat); }
        if gfx::key_pressed("A") { bounds += 10; update(fn_index, size, bounds, drawStat); }
        if gfx::key_pressed("S") { bounds -= 10; update(fn_index, size, bounds, drawStat); }

        // mouse move / zoom
        if gfx::mouse_delta() != float2_0 {
            yaw += gfx::mouse_delta().x * 0.01;
            pitch += gfx::mouse_delta().y * 0.01;
        }
        if gfx::mouse_wheel() != 0.0 {
            zoom -= gfx::mouse_wheel() * 0.1;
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

        gfx::end_pass();

        drawn++;
    }
}
