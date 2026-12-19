// implicit fn
import math;

struct ImplicitFunc {
    func_id: i32  = 0,
    name:    u8[] = "",
    bounds:  i32  = 0,
    size:    f32  = 0.0,
}

const ImplicitFuncs : ImplicitFunc[] = [
    ImplicitFunc { func_id: 0, name: "Sphere", bounds: 60, size: 0.06 },
    ImplicitFunc { func_id: 1, name: "Blob", bounds: 60, size: 0.06 },
    ImplicitFunc { func_id: 2, name: "NordstarndWeird", bounds: 20, size: 0.06 },
    ImplicitFunc { func_id: 3, name: "DecoCube", bounds: 60, size: 0.06 },
    ImplicitFunc { func_id: 4, name: "Cassini", bounds: 18, size: 0.06 },
    ImplicitFunc { func_id: 5, name: "Orth", bounds: 25, size: 0.016 },
    ImplicitFunc { func_id: 6, name: "Orth3", bounds: 20, size: 0.06 },
    ImplicitFunc { func_id: 7, name: "Pretzel", bounds: 25, size: 0.023 },
    ImplicitFunc { func_id: 8, name: "Tooth", bounds: 15, size: 0.06 },
    ImplicitFunc { func_id: 9, name: "Pilz", bounds: 24, size: 0.018 },
    ImplicitFunc { func_id: 10, name: "Bretzel", bounds: 15, size: 0.0152 },
    ImplicitFunc { func_id: 11, name: "BarthDecic", bounds: 60, size: 0.06 },
    ImplicitFunc { func_id: 12, name: "Clebsch0", bounds: 20, size: 0.06 },
    ImplicitFunc { func_id: 13, name: "Clebsch", bounds: 20, size: 0.06 },
    ImplicitFunc { func_id: 14, name: "Chubs", bounds: 31, size: 0.0381 },
    ImplicitFunc { func_id: 15, name: "Chair", bounds: 30, size: 0.13 },
    ImplicitFunc { func_id: 16, name: "Roman", bounds: 30, size: 0.06 },
    ImplicitFunc { func_id: 17, name: "TangleCube", bounds: 30, size: 0.06 },
    ImplicitFunc { func_id: 18, name: "Goursat", bounds: 30, size: 0.06 },
    ImplicitFunc { func_id: 19, name: "Sinxyz", bounds: 15, size: 0.06 },
];

// helpers
inline fn sqr(x: f32) -> f32 { x * x }
inline fn cube(x: f32) -> f32 { x * x * x }
inline fn sqr3(x: f32) -> f32 { x * x * x }
inline fn sqr4(x: f32) -> f32 { x * x * x * x }
inline fn sphere(x: f32, y: f32, z: f32) -> f32 {
    var rsq = x * x + y * y + z * z;
    if rsq < 0.00001 { 1.0 / 0.00001 } else { 1.0 / rsq }
}

// implicit functions implementation
inline fn NordstarndWeird(x: f32, y: f32, z: f32) -> f32 {
    25 * (sqr3(x) * (y + z) + sqr3(y) * (x + z) + sqr3(z) * (x + y)) + 50 * (x * x * y * y + x * x * z * z + y * y * z * z) - 125 * (x * x * y * z + y * y * x * z + z * z * x * y) + 60 * x * y * z - 4 * (x * y + y * z + z * x)
}

inline fn DecoCube(x: f32, y: f32, z: f32) -> f32 {
    var a, b: f32 = 0.95, 0.01;
    (sqr(x * x + y * y - a * a) + sqr(z * z - 1)) * (sqr(y * y + z * z - a * a) + sqr(x * x - 1)) * (sqr(z * z + x * x - a * a) + sqr(y * y - 1)) - b
}

inline fn Cassini(x: f32, y: f32, z: f32) -> f32 {
    var a, b: f32 = 0.3, 1.0;
    (sqr((x - a)) + z * z) * (sqr((x + a)) + z * z) - b * sqr4(y)
}
inline fn Orth(x: f32, y: f32, z: f32) -> f32 {
    var a, b: f32 = 0.06, 2.0;
    (sqr(x * x + y * y - 1) + z * z) * (sqr(y * y + z * z - 1) + x * x) * (sqr(z * z + x * x - 1) + y * y) - a * a * (1 + b * (x * x + y * y + z * z))
}

inline fn Orthogonal(x: f32, y: f32, z: f32) -> f32 { Orth(x, y, z) }

inline fn Orth3(x: f32, y: f32, z: f32) -> f32 {
    4.0 - Orth(x + 0.5, y - 0.5, z - 0.5) - Orth(x - 0.5, y + 0.5, z - 0.5) - Orth(x - 0.5, y - 0.5, z + 0.5)
}

inline fn Pretzel(x: f32, y: f32, z: f32) -> f32 {
    var aa: f32 = 1.6;
    sqr(((x - 1) * (x - 1) + y * y - aa * aa) * ((x + 1) * (x + 1) + y * y - aa * aa)) + z * z * 10 - 1
}

inline fn Tooth(x: f32, y: f32, z: f32) -> f32 {
    sqr4(x) + sqr4(y) + sqr4(z) - sqr(x) - sqr(y) - sqr(z)
}

