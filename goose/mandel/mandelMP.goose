// mp version of mandel
import os;
//
import gmp;
import complex;
import fire_palette;

const N_POINTS_SAMPLE = 16;
const ESCAPE_VAL = 1e20;
const SIMD_LEN = 4;

//
struct MandelbrotMP {
    width:        i32,
    height:       i32,
    iters:        i32,
    size:         i32,
    center:       gmp::cmp,
    rad:          gmp::mp,
    aspect_ratio: gmp::mp,
    bf_w:         gmp::mp,
    bf_h:         gmp::mp,
    image:        u32[>..],
}

fn new(w: i32, h: i32, iters: i32, center: gmp::cmp, rad: gmp::mp) -> MandelbrotMP {
    var m = MandelbrotMP {
        width:        w,
        height:       h,
        iters:        iters,
        size:         w * h,
        center:       center,
        rad:          rad,
        aspect_ratio: gmp::new(0.0),
        bf_w:         gmp::new(w),
        bf_h:         gmp::new(h),
        image:        [],
    };

    m.aspect_ratio = gmp::div(m.bf_w, m.bf_h);

    m.image.resize(w * h, 0xff000000);
    return m;
}

fn doScale(m: MandelbrotMP&, iw: i32, ih: i32) -> gmp::cmp {
    var re = gmp::sub(gmp::div(gmp::new(iw), m.bf_w), gmp::new(0.5));
    re = gmp::mul(re, gmp::new(2.0));
    re = gmp::mul(re, m.rad);
    re = gmp::mul(re, m.aspect_ratio);

    var im = gmp::sub(gmp::div(gmp::new(ih), m.bf_h), gmp::new(0.5));
    im = gmp::mul(im, gmp::new(2.0));
    im = gmp::mul(im, m.rad);

    return gmp::cmp { re, im }.add(m.center);
}

// slow mp generation
fn genPixelMP(m: MandelbrotMP&, index: i32) -> u32 {
    var ix = m.iters;
    var z = doScale(m, index % m.width, index / m.width);

    // extract components before loop
    var cr = z.re;
    var ci = z.im;

    var zr = z.re;
    var zi = z.im;

    // Pre-calculate initial squares
    var zr2 = gmp::mul(zr, zr);
    var zi2 = gmp::mul(zi, zi);

    // optimized cardiod test
    var zr_minus_025 = gmp::sub(zr, gmp::new(0.25));
    var q = gmp::add(gmp::mul(zr_minus_025, zr_minus_025), zi2);

    if gmp::lt(gmp::mul(q, gmp::add(q, zr_minus_025)),
               gmp::mul(gmp::new(0.25), zi2)) {
        ix = m.iters;
    } else if gmp::lt(gmp::add(gmp::mul(zr, gmp::add(zr, gmp::new(1.0))), zi2), gmp::new(0.0625)) {
        ix = m.iters;
    } else {
        // iterate
        for it in m.iters {
            // z = z^2 + c  =>  (zr + i*zi)^2 + (cr + i*ci)
            // zr_new = zr^2 - zi^2 + cr
            // zi_new = 2 * zr * zi + ci

            zi = gmp::add(gmp::mul(gmp::add(zr, zr), zi), ci);
            zr = gmp::add(gmp::sub(zr2, zi2), cr);

            zr2 = gmp::mul(zr, zr);
            zi2 = gmp::mul(zi, zi);

            if gmp::lt(gmp::add(zr2, zi2), gmp::new(4.0)) {
                ix = it;
                break;
            }
        }
    }
    return 0xff000000 | (if ix == m.iters { 0 } else { fire_palette[(ix << 3) % fire_palette.len] });
}

