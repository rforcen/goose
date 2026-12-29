// symmmetric icons
import os;
import dictionary;

const MAXXY = 1e5;
// const MAXSQ = MAXXY * MAXXY;
const COLOR_LIST_SIZE = 2112;
// const NCOLORSET = 12;
const KLIMIT = 50;
const COLOR_LIMIT = 12288;
const COLOR_START = 8192;
const SPEED_LIMIT = 3071;
const INITIAL_SPEED = 100;
const INITX = 0.01;
const INITY = 0.003;
const BASE_IDX = 1344;
const DEFAULT_SCALE = 1.5;

const PRESETS = [  // lambda, alpha, beta, gamma, omega, symmetry, scale
    [-2.6, 9.5, 2.0, 0.2, -0.1, 8, 0.7],
    [2.55, -3.0, 0, 0.7, 0, 10, 1.3],
    [1.56, -1.0, 0.1, -0.82, -0.3, 3, 1.7],
    [-1.806, 1.806, 0, 1.5, 0, 7, 1.1],
    [2.4, -2.5, -0.9, 0.9, 0, 3, 1.5],
    [-2.7, 5, 1.5, 1, 0, 4, 1],
    [-2.5, 8, -0.7, 1, 0, 5, 0.8],
    [-1.9, 1.806, -0.85, 1.8, 0, 7, 1.2],
    [2.409, -2.5, 0, 0.9, 0, 4, 1.4],
    [-1.806, 1.807, -0.07, 1.08, 0, 6, 1.2],
    [-2.34, 2.2, 0.4, 0.05, 0, 5, 1.2],
    [-2.57, 3.2, 1.2, -1.75, 0, 36, 1.2],
    [-2.6, 4, 1.5, 1, 0, 12, 1.1],
    [-2.2, 2.3, 0.55, -0.90, 0, 3, 1.3],
    [-2.205, 6.01, 13.5814, -0.2044, 0.011, 5, 0.8],
    [-2.7, 8.7, 13.86, -0.13, -0.18, 18, 0.8],
    [-2.52, 8.75, 12, 0.04, 0.18, 5, 0.8],
    [2.38, -4.18, 19.99, -0.69, 0.095, 17, 1],
    [2.33, -8.22, -6.07, -0.52, 0.16, 4, 0.8],
    [-1.62, 2.049, 1.422, 1.96, 0.56, 6, 1],
    [-1.89, 9.62, 1.95, 0.51, 0.21, 3, 0.6],
    [-1.65, 9.99, 1.57, 1.46, -0.55, 3, 0.8],
    [-2.7, 5, 1.5, 1, 0, 6, 1],
    [-2.08, 1, -0.1, 0.167, 0, 7, 1.3],
    [1.56, -1, 0.1, -0.82, 0.12, 3, 1.6],
    [-1.806, 1.806, 0, 1, 0, 5, 1.1],
    [1.56, -1, 0.1, -0.82, 0, 3, 1.3],
    [-2.195, 10, -12, 1, 0, 3, 0.7],
    [-1.86, 2, 0, 1, 0.1, 4, 1.2],
    [-2.34, 2, 0.2, 0.1, 0, 5, 1.2],
    [2.6, -2, 0, 0.5, 0, 5, 1.3],
    [-2.5, 5, -1.9, 1, 0.188, 5, 1],
    [2.409, -2.5, 0, 0.9, 0, 23, 1.2],
    [2.409, -2.5, -0.2, 0.81, 0, 24, 1.2],
    [-2.05, 3, -16.79, 1, 0, 9, 1],
    [-2.32, 2.32, 0, 0.75, 0, 5, 1.2],
    [2.5, -2.5, 0, 0.9, 0, 3, 1.3],
    [1.5, -1, 0.1, -0.805, 0, 3, 1.4],
];

root struct SymmIcon {
    w:         i64      = 0,
    h:         i64      = 0,
    colorMode: i64      = 0,
    image:     u32[>..] = [],
    iter:      i64      = 0,
    npr:       i64      = 0,
    lambda:    f64      = 0.0,
    alpha:     f64      = 0.0,
    beta:      f64      = 0.0,
    gamma:     f64      = 0.0,
    omega:     f64      = 0.0,
    sym:       i64      = 0,
    apcx:      f64      = 0.0,
    apcy:      f64      = 0.0,
    rad:       f64      = 0.0,
    scale:     f64      = DEFAULT_SCALE,

    colorList: u32[>..] = [],
    speed:     i64      = INITIAL_SPEED,
    icon:      u32[>..] = [],

    x: f64 = 0.0,
    y: f64 = 0.0,
    k: i64 = 0,
}

fn new_symmicon(si: SymmIcon&, npr: i64, w: i64, h: i64, color_mode: i64) {
    si.npr = npr;
    si.w = w;
    si.h = h;
    si.colorMode = color_mode;

    si.commonInit();
    si.setPreset(si.npr);

    return si;
}

