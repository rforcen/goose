import mandel;
import complex;

fn lap<F>() -> i32{
    var t0 = clock();
    F();
    return (1000.0 * (clock() - t0)) as i32;
}

fn main() {
    let w : i32 = 1024 * 2; // width
    let h : i32 = 1024 * 2; // height
    let iters : i32 = 200; // iterations
    
    var mandel = mandel::new(w, h, iters, Complex { -0.5, 0.0 }, 1.0);        
    
    var _lap = lap() { mandel.gen_imageST() };
    print("mandel ST ", w, "x", h, " ", iters, " iterations in ", _lap, " ms");
    mandel.clear();
    
    _lap = lap() { mandel.gen_imageMT() };
    print("mandel MT ", w, "x", h, " ", iters, " iterations in ", _lap, " ms");    
    mandel.writePAM("mandelMT.pam");    

    mandel.clear();
    _lap = lap() { mandel.gen_imageSIMD() };
    print("mandel SIMD ", w, "x", h, " ", iters, " iterations in ", _lap, " ms");
    
    mandel.writePAM("mandelSIMD.pam");    
}