fn findBestPos(m: MandelbrotMP&, npnts: i32) -> gmp::cmp {
    fn testOrbitDepth(c: gmp::cmp, max_iters: i32) -> i32 {
        var z = gmp::cmp { re: gmp::new(0.0), im: gmp::new(0.0) };
        var escape = gmp::new(ESCAPE_VAL);

        for i in max_iters {
            z = z.sq_add(c);
            if gmp::gt(z.norm_sq(), escape) {
                return i;
            }
        }
        return max_iters;
    }

    var best_pos = m.center;
    var max_found_it = -1;

    for y in npnts {
        var pos = doScale(m, y * m.width / (npnts - 1), y * m.height / (npnts - 1));
        var it = testOrbitDepth(pos, m.iters);
        if it > max_found_it {
            max_found_it = it;
            best_pos = pos;
        }
    }
    return best_pos;
}

fn calcReferences(m: MandelbrotMP&, position: gmp::cmp) -> Complex<f64>[] {
    var refs: Complex<f64>[>..] = [];

    var z = gmp::new_cmp(0, 0);
    var escape = gmp::new(ESCAPE_VAL);

    for it in m.iters {
        refs.push(gmp::to_f64(z));
        z = z.sq_add(position);
        if gmp::gt(z.norm_sq(), escape) {
            break;
        }
    }
    return refs;
}

fn genReferences(m: MandelbrotMP&) -> Complex<f64>[], f64[], f64[] {
    var ref_cmplx: Complex<f64>[>..] = [];
    var diff_x:    f64[>..]          = [];
    var diff_y:    f64[>..]          = [];

    var best_pos = m.findBestPos(N_POINTS_SAMPLE);
    ref_cmplx = m.calcReferences(best_pos);

    var sx = gmp::div(gmp::mul(gmp::mul(gmp::new(2.0), m.rad), m.aspect_ratio), gmp::new(m.width));
    var sy = gmp::div(gmp::mul(gmp::new(2.0), m.rad), gmp::new(m.height));

    var ox = gmp::sub(m.center.re, gmp::mul(m.rad, m.aspect_ratio));
    var oy = gmp::sub(m.center.im, m.rad);

    for iw in m.width {
        diff_x.push(gmp::to_f64(gmp::sub(gmp::add(ox, gmp::mul(gmp::new(iw), sx)), best_pos.re)));
    }

    for jh in m.height {
        diff_y.push(gmp::to_f64(gmp::sub(gmp::add(oy, gmp::mul(gmp::new(jh), sy)), best_pos.im)));
    }

    return copy(ref_cmplx), copy(diff_x), copy(diff_y);
}

fn render_pixel(m: const MandelbrotMP&, index: i32, ref_cmplx: const Complex<f64>[]&, diff_x: const f64[]&, diff_y: const f64[]&) -> u32 {

    inline fn sqr(x: f64) { x * x }

    var x = index % m.width;
    var y = index / m.width;

    var rSize = ref_cmplx.len;

    var dzx = 0.0;
    var dzy = 0.0;

    var final_it = m.iters;

    var cur_ref_re = ref_cmplx[0].re;
    var cur_ref_im = ref_cmplx[0].im;

    for it in rSize - 1 {
        var tr_z = 2.0 * cur_ref_re + dzx;
        var ti_z = 2.0 * cur_ref_im + dzy;

        var next_dzx = dzx * tr_z - dzy * ti_z + diff_x[x];
        var next_dzy = dzx * ti_z + dzy * tr_z + diff_y[y];

        dzx = next_dzx;
        dzy = next_dzy;

        cur_ref_re = ref_cmplx[it + 1].re;
        cur_ref_im = ref_cmplx[it + 1].im;

        var tr_pixel = cur_ref_re + dzx;
        var ti_pixel = cur_ref_im + dzy;

        if sqr(tr_pixel) + sqr(ti_pixel) > 4.0 {
            final_it = (it + 1) as i32;
            break;
        }
    }

    0xff000000 | (if final_it == m.iters { 0 } else { fire_palette[(final_it << 3) % fire_palette.len] })
}

