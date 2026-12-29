/*
goose -O2 --standalone --header tk.h -o tk.c tk.goose
gcc -O3 -o tk tk.c callback.c
*/
#include <memory.h>
#include <stdint.h>
#include <stdio.h>
#include <stddef.h>
#include <stdint.h>

#include <tcl8.6/tcl.h>

// generic goose slice T[:]
typedef struct { void *data; int64_t len; } gs_slice;

uint64_t gs_get_addr(gs_slice src) { return (uint64_t)src.data; }

// typedef int (Tcl_ObjCmdProc) (ClientData clientData, Tcl_Interp *interp,
// int objc, struct Tcl_Obj *const *objv);
// typedef void *ClientData;

// goose call back
extern int tk_gs_callback(ClientData clientData, Tcl_Interp *interp, int objc,
                          struct Tcl_Obj *const *objv);

// first call to set up the callback
Tcl_Command c_set_call_back(uint64_t interp, char *name, uint64_t client_data) {

  // set call back tk_callback from goose
  return Tcl_CreateObjCommand((Tcl_Interp *)interp, name, tk_gs_callback,
                              (ClientData)client_data, NULL);
}

char *get_command_string(Tcl_Obj *const objv[], int index) {
  return Tcl_GetString(objv[index]);
}