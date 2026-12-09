import quickhull3d;

// test

fn test_qh3d() {
    print("quickhull3d");

    var qh = QuickHull3D {};
    let coords = watermanCoords(5.0);
    print("coords length:", coords.len);

    qh.new_qh3d(copy(coords));
    qh.buildHull();

    print("Hull build sucessfully");

    let vertices = qh.getVertices();
    let faces = qh.getFaces();
    print("number of vertices: ", vertices.len);
    print("number of faces: ", faces.len);

    for face in faces {
        for ix in face {
            if ix >= vertices.len {
                abort("ERROR: face index out of bounds")
            }
        }
        write_stdout(str(face, ":"));
        for ix in face { write_stdout(str(vertices[ix], ", ")) }
        write_stdout("\n");
    }
}

fn test_seq() {
    for i in 4..20 {
        let rad = i as f32;

        var qh = QuickHull3D {};
        qh.new_qh3d(watermanCoords(rad));

        var t = clock();
        qh.buildHull();
        let colors = qh.getColors();
        t = clock() - t;

        let faces = qh.getFaces();
        let vertices = qh.getVertices();

        for face in faces {
            for ix in face {
                if ix >= vertices.len {
                    abort("ERROR: face index out of bounds")
                }
            }
        }

        print("rad:", rad, ", faces: ", qh.getNumFaces(), ", vertices: ", qh.getNumVertices(), ", time: ", (1000.0 * t) as i32, " ms");

        qh.deinit();
    }
}

fn main() { test_qh3d(); }