fn new_symmicon(si: SymmIcon&, w: i64, h: i64, color_mode: i64, lambda: f64, alpha: f64, beta: f64, gamma: f64, omega: f64, symmetry: i64, scale: f64) {
    si.npr = 0;
    si.w = w;
    si.h = h;
    si.colorMode = color_mode;

    si.lambda = lambda;
    si.alpha = alpha;
    si.beta = beta;
    si.gamma = gamma;
    si.omega = omega;
    si.sym = symmetry;
    si.scale = if scale == 0 { DEFAULT_SCALE } else { scale };

    si.commonInit();
}

fn setPreset(si: SymmIcon&, npr: i64) {
    var i = npr % PRESETS.len;
    si.setParameters(
        PRESETS[i][0],
        PRESETS[i][1],
        PRESETS[i][2],
        PRESETS[i][3],
        PRESETS[i][4],
        PRESETS[i][5] as i64,
        PRESETS[i][6],
    );
    si.setSize(si.w, si.h)
}

fn setParameters(si: SymmIcon&, lambda: f64, alpha: f64, beta: f64, gamma: f64, omega: f64, sym: i64, scale: f64) {
    si.lambda = lambda;
    si.alpha = alpha;
    si.beta = beta;
    si.gamma = gamma;
    si.omega = omega;
    si.sym = sym;
    si.scale = if scale == 0 { DEFAULT_SCALE } else { scale };

    si.setSize(si.w, si.h);
}

fn commonInit(si: SymmIcon&) {
    si.colorList.resize(COLOR_LIST_SIZE, 0);
    si.setColors();
    si.setSize(si.w, si.h);
}

fn setSize(si: SymmIcon&, w: i64, h: i64) {
    si.w = w;
    si.h = h;

    si.image.resize(w * h, 0);
    si.icon.resize(w * h, 0);

    si.speed = INITIAL_SPEED;

    si.reset();
}

inline fn coord1(si: SymmIcon&, x: i64, y: i64) -> i64 {
    return x + y * si.w;
}
inline fn setPoint(si: SymmIcon&, x: i64, y: i64, color: u32) {
    si.image[coord1(si, x, y)] = color;
}

fn getColor(si: SymmIcon&, col: u32) -> u32 {
    var col_masked = col & 0x00ffffff;
    if (col_masked * si.speed > COLOR_LIST_SIZE - 1) {
        while ((col_masked * si.speed > SPEED_LIMIT) && (si.speed > 3)) {
            si.speed--;
        }
        return si.colorList[COLOR_LIST_SIZE - 1];
    }
    return si.colorList[col_masked * si.speed];
}

fn reset(si: SymmIcon&) {
    if si.w > 0 && si.h > 0 {
        si.speed = INITIAL_SPEED;

        si.apcx = si.w / 2.0;
        si.apcy = si.h / 2.0;
        si.rad = if si.apcx > si.apcy { si.apcy } else { si.apcx };
        si.k = 0;
        si.x = INITX;
        si.y = INITY;

        si.image = []; si.image.resize(si.w * si.h, 0);
        si.icon = []; si.icon.resize(si.w * si.h, 0);

        for m in si.w {
            for n in si.h {
                si.setPoint(m, n, si.getColor(si.icon[si.coord1(m, n)]));
            }
        }
        si.iter = 0;
    }
}

inline fn makeColor(r: u32, g: u32, b: u32) -> u32 { return 0xff000000 | (b << 16) | (g << 8) | r }
inline fn makeColor_argb(a: u32, r: u32, g: u32, b: u32) -> u32 { return (a << 24) | (b << 16) | (g << 8) | r }

fn getRainbow(x: u32, y: u32) -> u32 {
    match (x) {
        0 => makeColor(0, y, 255),
        1 => makeColor(0, 255, 255 - y),
        2 => makeColor(y, 255, 0),
        3 => makeColor(255, 255 - y, 0),
        4 => makeColor(255, 0, y),
        5 => makeColor(255 - y, 0, 255),
        _ => makeColor(0, 0, 0),
    }
}

