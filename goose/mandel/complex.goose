import math;

struct Complex<T> {
    re: T = 0.0,
    im: T = 0.0,
}

inline fn add<T>(a: Complex<T>, b: Complex<T>) -> Complex<T> {
    Complex { a.re + b.re, a.im + b.im }
}

inline fn sub<T>(a: Complex<T>, b: Complex<T>) -> Complex<T> {
    Complex { a.re - b.re, a.im - b.im }
}

inline fn mul<T>(a: Complex<T>, b: Complex<T>) -> Complex<T> {
    Complex {
        a.re * b.re - a.im * b.im,
        a.re * b.im + a.im * b.re,
    }
}

inline fn norm_sq<T>(z: Complex<T>) -> T {
    z.re * z.re + z.im * z.im
}

inline fn norm<T>(z: Complex<T>) -> T {
    sqrt(z.re * z.re + z.im * z.im)
}   
// insite z = z*z +c
inline fn sq_acc<T>(z: Complex<T>&, c: Complex<T>) {
    let old_re = z.re;
    z.re = old_re * old_re - z.im * z.im + c.re;
    z.im = 2.0 * old_re * z.im + c.im;
}

    