simd fn render_pixel_SIMD(m: const MandelbrotMP&, index: i32, ref_cmplx: const Complex<f64>[]&, diff_x: const f64[]&, diff_y: const f64[]&) -> u32[] {
    var x = index % m.width;
    var y = index / m.width;

    var rSize = ref_cmplx.len;

    var dzx = [0.0; SIMD_LEN];
    var dzy = [0.0; SIMD_LEN];

    var final_it = [m.iters; SIMD_LEN];

    var cur_ref_re = [ref_cmplx[0].re; SIMD_LEN];
    var cur_ref_im = [ref_cmplx[0].im; SIMD_LEN];

    var diff_x4 = [0.0; SIMD_LEN]; // populate diff_x/y for SIMD_LEN pixels
    for i, ix in index..index + SIMD_LEN { diff_x4[ix] = diff_x[i % m.width]; }
    var diff_y4 = [0.0; SIMD_LEN];
    for i, iy in index..index + SIMD_LEN { diff_y4[iy] = diff_y[i / m.width]; }

    for it in rSize - 1 {
        var tr_z = 2.0 * cur_ref_re + dzx;
        var ti_z = 2.0 * cur_ref_im + dzy;

        var next_dzx = dzx * tr_z - dzy * ti_z + diff_x4;
        var next_dzy = dzx * ti_z + dzy * tr_z + diff_y4;

        dzx = next_dzx;
        dzy = next_dzy;

        cur_ref_re = [ref_cmplx[it + 1].re; SIMD_LEN];
        cur_ref_im = [ref_cmplx[it + 1].im; SIMD_LEN];

        var tr_pixel = cur_ref_re + dzx;
        var ti_pixel = cur_ref_im + dzy;

        var n_done = 0;
        var norm_sq_pixel = tr_pixel * tr_pixel + ti_pixel * ti_pixel;
        for i in SIMD_LEN {
            if norm_sq_pixel[i] > 4.0 {
                final_it[i] = (it + 1) as i32;
                n_done++;
            }
        }
        if n_done == SIMD_LEN { break }
    }

    var res = [];
    for i in SIMD_LEN {
        res.push(0xff000000 | (if final_it[i] == m.iters { 0 } else { fire_palette[(final_it[i] << 3) % fire_palette.len] }));
    }
    res
}

fn genImageST(m: MandelbrotMP&) {
    var ref_cmplx, diff_x, diff_y = m.genReferences();

    for index in m.size {
        m.image[index] = render_pixel(m, index, ref_cmplx, diff_x, diff_y);
    }
}
fn genImageST_SIMD(m: MandelbrotMP&) {
    var ref_cmplx, diff_x, diff_y = m.genReferences();

    var index: i32 = 0;
    while index < m.size {
        var res = render_pixel_SIMD(m, index, ref_cmplx, diff_x, diff_y);
        for i in 4 { m.image[index + i] = res[i]; }
        index += 4;
    }
}

fn writePAM(m: MandelbrotMP&, filename: u8[:]) {
    var buff: u8[>..] = [];
    format(buff,
        "P7\nWIDTH ", m.width, "\nHEIGHT ", m.height, "\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n",
        bytes_of(m.image),
    );
    write_file(filename, buff);
}

// MT section

struct Job {
    index: i32,
    nth:   i32,
    // mandel data
    w:            i32,
    h:            i32,
    iters:        i32,
    center:       gmp::cmp,
    rad:          gmp::mp,
    aspect_ratio: gmp::mp,
    bf_w:         gmp::mp,
    bf_h:         gmp::mp,
    // refs
    ref_cmplx: Complex<f64>[],
    diff_x:    f64[],
    diff_y:    f64[],
}

fn newJob(index: i32, nth: i32, m: MandelbrotMP&) -> Job {
    var ref_cmplx, diff_x, diff_y = m.genReferences();

    return Job {
        index:        index,
        nth:          nth,
        w:            m.width,
        h:            m.height,
        iters:        m.iters,
        center:       m.center,
        rad:          m.rad,
        aspect_ratio: m.aspect_ratio,
        bf_w:         m.bf_w,
        bf_h:         m.bf_h,
        ref_cmplx:    ref_cmplx,
        diff_x:       diff_x,
        diff_y:       diff_y,
    };
}

