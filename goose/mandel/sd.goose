// simd
import os;

const N = 8;
type f4 = f64[N];
const n = 100000000;

simd fn foo_simd() {
    var a: f4 = [0.0; N];
    var b: f4 = [4.0; N];
    var c = [0.0; N];
    for i in n {
        c += a * b + b*a;
    }
    print(c[..min(5, N)]);
}

fn foo_nosimd() {
    var a: f4 = [0.0; N];
    var b: f4 = [4.0; N];

    var c = [0.0; N];
    for i in n {
        for j in N { c[j] += a[j] * b[j] + b[j] * a[j]; }
    }
    print(c[..min(5, N)]);
}

fn scalar() {
    var a: f64 = 0.0;
    var b: f64 = 4.0;
    var c = 0.0;
    for i in n {
        for j in N { c += a * b + b * a; }
    }
    print(c);
}

fn lap<F>() -> i32 {
    var t0 = clock();
    F();
    return (1000.0 * (clock() - t0)) as i32;
}

fn main() {
    print("items:", n * N);

    let ts = lap() { foo_simd() };
    let t = lap() { foo_nosimd() };
    let s = lap() { scalar() };

    print("foo_simd   : ", ts, " ms");
    print("foo no simd: ", t, " ms");
    print("scalar     : ", s, " ms");
}
