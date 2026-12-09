// vector3d
import math;
import std;

const FLOAT_PREC_F32 = 1.1920929e-7 as f32;
const FLOAT_PREC_F64 = 2.220446049250313e-16 as f64;

struct Vector3d { x: f32 = 0, y: f32 = 0, z: f32 = 0 }

fn at(v: Vector3d, i: i64) -> f32 {
    match (i) {
        0 => v.x,
        1 => v.y,
        2 => v.z,
        _ => 0.0,
    }
}
fn set(v: Vector3d&, i: i64, val: f32) -> Vector3d {
    match (i) {
        0 => { v.x = val; },
        1 => { v.y = val; },
        2 => { v.z = val; },
        _ => {},
    }
    return v;
}
fn serial(v: Vector3d) -> f32[3] { [v.x, v.y, v.z] }

// not required as they are directly supported with operators

// fn neg(v: Vector3d) -> Vector3d { Vector3d { -v.x, -v.y, -v.z } }
// fn add(a: Vector3d, b: Vector3d) -> Vector3d { Vector3d { a.x + b.x, a.y + b.y, a.z + b.z } }
// fn sub(a: Vector3d, b: Vector3d) -> Vector3d { Vector3d { a.x - b.x, a.y - b.y, a.z - b.z } }
// fn mul(a: Vector3d, b: Vector3d) -> Vector3d { Vector3d { a.x * b.x, a.y * b.y, a.z * b.z } }
// fn div(a: Vector3d, b: Vector3d) -> Vector3d { Vector3d { a.x / b.x, a.y / b.y, a.z / b.z } }
// fn eq(a: Vector3d, b: Vector3d) -> bool { a.x == b.x && a.y == b.y && a.z == b.z }
// fn ne(a: Vector3d, b: Vector3d) -> bool { a.x != b.x || a.y != b.y || a.z != b.z }

fn lt(a: Vector3d, b: Vector3d) -> bool { a.x < b.x && a.y < b.y && a.z < b.z }
fn gt(a: Vector3d, b: Vector3d) -> bool { a.x > b.x && a.y > b.y && a.z > b.z }
fn le(a: Vector3d, b: Vector3d) -> bool { a.x <= b.x && a.y <= b.y && a.z <= b.z }
fn ge(a: Vector3d, b: Vector3d) -> bool { a.x >= b.x && a.y >= b.y && a.z >= b.z }

fn dot(a: Vector3d, b: Vector3d) -> f32 { a.x * b.x + a.y * b.y + a.z * b.z }
fn normSquared(a: Vector3d) -> f32 { a.x * a.x + a.y * a.y + a.z * a.z }
fn cross(a: Vector3d, b: Vector3d) -> Vector3d { Vector3d { a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x } }
fn length(a: Vector3d) -> f32 { sqrt(dot(a, a)) }
fn lengthSq(a: Vector3d) -> f32 { dot(a, a) }
fn unit(a: Vector3d) -> Vector3d {
    let len = lengthSq(a);
    return if len == 0.0 { a } else { Vector3d { a.x / len, a.y / len, a.z / len } }
}
fn norm(a: Vector3d) -> f32 { length(a) }
fn max_abs(a: Vector3d) -> f32 { max(max(abs(a.x), abs(a.y)), abs(a.z)) }
fn tween(a: Vector3d, b: Vector3d, t: f32) -> Vector3d { a * (1.0 - t) + b * t }
fn one_third(a: Vector3d, b: Vector3d) -> Vector3d { tween(a, b, 1.0 / 3.0) }
fn normal(a: Vector3d, b: Vector3d, c: Vector3d) -> Vector3d { cross(b - a, c - a) }
fn to_bytes(v: Vector3d) -> u8[3] {
    [(255.0 * v.x) as u8, (255.0 * v.y) as u8, (255.0 * v.z) as u8]
}
fn normalize(v: Vector3d) -> Vector3d {
    let lenSqr = lengthSq(v);
    let err = lenSqr - 1.0;
    if err > 2.0 * FLOAT_PREC_F32 || err < -2.0 * FLOAT_PREC_F32 {
        let len = sqrt(lenSqr);
        return Vector3d { v.x / len, v.y / len, v.z / len };
    }
    return v;
}
fn max(a: Vector3d) -> f32 { max(max(a.x, a.y), a.z) }
fn min(a: Vector3d) -> f32 { min(min(a.x, a.y), a.z) }
fn floor(a: Vector3d) -> Vector3d { Vector3d { floor(a.x), floor(a.y), floor(a.z) } }
fn ceil(a: Vector3d) -> Vector3d { Vector3d { ceil(a.x), ceil(a.y), ceil(a.z) } }

// test
fn test_vector3d() {
    let v1 = Vector3d { 1.0, 2.0, 3.0 };
    let v2 = Vector3d { 4.0, 5.0, 6.0 };

    print("v1: ", v1, -v1, 2.0 * v1);
    print("v2: ", v2);
    print("v1 + v2: ", v1 + v2, v1 == v2);
    print("v1 - v2: ", v1 - v2, v1.gt(v2));
    print("v1 * v2: ", v1 * v2, v1.lt(v2));
    print("v1 / v2: ", v1 / v2, v1.le(v2));
    print("v1 dot v2: ", dot(v1, v2));
    print("v1 cross v2: ", cross(v1, v2));
    print("v1 length: ", length(v1));
    print("v1 lengthSq: ", lengthSq(v1));
    print("v1 unit: ", unit(v1));
    print("v1 norm: ", norm(v1));
    print("v1 max_abs: ", max_abs(v1));
    print("v1 tween v2: ", tween(v1, v2, 0.5));
    print("v1 one_third v2: ", one_third(v1, v2));
    print("v1 normal v2 v3: ", normal(v1, v2, Vector3d { 7.0, 8.0, 9.0 }));
    print("v1 to_bytes: ", to_bytes(v1), v1.serial());
    print("v1 normalize: ", normalize(v1));
    print("v1 max: ", max(v1));
    print("v1 min: ", min(v1));
    print("v1 floor: ", floor(v1));
    print("v1 ceil: ", ceil(v1))
}

fn main() {
    test_vector3d();
}
