// GMP goose wrapper
import ffi;
import complex;

namespace gmp;

const SIZE_MPZ = 24;
const MPZ_NULL: u8[SIZE_MPZ] = [0; SIZE_MPZ];
const BUFF_SIZE = 1024 * 10;

type cint = i32;
type MPZ = u8[SIZE_MPZ];
type mp = MPZ;

// GMP functions
extern "gmp" {
    fn __gmpf_init(mpz: MPZ&);
    fn __gmpf_clear(mpz: const MPZ&);
    fn __gmpf_set(mpz: MPZ&, value: MPZ&);
    fn __gmpf_set_d(mpz: MPZ&, value: f64);
    fn __gmpf_set_str(mpz: MPZ&, str: u8&, base: i32);
    fn __gmp_snprintf(buf: u8&, size: cint, format: u8&, prec: cint, mpz: const MPZ&) -> cint;
    fn __gmpf_get_d(mpz: MPZ&) -> f64;

    fn __gmpf_get_prec(mpz: MPZ&) -> cint;
    fn __gmpf_set_default_prec(prec: cint);
    fn __gmpf_get_default_prec() -> cint;

    fn __gmpf_add(mpz: MPZ&, a: MPZ&, b: MPZ&);
    fn __gmpf_sub(mpz: MPZ&, a: MPZ&, b: MPZ&);
    fn __gmpf_mul(mpz: MPZ&, a: MPZ&, b: MPZ&);
    fn __gmpf_div(mpz: MPZ&, a: MPZ&, b: MPZ&);
    fn __gmpf_pow_ui(mpz: MPZ&, a: MPZ&, b: cint);
    fn __gmpf_sqrt(mpz: MPZ&, a: MPZ&);

    fn __gmpf_cmp(a: MPZ&, b: MPZ&) -> cint;
}

extern "./gmp_pool" {
    fn gmp_mem_init(slab_bytes: i64);
    fn gmp_mem_release_all();
}

// goose wrapper

// convert to c string char* null terminated
fn _to_cstring(str: u8[]&) -> u8[] {
    var str_copy: u8[>..] = [];
    format(str_copy, str, "\0"); // end w/ \0
    str_copy
}

// constructors
fn new() -> mp { init() }
fn new(f: f64) -> mp {
    var mpz: mp = init();
    set_d(mpz, f);
    mpz
}
fn new(s: u8[:]) -> mp {
    var mpz: mp = init();
    set_str(mpz, s);
    mpz
}
// precision
fn set_prec(prec: cint) { __gmpf_set_default_prec(prec) }
fn get_prec() -> cint { __gmpf_get_default_prec() }

// arithmetic
fn add(a: mp, b: mp) -> mp { // creates a new mpz
    var mpz: mp = init();
    __gmpf_add(mpz, a, b);
    mpz
}
fn sub(a: mp, b: mp) -> mp { // creates a new mpz
    var mpz: mp = init();
    __gmpf_sub(mpz, a, b);
    mpz
}
fn mul(a: mp, b: mp) -> mp { // creates a new mpz
    var mpz: mp = init();
    __gmpf_mul(mpz, a, b);
    mpz
}
fn div(a: mp, b: mp) -> mp { // creates a new mpz
    var mpz: mp = init();
    __gmpf_div(mpz, a, b);
    mpz
}
fn pow_ui(a: mp, b: cint) -> mp { // creates a new mpz
    var mpz: mp = init();
    __gmpf_pow_ui(mpz, a, b);
    mpz
}
fn sqrt(a: mp) -> mp { // creates a new mpz
    var mpz: mp = init();
    __gmpf_sqrt(mpz, a);
    mpz
}
fn sqr(a: mp) -> mp {
    mul(a, a)
}
inline fn sqr(a:f64) -> f64 { a * a }

fn as_string(a: mp) -> u8[] {
    var str: u8[>..] = [];
    snprintf(a)
}

