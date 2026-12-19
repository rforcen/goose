import nqueens;

extern fn gs_get_addr(src: const u8[:]) -> u64;

// ffi bind
export fn solve(n: i32, board: u64&) {
    var nq = NQueens {};
    new_nqueens(nq, n);

    board = gs_get_addr(bytes_of(nq.solve()));
}
