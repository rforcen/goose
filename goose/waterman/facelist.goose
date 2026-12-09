// facelist

import mempool;

struct FaceList {
    head: FaceLink = None,
    tail: FaceLink = None,
}

fn clear(fl: FaceList&) {
    fl.head = None;
    fl.tail = None;
}

fn add(fl: FaceList&, face: FaceLink) {
    if fl.head == None {
        fl.head = face;
    } else {
        fl.tail.F().next = face;
    }

    face.F().next = None;
    fl.tail = face;
}

fn first(fl: FaceList) -> FaceLink { fl.head }
fn isEmpty(fl: FaceList) -> bool { fl.head == None }
fn len(fl: FaceList) -> i64 {
    var count = 0;
    var current = fl.head;
    while current != None {
        count++;
        current = current.F().next;
    }
    return count;
}
