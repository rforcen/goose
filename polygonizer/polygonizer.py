import atexit
import ctypes
from dataclasses import dataclass
import numpy as np


@dataclass
class PolygonizerResult:
    vertices: np.ndarray   # (-1, 3), float32
    normals: np.ndarray    # (-1, 3), float32
    triangles: np.ndarray  # (-1, 3), int32


class GoosePolygonizer:
    def __init__(
        self,
        so_path: str,
        init_names: tuple[str, ...] = ("gs_init", "goose_init", "init_runtime"),
        fini_names: tuple[str, ...] = ("gs_fini", "goose_fini", "fini_runtime"),
    ):
        self.lib = ctypes.CDLL(so_path)
        self._closed = False

        self._init_fn = self._resolve_void_fn(init_names)
        self._fini_fn = self._resolve_void_fn(fini_names)

        if self._init_fn is not None:
            self._init_fn()

        if self._fini_fn is not None:
            atexit.register(self.close)

        fn = self.lib.polygonizer
        fn.argtypes = [
            ctypes.c_int32,
            ctypes.c_float,
            ctypes.c_int32,
            ctypes.POINTER(ctypes.c_int64),
            ctypes.POINTER(ctypes.c_int64),
            ctypes.POINTER(ctypes.c_uint64),
            ctypes.POINTER(ctypes.c_uint64),
            ctypes.POINTER(ctypes.c_uint64),
        ]
        fn.restype = None
        self._fn = fn

    def _resolve_void_fn(self, candidates: tuple[str, ...]):
        for name in candidates:
            fn = getattr(self.lib, name, None)
            if fn is not None:
                fn.argtypes = []
                fn.restype = None
                return fn
        return None

    def close(self) -> None:
        if self._closed:
            return
        self._closed = True
        if self._fini_fn is not None:
            self._fini_fn()

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, tb):
        self.close()

    @staticmethod
    def _array_from_addr(addr: int, count: int, ctype_scalar, np_dtype, copy: bool) -> np.ndarray:
        if addr == 0 or count <= 0:
            return np.empty((0, 3), dtype=np_dtype)
        ptr = ctypes.cast(ctypes.c_void_p(addr), ctypes.POINTER(ctype_scalar))
        view = np.ctypeslib.as_array(ptr, shape=(count,)).reshape(-1, 3)
        return view.copy() if copy else view

    def run(self, fn_index: int, size: float, bounds: int, copy: bool = True) -> PolygonizerResult:
        if self._closed:
            raise RuntimeError("El runtime de Goose ya fue finalizado.")

        n_vertices = ctypes.c_int64(0)
        n_triangles = ctypes.c_int64(0)
        v_addr = ctypes.c_uint64(0)
        n_addr = ctypes.c_uint64(0)
        t_addr = ctypes.c_uint64(0)

        self._fn(
            ctypes.c_int32(fn_index),
            ctypes.c_float(size),
            ctypes.c_int32(bounds),
            ctypes.byref(n_vertices),
            ctypes.byref(n_triangles),
            ctypes.byref(v_addr),
            ctypes.byref(n_addr),
            ctypes.byref(t_addr),
        )

        nv = int(n_vertices.value)
        nt = int(n_triangles.value)

        return PolygonizerResult(
            vertices=self._array_from_addr(v_addr.value, nv, ctypes.c_float, np.float32, copy),
            normals=self._array_from_addr(n_addr.value, nv, ctypes.c_float, np.float32, copy),
            triangles=self._array_from_addr(t_addr.value, nt, ctypes.c_int32, np.int32, copy),
        )

def polygonize(fn_index=0, size=0.06, bounds=60, copy=True):
    with GoosePolygonizer("./libpolygonizer.so") as poly:
        mesh = poly.run(fn_index=fn_index, size=size, bounds=bounds, copy=copy)
        return  mesh.vertices, mesh.normals, mesh.triangles

if __name__ == "__main__":
    # Uso con contexto explícito
    with GoosePolygonizer("./libpolygonizer.so") as poly:
        mesh = poly.run(fn_index=0, size=1.0, bounds=32, copy=True)
        print("vertices:", mesh.vertices[:5], "\nnormals:", mesh.normals[:5], "\ntriangles:", mesh.triangles[:6])
        print("vertices shape:", mesh.vertices.shape, "dtype:", mesh.vertices.dtype)     # (-1, 3), float32
        print("normals shape:", mesh.normals.shape, "dtype:", mesh.normals.dtype)       # (-1, 3), float32
        print("triangles shape:", mesh.triangles.shape, "dtype:", mesh.triangles.dtype)   # (-1, 3), int32