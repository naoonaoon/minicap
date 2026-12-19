package storage

import "core:sync"
import m "../../model"
import c "../cocoa"

write :: proc(job: ^Write_Job) {
    entries := job.entries
    for image in job.images {
        if sync.atomic_load(&image.written) { continue }
        if c.msg(bool,image.data,"writeToFile:atomically:",store_path(image.name),true) {
            sync.atomic_store(&image.written,true)
            continue
        }
        // Omit only from this snapshot. Keep failed bytes for paste and retry.
        job.failed = true
        for e,i in entries {
            if e.kind == i32(m.Kind.Image) && e.value == c.str(image.name) {
                copy(entries[i:],entries[i+1:])
                entries[len(entries)-1] = e
                entries = entries[:len(entries)-1]
                break
            }
        }
    }
    if !m.save(entries,string(c.msg(cstring,path,"fileSystemRepresentation"))) { job.failed = true; return }
    fm := c.obj(c.cls("NSFileManager"),"defaultManager")
    files := c.obj(fm,"contentsOfDirectoryAtPath:error:",directory,c.Obj(nil))
    if files == nil { job.failed = true; return }
    for i in 0..<c.msg(int,files,"count") {
        file := c.obj(files,"objectAtIndex:",i)
        if m.valid_image(c.str(file)) && !c.msg(bool,job.keep,"containsObject:",file) {
            if !c.msg(bool,fm,"removeItemAtPath:error:",store_path(file),c.Obj(nil)) { job.failed = true }
        }
    }
}