struct Result {
    index:     i32,
    img_chunk: u32[], // chunk of image
}

// mt worker, don't use gmp:mp/cmp here
thread_fn worker() {
    let job = qget<Job>();

    let m = MandelbrotMP {
        width:        job.w,
        height:       job.h,
        iters:        job.iters,
        size:         job.w * job.h,
        center:       job.center,
        rad:          job.rad,
        aspect_ratio: job.aspect_ratio,
        bf_w:         job.bf_w,
        bf_h:         job.bf_h,
        image:        [],
    };

    // calc range of chunk
    let sz = m.size / job.nth;
    let from = job.index * sz;
    let to = min(from + sz, m.size);

    // generate only the chunk -> image
    var image_chunk: u32[>..] = [];

    for i in from..to {
        image_chunk.push(m.render_pixel(i, job.ref_cmplx, job.diff_x, job.diff_y));
    }

    qput(Result { index: job.index, img_chunk: copy(image_chunk) }); // enqueue it
}

thread_fn worker_SIMD() {
    let job = qget<Job>();

    let m = MandelbrotMP {
        width:        job.w,
        height:       job.h,
        iters:        job.iters,
        size:         job.w * job.h,
        center:       job.center,
        rad:          job.rad,
        aspect_ratio: job.aspect_ratio,
        bf_w:         job.bf_w,
        bf_h:         job.bf_h,
        image:        [],
    };

    // calc range of chunk
    let sz = m.size / job.nth;
    let from = job.index * sz;
    let to = min(from + sz, m.size);

    // generate only the chunk -> image
    var image_chunk = [];

    var index = from;
    while index < to {
        image_chunk.append(m.render_pixel_SIMD(index, job.ref_cmplx, job.diff_x, job.diff_y));
        index += SIMD_LEN;
    }

    qput(Result { index: job.index, img_chunk: copy(image_chunk) }); // enqueue it
}

fn genImageMT(m: MandelbrotMP&) {
    let nth = max(1, hardware_threads());
    var ids: i64[>..] = [];

    for i in nth { qput(newJob(i as i32, nth as i32, m)); } // enqueue jobs
    for i in nth { ids.push(thread_spawn(worker_SIMD)); } // launch workers
    for id in ids { thread_wait(id); } // wait until complete

    for i in nth { // recollect result and assing img chunk to m.image
        let res = qget<Result>();

        let slc = m.image[res.index * res.img_chunk.len..];
        for d, i in res.img_chunk { slc[i] = d; }
    }
}

// test
fn lap<F>() -> i32 {
    var t0 = clock();
    F();
    return (1000.0 * (clock() - t0)) as i32;
}

fn test_center() {
    print("mandel, w:800, h:800, iters:200");

    gmp::mem_arena() {
        gmp::set_default_prec(1024);
        var m = new(800, 800, 200, gmp::new_cmp(-0.5, 0.0), gmp::new(1.5));
        var _lap = lap() { m.genImageST_SIMD() };
        m.writePAM("mandelMP.pam");
        print("lap: ", _lap, " ms");
    }
}

fn test_MP() {
    let w = 1024 * 2;
    let h = 1024 * 2;
    let iters = 2200;
    let center_re = "-0.54280584740634268367882858449016222926907465243354029312039262030034763062217093";
    let center_im = "-0.61549567328280223372696654577766177370034035939345019559741864301726447118754571";
    let rad = "1.66153499473114484112975882535043072e-59";

    print("mandelMP, w:", w, " h:", h, " iters:", iters);

    gmp::mem_arena() {
        gmp::set_default_prec(384);
        var m = new(w as i32, h as i32, iters as i32, gmp::new_cmp(center_re, center_im), gmp::new(rad));

        print("rad:", gmp::as_string(m.rad), ", center:", gmp::as_string(m.center));

        var _lap = lap() { m.genImageMT() };

        m.writePAM("mandelMP.pam");
        print("lap: ", _lap, " ms");
    }
}

fn main() { test_MP() }
