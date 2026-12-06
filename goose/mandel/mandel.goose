// mandelbrot fractal
import complex;
import os;
import fire_palette;

namespace mandel;

struct Mandel {
    width:    i64 = 0,
    height:   i64 = 0,
    max_iter: i64 = 0,

    size: i64 = 0,

    center:       Complex<f64> = Complex<f64> {},
    rad:          f64          = 1.0,
    aspect_ratio: f64          = 1.0,
    image:        u32[>..]     = [],
}

fn new(width: i64, height: i64, max_iter: i64, center: Complex<f64>, rad: f64) -> Mandel {
    var m = Mandel {
        width:        width,
        height:       height,
        max_iter:     max_iter,
        size:         width * height,
        center:       center,
        rad:          rad,
        aspect_ratio: width as f64 / height,
        image:        [],
    };
    m.image.resize(width * height, 0);
    return m;
}

fn new_noresize(width: i64, height: i64, max_iter: i64, center: Complex<f64>, rad: f64) -> Mandel {
    var m = Mandel {
        width:        width,
        height:       height,
        max_iter:     max_iter,
        size:         width * height,
        center:       center,
        rad:          rad,
        aspect_ratio: width as f64 / height,
        image:        [],
    };
    return m;
}

fn clear(m: Mandel&) {
    m.image.fill(0xff000000);
}

inline fn _doScale(m: Mandel&, iw: i64, jh: i64) -> Complex<f64> {
    var real_part = (iw as f64 / m.width - 0.5) * (2.0 * m.rad * m.aspect_ratio);
    var imag_part = (jh as f64 / m.height - 0.5) * (2.0 * m.rad);

    return Complex<f64> {
        real_part * m.aspect_ratio + m.center.re,
        imag_part * m.aspect_ratio + m.center.im,
    };
}

// raw un optimized algorithm
fn gen_pixel_noOpt(m: Mandel&, index: i64) {
    const c0 = m._doScale(index % m.width, index / m.width);
    var z = c0;

    var ix = m.max_iter;
    for iter in m.max_iter {
        z.sq_acc(c0); // z * z + c0
        if z.norm_sq() > 4.0 {
            ix = iter;
            break;
        }
    }

    m.image[index] = 0xff000000 | (if ix == m.max_iter { 0 } else { fire_palette[(ix << 3) % fire_palette.len] });
}

// optimized algorithm, cardioid/bulb test + early bailout
fn genPixel_opt(m: Mandel&, index: i64) {
    const c0 = m._doScale(index % m.width, index / m.width);
    var z = c0;

    // extract components before loop
    let cr = c0.re;
    let ci = c0.im;

    var zr = z.re;
    var zi = z.im;

    var ix = m.max_iter;

    // Pre-calculate initial squares
    var zr2 = zr * zr;
    var zi2 = zi * zi;
    var four = 4.0;

    // optimized cardiod test
    let zr_minus_025 = zr - 0.25;
    let q = zr_minus_025 * zr_minus_025 + zi2;
    if (q * (q + zr_minus_025) < 0.25 * zi2) {
        ix = m.max_iter;
    } else if ((zr + 1.0) * (zr + 1.0) + zi2 < 0.0625) {
        ix = m.max_iter;
    } else { // iterate -> it
        for it in m.max_iter {
            // z = z^2 + c  =>  (zr + i*zi)^2 + (cr + i*ci)
            // zr_new = zr^2 - zi^2 + cr
            // zi_new = 2 * zr * zi + ci

            // Use a temporary variable to avoid overwriting zr before calculating
            // zi
            zi = (zr + zr) * zi + ci;
            zr = zr2 - zi2 + cr;

            // Update squares for next iteration and escape condition
            zr2 = zr * zr;
            zi2 = zi * zi;

            // Escape condition: zr^2 + zi^2 > 4.0
            if (zr2 + zi2 > four) {
                ix = it;
                break;
            }
        }
    }

    m.image[index] = 0xff000000 |
        (if ix == m.max_iter { 0 } else { fire_palette[(ix << 3) % fire_palette.len] });
}

