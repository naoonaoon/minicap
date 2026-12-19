package storage

import "core:sync"
import c "../cocoa"

// The main thread owns the pending list and reference counts. Each queued
// snapshot holds a reference until its completion runs on the main thread.
// Only the writer marks an image readable on disk, after the atomic rename.
Pending_Image :: struct {
    name, data: c.Obj,
    refs: int,
    written: bool,
}

pending: [dynamic]^Pending_Image

drop_image :: proc(image: ^Pending_Image) {
    image.refs -= 1
    // Later snapshots skip written images. Only failed writes still need bytes for retry.
    if image.data != nil && (image.refs == 0 || sync.atomic_load(&image.written)) {
        c.release(image.data)
        image.data = nil
    }
    if image.refs == 0 {
        c.release(image.name)
        free(image)
    }
}

remove_pending :: proc(i: int) {
    drop_image(pending[i])
    unordered_remove(&pending,i)
}

stage_image :: proc(name, data: c.Obj) {
    for image,i in pending {
        if c.msg(bool,image.name,"isEqual:",name) {
            remove_pending(i)
            break
        }
    }
    image := new(Pending_Image)
    image^ = {name=c.retain(name),data=c.obj(data,"copy"),refs=1}
    append(&pending,image)
}

pending_data :: proc(name: c.Obj) -> c.Obj {
    for image in pending {
        if c.msg(bool,image.name,"isEqual:",name) && !sync.atomic_load(&image.written) {
            return image.data
        }
    }
    return nil
}