fn setColors(si: SymmIcon&) {
    match (si.colorMode) {
        0 => {
            for i in 64 as u32 { si.colorList[i] = makeColor(0, 0, 4 * i); }
            for i in 256 * 3 as u32 { si.colorList[BASE_IDX + i] = makeColor(255, i, 255); }
        },
        1 => {
            for i in 64 as u32 { si.colorList[i] = makeColor(0, 4 * i, 4 * i); }
            for i in 256 * 3 as u32 { si.colorList[BASE_IDX + i] = makeColor(i, i, 255); }
        },
        2 => {
            for i in 64 as u32 { si.colorList[i] = makeColor(0, 4 * i, 0); }
            for i in 256 * 3 as u32 { si.colorList[BASE_IDX + i] = makeColor(i, 255, 255); }
        },
        3 => {
            for i in 64 as u32 { si.colorList[i] = makeColor(4 * i, 4 * i, 0); }
            for i in 256 * 3 as u32 { si.colorList[BASE_IDX + i] = makeColor(i, 255, i); }
        },
        4 => {
            for i in 64 as u32 { si.colorList[i] = makeColor(4 * i, 0, 0); }
            for i in 256 * 3 as u32 { si.colorList[BASE_IDX + i] = makeColor(255, 255, i); }
        },
        5 => {
            for i in 64 as u32 { si.colorList[i] = makeColor(4 * i, 0, 4 * i); }
            for i in 256 * 3 as u32 { si.colorList[BASE_IDX + i] = makeColor(255, i, i); }
        },
        6 => {
            for i in 256 as u32 { si.colorList[i + 64] = makeColor(255, 255, 255 - i); }
        },
        7 => {
            for i in 256 as u32 { si.colorList[i + 64] = makeColor(255 - i, 255, 255); }
        },
        8 => {
            for i in 256 as u32 { si.colorList[i + 64] = makeColor(255 - i, 255, 255 - i); }
        },
        9 => {
            for i in 256 as u32 { si.colorList[i + 64] = makeColor(255, 255, 255 - i); }
        },
        10 => {
            for i in 256 as u32 { si.colorList[i + 64] = makeColor(255 - i, 255 - i, 255); }
        },
        11 => {
            for i in 256 as u32 { si.colorList[i + 64] = makeColor(255 - i, 255, 255); }
        },
        _ => {},
    }

    if si.colorMode <= 5 {
        for j in 5 {
            var modo_rainbow = (si.colorMode + j) % 6;
            var init = 64 + j * 256;
            for i in 256 { si.colorList[init + i] = getRainbow(modo_rainbow as u32, i as u32); }
        }
    }
}

fn setPoint_xy(si: SymmIcon&, x: i64, y: i64) {
    //if (x >= 0) && (y >= 0) && (x < si.w) && (y < si.h)
    {
        var idx = si.coord1(x, y);
        var pnt_icon = si.icon[idx];
        si.setPoint(x, y, si.getColor(pnt_icon));
        pnt_icon++;
        if pnt_icon > COLOR_LIMIT {
            pnt_icon = COLOR_START;
        }
        si.icon[idx] = pnt_icon;
    }
}

fn generate(si: SymmIcon&) {
    // generate icon, 1 iter
    si.iter++;

    if si.x > MAXXY || si.y > MAXXY { si.reset() } // prevent overflow

    // generate new x,y
    var sqr = si.x * si.x + si.y * si.y; // sq=x^2+y^2

    var tx = si.x;
    var ty = si.y; // tx=pow, ty=pow

    for _ in 1..(si.sym - 1) {
        var d8 = tx * si.x - ty * si.y;
        var d9 = ty * si.x + tx * si.y;
        tx = d8;
        ty = d9;
    }

    var dist = si.x * tx - si.y * ty;
    var tmp = si.lambda + si.alpha * sqr + si.beta * dist;

    var xNew = tmp * si.x + si.gamma * tx - si.omega * si.y;
    var yNew = tmp * si.y - si.gamma * ty + si.omega * si.x;

    si.x = xNew;
    si.y = yNew;

    if si.k > KLIMIT {
        // warm up
        si.setPoint_xy(
            (si.apcx + si.x * si.rad / si.scale) as i64,
            (si.apcy + si.y * si.rad / si.scale) as i64,
        );
    } else {
        si.k++;
    }
}

const VARSNAMES = ["lambda", "alpha", "beta", "gamma", "omega", "symmetry", "scale"];
struct VarsNamesValues {
    name:  u8[],
    value: f64,
}

fn preset_vars(index: i64) -> VarsNamesValues[] {
    let psix = index % PRESETS.len;
    var result = [];
    for i in 0..VARSNAMES.len { result.push(VarsNamesValues { VARSNAMES[i], PRESETS[psix][i] }); }
    return result;
}

fn generate_niters(si: SymmIcon&, niters: i64) -> i64 {
    var lap = clock();
    for _ in niters { si.generate();    }
    (1000 * (clock() - lap)) as i64
}

fn writePAM(image: u32[:], width: i64, height: i64, filename: u8[:]) {
    write_file(
        filename,
        str(
            "P7\nWIDTH ", width,
            "\nHEIGHT ", height,
            "\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n",
            bytes_of(image),
        ),
    );
}

fn presets_iota() -> u8[] {
    var pre_str: u8[>..] = "";
    for i in PRESETS.len { pre_str.format(i, " ");      }
    pre_str
}

// test
fn test_symicons() {
    let w, h = 2048, 2048;

    var sym = SymmIcon {};
    sym.new_symmicon(2, w, h, 0);

    let lap = generate_niters(sym, 20 * 1000 * 1000);
    print("symmicon , w:", sym.w, " h:", sym.h, " lap:", lap, " ms");

    writePAM(sym.image, sym.w, sym.h, "symmicon.pam");
}

// fn main() { test_symicons(); }