// operators
fn init() -> mp {
    var mpz: mp = MPZ_NULL;
    __gmpf_init(mpz);
    mpz
}
fn clear(mpz: const mp&) { __gmpf_clear(mpz) } // destrutor -> releases memory

fn set(mpz: mp&, value: mp&) { __gmpf_set(mpz, value) }
fn set_d(mpz: mp&, value: f64) { __gmpf_set_d(mpz, value) }
fn set_str(mpz: mp&, str: u8[]) {
    var str_copy = _to_cstring(str);
    __gmpf_set_str(mpz, str_copy[0], 10);
}

fn snprintf(mpz: const mp&, prec: cint = 20, fmt: const u8[] = "%.*Fg") -> u8[] {
    var buf: u8[BUFF_SIZE] = [0; BUFF_SIZE];
    var fmt_copy = _to_cstring(fmt);
    var l = __gmp_snprintf(buf[0], BUFF_SIZE, fmt_copy[0], prec, mpz);
    buf[..l]
}
fn get_d(mpz: mp&) -> f64 { __gmpf_get_d(mpz) }

// prec
fn get_prec(mpz: mp&) -> cint { __gmpf_get_prec(mpz) }
fn set_default_prec(prec: cint) { __gmpf_set_default_prec(prec) }
fn get_default_prec() -> cint { __gmpf_get_default_prec() }

// arithmetic
// fn add(mpz: mp&, a: mp&, b: mp&) { __gmpf_add(mpz, a, b) }
// fn sub(mpz: mp&, a: mp&, b: mp&) { __gmpf_sub(mpz, a, b) }
// fn mul(mpz: mp&, a: mp&, b: mp&) { __gmpf_mul(mpz, a, b) }
// fn div(mpz: mp&, a: mp&, b: mp&) { __gmpf_div(mpz, a, b) }
// fn pow_ui(mpz: mp&, a: mp&, b: cint) { __gmpf_pow_ui(mpz, a, b) }
// fn sqrt(mpz: mp&, a: mp&) { __gmpf_sqrt(mpz, a) }
fn cmp(a: mp, b: mp) -> cint { __gmpf_cmp(a, b) }

// logical
fn eq(a: mp, b: mp) -> bool { cmp(a, b) == 0 }
fn ne(a: mp, b: mp) -> bool { cmp(a, b) != 0 }
fn lt(a: mp, b: mp) -> bool { cmp(a, b) < 0 }
fn gt(a: mp, b: mp) -> bool { cmp(a, b) > 0 }
fn le(a: mp, b: mp) -> bool { cmp(a, b) <= 0 }
fn ge(a: mp, b: mp) -> bool { cmp(a, b) >= 0 }

fn to_f64(a:mp) -> f64 { get_d(a) }
fn mem_arena<F>() { // no reentrant!
    gmp_mem_init(4096);
    F();
    gmp_mem_release_all();
}

// complex mp
struct cmp {
    re: mp,
    im: mp,
}

