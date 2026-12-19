import ctypes
import platform
from pathlib import Path


class NQueensSolver:
    """Interfaz ctypes para la librería compartida compilada desde Goose."""

    def __init__(self, lib_path: str | Path, auto_init: bool = True) -> None:
        self.lib_path = Path(lib_path).resolve()
        self._lib = ctypes.CDLL(str(self.lib_path))
        self._initialized = False
        self._configure_signatures()

        if auto_init:
            self.init()

    @staticmethod
    def default_lib_name(base_name: str = "nqueens") -> str:
        """Devuelve el nombre de librería esperado según el sistema operativo."""
        ext = {"Windows": ".dll", "Darwin": ".dylib"}.get(platform.system(), ".so")
        prefix = "" if platform.system() == "Windows" else "lib"
        return f"{prefix}{base_name}{ext}"

    def _configure_signatures(self) -> None:
        self._lib.goose_init.argtypes = []
        self._lib.goose_init.restype = None

        self._lib.goose_exit.argtypes = []
        self._lib.goose_exit.restype = None

        # void solve(int32_t n, uint64_t* board)
        self._lib.solve.argtypes = [ctypes.c_int32, ctypes.POINTER(ctypes.c_uint64)]
        self._lib.solve.restype = None

    def init(self) -> None:
        """Inicializa el runtime de Goose si aún no está activo."""
        if not self._initialized:
            self._lib.goose_init()
            self._initialized = True

    def close(self) -> None:
        """Libera el runtime de Goose de forma idempotente."""
        if self._initialized:
            self._lib.goose_exit()
            self._initialized = False

    def solve_addr(self, n: int) -> int:
        """Ejecuta solve(n) y devuelve la dirección (u64) del array de n i32."""
        if not self._initialized:
            raise RuntimeError("El runtime de Goose no está inicializado. Llama a init() o usa 'with'.")
        if n < 0:
            raise ValueError("n debe ser mayor o igual que 0.")

        board_addr = ctypes.c_uint64(0)
        self._lib.solve(ctypes.c_int32(n), ctypes.byref(board_addr))
        return int(board_addr.value)

    def solve(self, n: int) -> list[int]:
        """
        Resuelve para tamaño n y copia los n valores i32 a una lista de Python
        antes de que futuras llamadas reutilicen la pila de Goose.
        """
        addr = self.solve_addr(n)
        if n == 0 or addr == 0:
            return []

        # Interpreta 'addr' como puntero a un array contiguo de 'n' enteros i32 (4 bytes c/u)
        ptr = ctypes.cast(ctypes.c_void_p(addr), ctypes.POINTER(ctypes.c_int32 * n))
        return list(ptr.contents)

    def __enter__(self) -> "NQueensSolver":
        self.init()
        return self

    def __exit__(self, exc_type, exc_val, exc_tb) -> None:
        self.close()

    def __del__(self) -> None:
        try:
            self.close()
        except Exception:
            pass

def solve(n: int) -> list[int]:
    lib_file = Path(NQueensSolver.default_lib_name("nqueens"))
    with NQueensSolver(lib_file) as solver:
        return solver.solve(n)

if __name__ == "__main__":
    lib_file = Path(NQueensSolver.default_lib_name("nqueens"))

    with NQueensSolver(lib_file) as solver:
        n = 8
        addr = solver.solve_addr(n)
        board = solver.solve(n)

        print(f"Dirección devuelta: {hex(addr)} ({n * 4} bytes)")
        print(f"Tablero (i32 x {n}): {board}")