simd fn genPixel_SIMD(m: Mandel&, index: i64) -> u32[4] {
    var c0: Complex<f64>[] = [Complex<f64> {}; 4];
    for i in 4 { c0[i] = m._doScale((index + i) % m.width, (index + i) / m.width); }
    var z = c0;

    // extract components before loop
    let cr: f64[4] = [0.0; 4];
    let ci: f64[4] = [0.0; 4];
    for c, i in c0 { cr[i] = c.re; ci[i] = c.im; }

    var zr = copy(cr);
    var zi = copy(ci);

    // Pre-calculate initial squares
    var zr2 = zr * zr;
    var zi2 = zi * zi;
    var four: f64[4] = [4.0; 4];

    // optimized cardiod test
    let v_025:        f64[4] = [0.25; 4];
    let v_0625:       f64[4] = [0.0625; 4];
    let v_1:          f64[4] = [1.0; 4];
    let zr_minus_025: f64[4] = zr - v_025;
    let q = zr_minus_025 * zr_minus_025 + zi2;

    inline fn lt(a: f64[4], b: f64[4]) -> bool {
        if a[0] < b[0] { return true; }
        if a[1] < b[1] { return true; }
        if a[2] < b[2] { return true; }
        if a[3] < b[3] { return true; }
        return false;
    }
    inline fn gt(a: f64[4], b: f64[4]) -> bool {
        if a[0] > b[0] { return true; }
        if a[1] > b[1] { return true; }
        if a[2] > b[2] { return true; }
        if a[3] > b[3] { return true; }
        return false;
    }
    inline fn le(a: f64[4], b: f64[4]) -> bool {
        if a[0] <= b[0] { return true; }
        return false;
    }
    inline fn vle(a: f64[4], b: f64[4]) -> bool[4] {
        return [a[0] <= b[0], a[1] <= b[1], a[2] <= b[2], a[3] <= b[3]];
    }
    inline fn vlt(a: i64[4], b: i64) -> bool[4] {
        return [a[0] < b, a[1] < b, a[2] < b, a[3] < b];
    }

    var ix = [0; 4];
    if (q * (q + zr_minus_025)).lt(v_025 * zi2) {
        ix = [m.max_iter; 4];
    } else if ((zr + v_1) * (zr + v_1) + zi2).lt(v_0625) {
        ix = [m.max_iter; 4];
    } else { // iterate -> it
        for it in m.max_iter {
            var escape = 0;
            for i in 4 {
                zi[i] = (zr[i] + zr[i]) * zi[i] + ci[i];
                zr[i] = zr2[i] - zi2[i] + cr[i];

                // Update squares for next iteration and escape condition
                zr2[i] = zr[i] * zr[i];
                zi2[i] = zi[i] * zi[i];

                // Escape condition: zr^2 + zi^2 > 4.0
                if zr2[i] + zi2[i] > 4.0 {
                    ix[i] = it;
                    escape++;
                }
            }
            if escape == 4 { break; }
        }
    }

    var res: u32[4] = [0xff000000; 4];
    for i in 4 {
        if ix[i] != m.max_iter {
            res[i] = 0xff000000 | fire_palette[(ix[i] << 3) % fire_palette.len];
        }
    }
    return res;
}

fn gen_imageSIMD(m: Mandel&) {
    for i in m.size / 4 {
        var pix4 = m.genPixel_SIMD(i * 4);
        for j in 4 { m.image[i * 4 + j] = pix4[j]; }
    }
}

fn gen_imageST(m: Mandel&) {
    for i in m.size {
        m.genPixel_opt(i);
    }
}

// MT section
struct Job {
    index: i64,
    nth:   i64,
    // mandel data
    w:      i64,
    h:      i64,
    iters:  i64,
    center: Complex<f64>,
    rad:    f64,
}

fn newJob(index: i64, nth: i64, m: Mandel&) -> Job {
    return Job { index, nth, m.width, m.height, m.max_iter, m.center, m.rad };
}

struct Result {
    index: i64,
    img_chunk: u32[], // chunk of image
}

// uses genPixel_SIMD to calc. fractal fragment
thread_fn worker() {
    let job = qget<Job>();

    var m: Mandel = new_noresize(
        job.w,
        job.h,
        job.iters,
        job.center,
        job.rad,
    );

    // calc range of chunk
    let sz = m.size / job.nth;
    let from = job.index * sz;
    let to = min(from + sz, m.size);

    // generate only the chunk -> image
    var image_chunk: u32[>..] = [];

    var ix = from;
    while ix < to {
        image_chunk.append(m.genPixel_SIMD(ix));
        ix += 4;
    }

    qput(Result { index: job.index, img_chunk: copy(image_chunk) }); // enqueue it
}

fn gen_imageMT(m: Mandel&) {
    let nth = max(1, hardware_threads());
    var ids: i64[>..] = [];

    for i in nth { qput(newJob(i, nth, m)); } // enqueue jobs
    for i in nth { ids.push(thread_spawn(worker)); } // launch workers
    for id in ids { thread_wait(id); } // wait until complete

    for i in nth { // recollect result and assing to image
        let res = qget<Result>();

        let sl = m.image[res.index * res.img_chunk.len..];
        for d, i in res.img_chunk { sl[i] = d; }
    }
}

fn writePAM(m: Mandel&, filename: u8[:]) {
    var buff: u8[>..] = [];
    format(buff,
        "P7\nWIDTH ", m.width, "\nHEIGHT ", m.height, "\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n",
        bytes_of(m.image),
    );
    write_file(filename, buff);
}
