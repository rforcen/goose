import tk;
import symmicons;

struct ClientData {
    id: i32,
}
var si = SymmIcon {};

// called from c call back,
// objc is the number of arguments
// objv is an array of Tcl_Obj pointers: Tcl_Obj *const objv[]
export fn tk_gs_callback(client_data: ClientData&, interp: u64, objc: i32, objv: u64) -> i32 {
    let command = get_string(objv, 0);
    let item_selected = get_string(objv, 1);

    if command == "load_preset" { // load image -> icon_img
        var tk = Tk { interp: interp };

        let index = objv.get_string(1).parse_int();
        for pn in preset_vars(index) {
            tk.set_tcl_var(pn.name, pn.value);
        }

        si.setPreset(index);
        si.generate_niters(5 * 1000 * 1000);

        tk.eval("icon_img blank");

        var img_block = Tk_PhotoImageBlock {
            pixelPtr:  get_addr(si.image),
            width:     si.w as i32, height: si.w as i32,
            pitch:     (si.w * 4) as i32,
            pixelSize: 4,
            offset:    [0, 1, 2, 3],
        };
        var ret = Tk_PhotoPutBlock(
            tk.interp,
            tk.find_photo("icon_img"), // handler
            get_addr([img_block]),
            0, 0,
            si.w as i32, si.w as i32,
            TK_PHOTO_COMPOSITE_SET);

        return ret;
    }
    return TclOk;
}

// test

fn ui() {
    si.new_symmicon(0, 1200, 1200, 0);

    var client_data = ClientData { id: 1 };
    var tk = tkInit();

    tk.set_callback("load_preset", to_bytes([client_data]));

    var res = tk.eval("""
        tk scaling 2.0
        
        font configure TkDefaultFont -family "Sans" -size 12 -weight normal
        font configure TkTextFont -family "Sans" -size 12
        
        option add *font TkDefaultFont
        ttk::style theme use clam

        ttk::style configure TEntry -padding 6
        ttk::style configure TCombobox -padding 6
        ttk::style configure TLabel -padding {0 3}
        wm title . "Symmetric Icons"

        wm geometry . 1600x1200

        frame .main_container -width 1100 -height 900 -background lightgray -padx 10 -pady 10
        pack .main_container -expand 1 -fill both

        ttk::frame .main_container.ctrl_frame -padding 5
        pack .main_container.ctrl_frame -side left -fill y

        ttk::label .main_container.ctrl_frame.presets_label -text "Presets:"
        pack .main_container.ctrl_frame.presets_label -fill x        
        """);

    assert(res == TclOk);

    

    var cmd: u8[>..] = "";
    cmd.format("ttk::combobox .main_container.ctrl_frame.presets -values {", presets_iota(), "}\n");
    cmd.format("""
        pack .main_container.ctrl_frame.presets -fill x -pady {0 10}
        bind .main_container.ctrl_frame.presets <<ComboboxSelected>> { load_preset [%W current] } 
        """);

    assert(tk.eval(cmd) == TclOk);

    for v in preset_vars(0) {
        tk.set_tcl_var(v.name, 0);

        var cmd: u8[>..] = "";
        cmd.format("ttk::label .main_container.ctrl_frame.", v.name, "_label -text \"", v.name, "\"\n");
        cmd.format("pack .main_container.ctrl_frame.", v.name, "_label -fill x\n");

        cmd.format("ttk::entry .main_container.ctrl_frame.", v.name, "_entry -textvariable ", v.name, " -width 8\n");
        cmd.format("pack .main_container.ctrl_frame.", v.name, "_entry -fill x -pady {0 5}\n");
        assert(tk.eval(cmd) == TclOk);
    }

    // finally fill with label for image display -> icon_img
    var cmd: u8[>..] = "";
    cmd.format("""
        image create photo icon_img -width 1200 -height 1200

        ttk::label .main_container.canvas_label -image icon_img -background black
        pack .main_container.canvas_label -expand true -fill both
        """);
    assert(tk.eval(cmd) == TclOk);

    Tk_MainLoop();
}

fn main() { ui() }
