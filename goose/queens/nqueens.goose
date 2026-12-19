/*
N-queens problems solved using min conflicts algo.

  @brief Solves the N-Queens problem using the Min-Conflicts local search
  heuristic.
  Algorithm Overview:
  1. Initial State: Start with a greedy or random assignment of queens (one per
  column).
  2. Iteration:
  a. Randomly select a column 'c' that has at least one conflict.
  b. Within column 'c', find the row 'r' that results in the minimum number of
  total conflicts (attacking pairs).
  c. If multiple rows have the same minimum, pick one at random to avoid local
  optima. d. Move the queen in column 'c' to row 'r'.
  3. Termination: Repeat until zero conflicts remain or the maximum step limit
  is reached.
  Complexity & Optimization:
  - Traditional lookup is O(N) per move.
  - Optimized via frequency maps (rows, main diagonals, anti-diagonals) to
  achieve O(1) conflict calculation per row, making each iteration O(N) total.
*/

import os;
import dictionary;

type Board = i32[>..];

root struct NQueens {
    n:               i32      = 0,
    board:           Board    = [],
    col_count:       i32[>..] = [],
    d1_count:        i32[>..] = [],
    d2_count:        i32[>..] = [],
    conflicted_rows: i32[>..] = [],
    best_cols:       i32[>..] = [],
}

var rng = rng { random_seed() };

fn new_nqueens(q: NQueens&, n: i32) {
    q.n = n;
    q.board = []; q.board.resize(n, 0);
    q.col_count = []; q.col_count.resize(n, 0);
    q.d1_count = []; q.d1_count.resize(2 * n - 1, 0);
    q.d2_count = []; q.d2_count.resize(2 * n - 1, 0);
    q.conflicted_rows = []; q.conflicted_rows.resize(n, 0);
    q.best_cols = []; q.best_cols.resize(n, 0);

    // shuffle board
    for i in 0..n { q.board[i] = i; }
    q.board.shuffle(rng);

    // fill conflict counts
    for r in 0..n {
        var c = q.board[r];
        q.col_count[c]++;
        q.d1_count[r + c]++;
        q.d2_count[r + n - 1 - c]++;
    }
}

inline fn random_range(max: i64) -> i64 { rng.rand_int(max) }

fn is_valid(board: i32[:]) -> bool {
    var n = board.len;

    var cols: bool[>..] = []; cols.resize(n, false);
    var d1:   bool[>..] = []; d1.resize(2 * n - 1, false);
    var d2:   bool[>..] = []; d2.resize(2 * n - 1, false);

    for _r in n {
        var r = _r;
        var c = board[r];
        if cols[c] || d1[r + c] || d2[r + (n - 1) - c] {
            return false;
        }
        cols[c] = true;
        d1[r + c] = true;
        d2[r + (n - 1) - c] = true;
    }
    return true;
}

fn is_valid(q: NQueens&) -> bool { is_valid(q.board) }

fn do_iter(q: NQueens&) -> bool {
    // Find all conflicted queens
    var num_conflicted = 0;
    for r in q.n {
        var c = q.board[r];
        // A queen is conflicted if there's more than 1 queen in its
        // column/diagonals
        if q.col_count[c] > 1 ||
           q.d1_count[r + c] > 1 ||
           q.d2_count[r + q.n - 1 - c] > 1 {
            q.conflicted_rows[num_conflicted] = r;
            num_conflicted++;
        }
    }

    if num_conflicted == 0 { return true; } // got a valid board

    // Pick a random conflicted queen to repair
    var target_row = q.conflicted_rows[random_range(num_conflicted)];

    // "Lift" the queen: remove her influence before scanning for a better spot
    var old_c = q.board[target_row];

    q.col_count[old_c]--;
    q.d1_count[target_row + old_c]--;
    q.d2_count[target_row + (q.n - 1) - old_c]--;

    // Find columns with MINIMUM conflicts
    var min_c = q.n + 1;
    var num_best = 0;

    for c_try in q.n {
        // Calculate how many conflicts this queen would have in column 'c_try'
        var curr_c = q.col_count[c_try] + q.d1_count[target_row + c_try] + q.d2_count[target_row + (q.n - 1) - c_try];

        if curr_c < min_c {
            min_c = curr_c;
            q.best_cols[0] = c_try;
            num_best = 1;

            if min_c == 0 { break; }
        } else if curr_c == min_c {
            q.best_cols[num_best] = c_try;
            num_best += 1;
        }
    }

    // Move to a randomly chosen "best" column
    var new_col = q.best_cols[random_range(num_best)];
    q.board[target_row] = new_col;

    // "Place" the queen: update counts
    q.col_count[new_col] += 1;
    q.d1_count[target_row + new_col] += 1;
    q.d2_count[target_row + (q.n - 1) - new_col] += 1;

    return false;
}

fn reset(q: NQueens&) { new_nqueens(q, q.n); }

fn solve(q: NQueens&, max_iters: i64 = 2000) -> Board {
    var iter = 0;
    while !q.do_iter() {
        iter++;
        if iter > max_iters {
            q.reset();
            iter = 0;
        }
    }
    return copy(q.board);
}

fn all_symmetries(q: NQueens&, boards: i32[][>..]&) {
    var symmetries = dictionary<u64, i32[:]> {};
    var n = q.n;
    var b_res: i32[>..] = []; b_res.resize(n, 0);
    var current = copy(q.board);

    for i in 4 {
        if !symmetries.contains(hash(to_bytes(current))) {
            symmetries.insert(hash(to_bytes(current)), boards.push(copy(current)));
        }

        // reflect, Horizontal reflection: (row, col) -> (row, n - 1 - col)
        for r in n { b_res[r] = (n - 1) - current[r]; }
        if !symmetries.contains(hash(to_bytes(b_res))) {
            symmetries.insert(hash(to_bytes(b_res)), boards.push(copy(b_res)));
        }

        // rotate 90º
        for r in n { b_res[current[r]] = (n - 1) - r; }
        if !symmetries.contains(hash(to_bytes(b_res))) {
            symmetries.insert(hash(to_bytes(b_res)), boards.push(copy(b_res)));
        }

        current = copy(b_res);
    }
}
// test
fn test_nqueens() {
    var nq = NQueens {};
    for i in 8..12 {
        new_nqueens(nq, i as i32);
        var board = solve(nq);
        let brds: i32[][>..] = [];
        nq.all_symmetries(brds);
        print(i, ": ", board, " ", if is_valid(nq) { "ok" } else { "invalid" });
        print("symmetries:", brds.len);
        for b in brds {
            print(b, ", ", if b.is_valid() { "ok" } else { "invalid" });
        }
    }
}

fn main() { test_nqueens() }