inline fn Pilz(x: f32, y: f32, z: f32) -> f32 {
    var a, b: f32 = 0.05, -0.1;
    sqr(sqr(x * x + y * y - 1) + sqr(z - 0.5)) * (sqr(y * y / a * a + sqr(z + b) - 1.0) + x * x) - a * (1.0 + a * sqr(z - 0.5))
}
inline fn Bretzel(x: f32, y: f32, z: f32) -> f32 {
    var a, b: f32 = 0.003, 0.7;
    sqr(x * x * (1 - x * x) - y * y) + 0.5 * z * z - a * (1 + b * (x * x + y * y + z * z))
}
inline fn BarthDecic(x: f32, y: f32, z: f32) -> f32 {
    var GR: f32 = 1.6180339887; // Golden ratio
    var GR2 = GR * GR;
    var GR4 = GR2 * GR2;
    var w: f32 = 0.3;

    8 * (x * x - GR4 * y * y) * (y * y - GR4 * z * z) * (z * z - GR4 * x * x) * (sqr4(x) + sqr4(y) + sqr4(z) - 2 * x * x * y * y - 2 * x * x * z * z - 2 * y * y * z * z) +
    (3 + 5 * GR) * sqr((x * x + y * y + z * z - w * w)) * sqr((x * x + y * y + z * z - (2 - GR) * w * w)) * w * w
}
inline fn Clebsch0(x: f32, y: f32, z: f32) -> f32 {
    81 * (cube(x) + cube(y) + cube(z)) - 189 * (sqr(x) * y + sqr(x) * z + sqr(y) * x + sqr(y) * z + sqr(z) * x + sqr(z) * y) + 54 * (x * y * z) + 126 * (x * y + x * z + y * z) - 9 * (sqr(x) + sqr(y) + sqr(z)) - 9 * (x + y + z)   + 1
}
inline fn Clebsch(x: f32, y: f32, z: f32) -> f32 {
    16 * cube(x) + 16 * cube(y) - 31 * cube(z) + 24 * sqr(x) * z - 48 * sqr(x) * y - 48 * x * sqr(y) + 24 * sqr(y) * z - 54 * sqrt(3.0 as f32) * sqr(z) - 72 * z
}
inline fn Chubs(x: f32, y: f32, z: f32) -> f32 {
    sqr4(x) + sqr4(y) + sqr4(z) - sqr(x) - sqr(y) - sqr(z) + 0.5 // x^4 + y^4 + z^4 - x^2 - y^2 - z^2 + 0.5 = 0
}
inline fn Chair(x: f32, y: f32, z: f32) -> f32 {
    var k, a, b: f32 = 5.0, 0.95, 0.8;
    sqr(sqr(x) + sqr(y) + sqr(z) - a * sqr(k)) - b * ((sqr((z - k)) - 2 * sqr(x)) * (sqr((z + k)) - 2 * sqr(y)))
}
inline fn Roman(x: f32, y: f32, z: f32) -> f32 {
    var r: f32 = 2.0;
    sqr(x) * sqr(y) + sqr(y) * sqr(z) + sqr(z) * sqr(x) - r * x * y * z
}
inline fn Sinxyz(x: f32, y: f32, z: f32) -> f32 {
    sin(x) * sin(y) * sin(z)
}
inline fn F001(x: f32, y: f32, z: f32) -> f32 {
    sqr3(x) + sqr3(y) + sqr4(z) - 10 // x^3 + y^3 + z^4 -10 = 0
}
inline fn TangleCube(x: f32, y: f32, z: f32) -> f32 {
    sqr4(x) - 5 * x * x + sqr4(y) - 5 * y * y + sqr4(z) - 5 * z * z + 11.8
}
inline fn Goursat(x: f32, y: f32, z: f32) -> f32 { // (x^4 + y^4 + z^4) + a * (x^2 + y^2 + z^2)^2 + b * (x^2 + y^2 + z^2) + c = 0
    var a, b, c: f32 = 0.0, 0.0, -1.0;
    sqr4(x) + sqr4(y) + sqr4(z) + a * (x * x + y * y + z * z) * (x * x + y * y + z * z) + b * (x * x + y * y + z * z) + c
}

inline fn Blob(x: f32, y: f32, z: f32) -> f32 {
    4 - sphere(x + 0.5, y - 0.5, z - 0.5) - sphere(x - 0.5, y + 0.5, z - 0.5) - sphere(x - 0.5, y - 0.5, z + 0.5)
}
inline fn Sphere(x: f32, y: f32, z: f32) -> f32 { sphere(x, y, z) - 1 }


inline fn implicitFunc(fn_index: i64, x: f32, y: f32, z: f32) -> f32 {
    match (fn_index) {
        0 => { Sphere(x, y, z) },
        1 => { Blob(x, y, z) },
        2 => { NordstarndWeird(x, y, z) },
        3 => { DecoCube(x, y, z) },
        4 => { Cassini(x, y, z) },
        5 => { Orth(x, y, z) },
        6 => { Orth3(x, y, z) },
        7 => { Pretzel(x, y, z) },
        8 => { Tooth(x, y, z) },
        9 => { Pilz(x, y, z) },
        10 => { Bretzel(x, y, z) },
        11 => { BarthDecic(x, y, z) },
        12 => { Clebsch0(x, y, z) },
        13 => { Clebsch(x, y, z) },
        14 => { Chubs(x, y, z) },
        15 => { Chair(x, y, z) },
        16 => { Roman(x, y, z) },
        17 => { TangleCube(x, y, z) },
        18 => { Goursat(x, y, z) },
        19 => { Sinxyz(x, y, z) },

        _ => { 0.0 },
    }
}

fn get(ifn : ImplicitFunc[]&, i : i64) -> u8[], i32, f32 {
    for item in ifn {
        if item.func_id == i {
            return copy(item.name), item.bounds, item.size;
        }
    }
    return "", 0, 0.0;
}
// test
fn test_impl() {
    for i in ImplicitFuncs.len {
        var name, bounds, step_size = get(ImplicitFuncs, i);
        print(str(name), "\t: " , str(implicitFunc(i, 1.0, 1.0, 1.0)), ", bounds: ", str(bounds), ", step_size: ", str(step_size))
    }
}
fn main() { test_impl() }
