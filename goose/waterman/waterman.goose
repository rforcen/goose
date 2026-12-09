// generate waterman coords
import math;
//
import vector3d;
//

fn watermanCoords(rad: f32) -> Vector3d[] {
    var coords: Vector3d[>..] = [];
    let rad2 = rad * rad;
    let limit = floor(rad) as i32;

    for x in -limit..limit + 1 {
        let x2 = x * x;
        let dz2_x = rad2 - x2;
        if dz2_x < 0 { continue; }

        for y in -limit..limit + 1 {
            let y2 = y * y;
            let dz2_xy = dz2_x - y2;
            if dz2_xy < 0 { continue; }

            let z_max = floor(sqrt(dz2_xy)) as i32;
            var z_start = -z_max;

            var target_parity = (x + y) % 2;
            if target_parity < 0 { target_parity += 2; }

            if z_start % 2 != target_parity { z_start += 1; }

            var z = z_start;
            while z <= z_max {
                coords.push(Vector3d { x, y, z });
                z += 2;
            }
        }
    }

    for &c in coords { c /= rad; } // normalize
    return coords;
}

// test
fn test_watermanCoords() {
    let w = watermanCoords(5.0);
    print(w, w.len)
}

fn main() {
    test_watermanCoords()
}
