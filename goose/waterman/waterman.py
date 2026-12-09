import ctypes
from pathlib import Path
import numpy as np


class WatermanLib:
    def __init__(self, lib_path: str | Path = "./libquickhull3d.so"):
        self.lib = ctypes.CDLL(str(lib_path))

        self.lib.watermanPolyhedron.argtypes = [
            ctypes.c_float,  # rad
            ctypes.POINTER(ctypes.c_int64),  # n_faces
            ctypes.POINTER(ctypes.c_uint64),  # faces
            ctypes.POINTER(ctypes.c_int64),  # n_vertices
            ctypes.POINTER(ctypes.c_uint64),  # vertices
            ctypes.POINTER(ctypes.c_int64),  # n_colors
            ctypes.POINTER(ctypes.c_uint64),  # colors
        ]
        self.lib.watermanPolyhedron.restype = ctypes.c_int64
        
        self.lib.freeMesh.argtypes = []
        self.lib.freeMesh.restype = None

        self.lib.goose_init.argtypes = [ctypes.c_int, ctypes.POINTER(ctypes.c_char_p)]
        self.lib.goose_init.restype = None

        self.lib.goose_exit.argtypes = []
        self.lib.goose_exit.restype = None

        self.lib.goose_init(0, None)
        self._initialized = True

    def close(self):
        if self._initialized:
            self.lib.freeMesh()
            self.lib.goose_exit()
            self._initialized = False

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()

    def generate(self, radius: float):
        n_faces = ctypes.c_int64(0)
        faces_ptr = ctypes.c_uint64(0)

        n_vertices = ctypes.c_int64(0)
        vertices_ptr = ctypes.c_uint64(0)

        n_colors = ctypes.c_int64(0)
        colors_ptr = ctypes.c_uint64(0)

        lap = self.lib.watermanPolyhedron(
            ctypes.c_float(radius),
            ctypes.byref(n_faces),
            ctypes.byref(faces_ptr),
            ctypes.byref(n_vertices),
            ctypes.byref(vertices_ptr),
            ctypes.byref(n_colors),
            ctypes.byref(colors_ptr),
        )

        try:
            nf = int(n_faces.value)
            nv = int(n_vertices.value)
            nc = int(n_colors.value)

            # Vértices: (nv, 3) float32 -> copiamos a array propio de NumPy
            if nv > 0 and vertices_ptr.value != 0:
                verts_view = np.ctypeslib.as_array(
                    ctypes.cast(vertices_ptr.value, ctypes.POINTER(ctypes.c_float)),
                    shape=(nv * 3,),
                )
                vertices = verts_view.reshape((nv, 3)).astype(np.float64, copy=True)
            else:
                vertices = np.empty((0, 3), dtype=np.float64)

            # Colores: (nc, 3) float32
            if nc > 0 and colors_ptr.value != 0:
                cols_view = np.ctypeslib.as_array(
                    ctypes.cast(colors_ptr.value, ctypes.POINTER(ctypes.c_float)),
                    shape=(nc * 3,),
                )
                colors = cols_view.reshape((nc, 3)).astype(np.float64, copy=True)
            else:
                colors = np.empty((0, 3), dtype=np.float64)

            faces = np.empty((0,), dtype=np.uint32)
            if nf > 0 and faces_ptr.value != 0:
                faces_view = np.ctypeslib.as_array(
                    ctypes.cast(faces_ptr.value, ctypes.POINTER(ctypes.c_int64)),
                    shape=(nf,),
                )
                faces = faces_view.astype(np.uint32, copy=True)
               

            return lap, faces, vertices, colors
        finally:
            pass

def watermanPolyhedron(rad):
    lap, faces, vertices, colors = WatermanLib("./libquickhull3d.so").generate(rad)
    return lap, faces, vertices, colors
    
if __name__ == "__main__":
    lap, faces, vertices, colors = watermanPolyhedron(5.0)
    print(f"Caras: {len(faces)}, Vértices: {len(vertices)}, Colores: {len(colors)}")
    print("Primera cara:", faces[0] if faces else None)
    print("Primer vértice:", vertices[0] if len(vertices) else None)
