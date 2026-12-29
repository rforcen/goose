// tk
import os;
import ffi;

const TclOk : i32 = 0;
const TK_PHOTO_COMPOSITE_SET : i32 = 1;

// full path must be included as folder "/lib/x86_64-linux-gnu/tcl8.6" conflicts with .so
extern "/usr/lib/x86_64-linux-gnu/libtcl8.6.so" { // tcl
    fn Tcl_CreateInterp() -> u64;
    fn Tcl_Init(interp: u64) -> i32;
    fn Tcl_Eval(interp: u64, cmd: u8&) -> i32;
    fn Tcl_CreateObjCommand(interp: u64, name: u8&, proc: u64, clientData: u64, deleteProc: u64) -> u64;
    fn Tcl_GetString(obj: u64) -> u64;
}

extern "/usr/lib/x86_64-linux-gnu/libtk8.6.so" { // tk
    fn Tk_Init(interp: u64) -> i32;
    fn Tk_FindPhoto(interp: u64, name: u8&) -> u64;
    fn Tk_PhotoPutBlock(interp: u64, photo: u64, blk: u64, /*Tk_PhotoImageBlock&*/ x: i32, y: i32, width: i32, height: i32, compRule: i32) -> i32;
    fn Tk_MainLoop();
}

struct Tk {
    interp: u64,
}

fn tkInit() -> Tk {
    var interp = Tcl_CreateInterp();
    var res = Tcl_Init(interp);
    var res2 = Tk_Init(interp);

    assert(res == TclOk && res2 == TclOk);
    Tk { interp: interp }
}

fn eval(tk: Tk, cmd: u8[:]) -> i32 {
    let cmd0 = str(cmd, "\0");
    return Tcl_Eval(tk.interp, cmd0[0]);
}

fn set_tcl_var(tk: Tk, var_name: u8[:], value: f64) {
    var cmd :u8[>..] = "";
    cmd.format("set ", var_name, " ", value);
    eval(tk, copy(cmd));
}

fn set_callback(tk: Tk, cmd: u8[:], client_data: const u8[:]) -> u64 {
    let cmd0 = str(cmd, "\0");
    c_set_call_back(tk.interp, cmd0[0], client_data)
}

fn find_photo(tk: Tk, name: u8[]) -> u64 {
    let name0 = str(name, "\0");
    return Tk_FindPhoto(tk.interp, name0[0])
}

fn get_string(objv: u64, index: i32) -> u8[] {
    let ptr = get_command_string(objv, index);
    return ffi::cstr(ptr);
}

struct Tk_PhotoImageBlock {
    pixelPtr:  u64    = 0,
    width:     i32    = 0, height: i32 = 0,
    pitch:     i32    = 0,      // width * 4
    pixelSize: i32    = 0,      // 4 for RGBA / ARGB
    offset:    i32[4] = [2, 1, 0, 3], // [R, G, B, A]
}

// call to init call backs
extern fn c_set_call_back(interpr: u64, cmd_name: const u8&, client_data: const u8[:]) -> u64;
extern fn get_command_string(objv: u64, index: i32) -> u64; // return a char*
extern fn gs_get_addr(src: const u8[:]) -> u64;
fn get_addr<T>(src: T) -> u64 { gs_get_addr(bytes_of(src)) }


fn u64_hex(v: u64) -> u8[] {
    fn hex_nibble(n: u64) -> u8 {
        if n < 10 {
            return '0' + (n as u8);
        }
        return 'a' + ((n - 10) as u8);
    }

    var buf: u8[] = "0x0000000000000000";
    for i in 16 {
        let shift = (15 - i) * 4;
        buf[2 + i] = hex_nibble((v >> shift) & 0xF);
    }
    buf
}