fn new_cmp() -> cmp {
    cmp {
        re: new(0.0),
        im: new(0.0),
    }
}
fn new_cmp(re: f64, im: f64) -> cmp {
    cmp {
        re: new(re),
        im: new(im),
    }
}
fn new_cmp(re: u8[], im: u8[]) -> cmp {
    cmp {
        re: new(re),
        im: new(im),
    }
}
// aritmetics
fn add(a: cmp, b: cmp) -> cmp {
    cmp {
        re: a.re.add(b.re),
        im: a.im.add(b.im),
    }
}
fn sub(a: cmp, b: cmp) -> cmp {
    cmp {
        re: a.re.sub(b.re),
        im: a.im.sub(b.im),
    }
}
fn mul(a: cmp, b: cmp) -> cmp {
    cmp {
        re: a.re.mul(b.re).sub(a.im.mul(b.im)),
        im: a.re.mul(b.im).add(a.im.mul(b.re)),
    }
}
fn div(a: cmp, b: cmp) -> cmp {
    cmp {
        re: a.re.div(b.re).sub(a.im.div(b.im)),
        im: a.re.div(b.im).add(a.im.div(b.re)),
    }
}
fn sqr(a: cmp) -> cmp {
    cmp {
        re: a.re.mul(a.re).sub(a.im.mul(a.im)),
        im: a.re.mul(a.im).add(a.im.mul(a.re)),
    }
}
fn sign(a: mp) -> mp {
    if a.gt(new(0.0)) {
        return new(1.0);
    } else if a.lt(new(0.0)) {
        return new(-1.0);
    } else {
        return new(0.0);
    }
}
fn length(a: cmp) -> mp {
    a.re.mul(a.re).add(a.im.mul(a.im)).sqrt()
}
fn sqrt(a: cmp) -> cmp {   
    var l = a.length();
    return cmp {
        re: l.add(a.re).div(new(2)).sqrt(),
        im: new(sign(a.im)).mul(a.im.div(l.add(a.re).div(new(2)).sqrt().add(l.sub(a.re).div(new(2)).sqrt()))),
    };
}
fn norm(a: cmp) -> mp {
    a.re.mul(a.re).add(a.im.mul(a.im)).sqrt()
}
fn norm_sq(a: cmp) -> mp {
    a.re.mul(a.re).add(a.im.mul(a.im))
}

fn sq_add(z: cmp, c0: cmp) -> cmp {
    z.mul(z).add(c0)
}
fn as_string(a: cmp) -> u8[] {
    var s: u8[>..] = [];
    format(s, "(", as_string(a.re), ", ", as_string(a.im), "i)");
    s
}
// convert to Complex<f64>
fn to_f64(a: cmp) -> Complex<f64> {
    Complex<f64> {
        re: a.re.get_d(),
        im: a.im.get_d(),
    }
}
// convert an array
fn to_f64(a:cmp[]) -> Complex<f64>[] {
    var result: Complex<f64>[>..] = [];
    for i in a {
        result.push(to_f64(i));
    }
    result
}

// test
fn test_mp() {
    mem_arena() {
        set_prec(2048);
        print("global prec: ", get_prec());

        var a: mp = new(123.456);
        var b: mp = new(456.768);
        print(a.as_string());
        print(b.as_string());

        set(a, b);
        print(a.as_string());

        print(a.get_d());
        print(b.get_d());

        var s = a.add(b);
        print(s.as_string());

        var sb = b.sub(a);
        print(sb.as_string());

        var m = a.mul(b);
        print(m.as_string());

        var d = a.div(b);
        print(d.as_string());

        for i in 30 { sqrt(a) }
        print(a.as_string());

        a.set_d(1.0);
        b.set_d(3.0);
        a.div(b);
        print(a.as_string());

        b.set_d(1.004);
        b.pow_ui(60);
        print(b.as_string());

        a.set_str("123.456789123123123123123");
        print("a =", a.snprintf(100));
        print("b =", b.snprintf(100));
        print("a == b:", a.eq(b));
        print("a != b:", a.ne(b));
        print("a < b:", a.lt(b));
        print("a > b:", a.gt(b));
        print("a <= b:", a.le(b));
        print("a >= b:", a.ge(b));

        // mpz arrays
        var va: MPZ[>..] = [];
        for i in 10 {
            var a = init();
            a.set_d(i / 1e45);
            va.push(a);
        }

        for i in va {
            print(i.as_string());
        }
    }
}

fn test_cmp() {
    mem_arena() {
        var a = new_cmp(1.0, 2.0);
        var b = new_cmp(3.0, 4.0);
        print(a.as_string());
        print(b.as_string());

        var c = add(a, b);
        print(c.as_string());
        
        var d = to_f64([a, b, c]);
        print(d);
    }
}

fn main() {
    // test_mp();
    test_cmp();
}
